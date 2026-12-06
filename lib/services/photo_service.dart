import 'dart:typed_data';

import 'package:photo_manager/photo_manager.dart';

import '../models/photo_model.dart';
import '../utils/date_utils.dart';

/// Access to the operating-system photo library (procedure §9).
///
/// All work happens on the device. Nothing is uploaded.
class PhotoService {
  /// Number of assets read per page (procedure §9.5: load in pages).
  static const int pageSize = 500;

  /// Maximum number of thumbnails kept in memory.
  static const int _thumbnailCacheSize = 80;

  final Map<String, AssetEntity> _entities = {};
  /// Insertion-ordered, so the first key is the least recently used.
  final Map<String, Uint8List> _thumbnails = {};

  /// Requests only image access. On iOS, read-write access is needed so the
  /// user can delete photos later.
  Future<PermissionState> requestPermission() {
    return PhotoManager.requestPermissionExtend(
      requestOption: const PermissionRequestOption(
        iosAccessLevel: IosAccessLevel.readWrite,
        androidPermission: AndroidPermission(
          type: RequestType.image,
          mediaLocation: false,
        ),
      ),
    );
  }

  /// Opens the system settings for this app.
  Future<void> openSystemSettings() => PhotoManager.openSetting();

  /// Lets the user change the limited selection (iOS 14+, Android 14+).
  Future<void> presentLimitedPicker() =>
      PhotoManager.presentLimited(type: RequestType.image);

  /// Reads the accessible photos (procedure §9.5, steps 1–8).
  ///
  /// Only lightweight references are kept. Image data is read later, one
  /// thumbnail at a time.
  Future<List<PhotoModel>> loadPhotos() async {
    _entities.clear();
    _thumbnails.clear();

    // The "all" album contains every photo the app can access, including a
    // limited selection.
    final paths = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      onlyAll: true,
    );
    if (paths.isEmpty) return const [];

    final album = paths.first;
    final count = await album.assetCountAsync;
    final photos = <PhotoModel>[];

    for (var page = 0; page * pageSize < count; page++) {
      final assets = await album.getAssetListPaged(page: page, size: pageSize);
      if (assets.isEmpty) break;
      for (final asset in assets) {
        _entities[asset.id] = asset;
        photos.add(
          PhotoModel(
            id: asset.id,
            createdAt: PhotoDates.fromEpochSeconds(asset.createDateSecond),
          ),
        );
      }
    }
    return photos;
  }

  Future<AssetEntity?> _entity(String id) async {
    final cached = _entities[id];
    if (cached != null) return cached;
    final entity = await AssetEntity.fromId(id);
    if (entity != null) _entities[id] = entity;
    return entity;
  }

  /// Returns a JPEG thumbnail of the requested size, or null when the photo
  /// is not available.
  Future<Uint8List?> thumbnail(String id, {int size = 900}) async {
    final key = '$id@$size';
    final cached = _thumbnails.remove(key);
    if (cached != null) {
      _thumbnails[key] = cached; // Move to the most recent position.
      return cached;
    }
    final entity = await _entity(id);
    if (entity == null) return null;
    final data = await entity.thumbnailDataWithSize(
      ThumbnailSize(size, size),
      quality: 85,
    );
    if (data != null) {
      _thumbnails[key] = data;
      while (_thumbnails.length > _thumbnailCacheSize) {
        _thumbnails.remove(_thumbnails.keys.first);
      }
    }
    return data;
  }

  /// True when the asset still exists in the library (procedure §11 step 7).
  Future<bool> exists(String id) async {
    try {
      final entity = await AssetEntity.fromId(id);
      return entity != null;
    } catch (_) {
      return false;
    }
  }

  /// Sends a deletion request to the operating system (procedure §11 step 8).
  ///
  /// Returns the identifiers that the operating system reports as deleted.
  /// The system can show its own confirmation; when the user cancels it, the
  /// list is empty.
  Future<List<String>> deleteWithIds(List<String> ids) async {
    if (ids.isEmpty) return const [];
    final deleted = await PhotoManager.editor.deleteWithIds(ids);
    for (final id in deleted) {
      _entities.remove(id);
      _thumbnails.removeWhere((key, _) => key.startsWith('$id@'));
    }
    return deleted;
  }
}
