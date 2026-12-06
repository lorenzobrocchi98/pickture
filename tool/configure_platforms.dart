// Adds the photo-library permissions to the Android and iOS projects
// (procedure §9.2 and §9.3).
//
// Run once after `flutter create`, from the project folder:
//
//   dart run tool/configure_platforms.dart
//
// The script is safe to run again: it adds only what is missing.

import 'dart:io';

const _androidManifest = 'android/app/src/main/AndroidManifest.xml';
const _iosPlist = 'ios/Runner/Info.plist';

/// Only image access is requested. Broad storage access is limited to the
/// old Android versions that need it.
const _androidPermissions = <String>[
  // Android 13+ (API 33+): read images only.
  '<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />',
  // Android 14+ (API 34+): support "Select photos" (limited access).
  '<uses-permission '
      'android:name="android.permission.READ_MEDIA_VISUAL_USER_SELECTED" />',
  // Android 12 and earlier.
  '<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" '
      'android:maxSdkVersion="32" />',
  // Android 10 and earlier: needed to delete photos.
  '<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" '
      'android:maxSdkVersion="29" />',
];

const _iosEntries = <String, String>{
  'NSPhotoLibraryUsageDescription': '<string>Pickture needs access to your '
      'photos so that you can review them and select photos to delete. '
      'Your photos stay on this device.</string>',
  // Pickture shows its own message for limited access.
  'PHPhotoLibraryPreventAutomaticLimitedAccessAlert': '<true/>',
};

void main() {
  var ok = true;
  ok = _configureAndroid() && ok;
  ok = _configureIos() && ok;
  if (!ok) {
    stderr.writeln(
      '\nSome files were not found. Run '
      '"flutter create --platforms=android,ios ." first.',
    );
    exitCode = 1;
  }
}

bool _configureAndroid() {
  final file = File(_androidManifest);
  if (!file.existsSync()) {
    stderr.writeln('Not found: $_androidManifest');
    return false;
  }
  var xml = file.readAsStringSync();
  final original = xml;

  final missing = _androidPermissions
      .where((p) => !xml.contains(_permissionName(p)))
      .toList();
  if (missing.isNotEmpty) {
    final insertAt = xml.indexOf('<application');
    if (insertAt < 0) {
      stderr.writeln('No <application> element in $_androidManifest');
      return false;
    }
    // The new lines take the indentation of <application>.
    final block = '${missing.map((p) => '$p\n    ').join()}\n    ';
    xml = xml.replaceRange(insertAt, insertAt, block);
  }

  // Android 10 needs legacy storage for deletion through the media store.
  if (!xml.contains('requestLegacyExternalStorage')) {
    xml = xml.replaceFirst(
      '<application',
      '<application\n        android:requestLegacyExternalStorage="true"',
    );
  }

  // Display name.
  xml = xml.replaceFirst(
    RegExp(r'android:label="[^"]*"'),
    'android:label="Pickture"',
  );

  if (xml != original) {
    file.writeAsStringSync(xml);
    stdout.writeln('Updated $_androidManifest');
  } else {
    stdout.writeln('No change needed: $_androidManifest');
  }
  return true;
}

String _permissionName(String element) =>
    RegExp(r'android:name="([^"]+)"').firstMatch(element)!.group(1)!;

bool _configureIos() {
  final file = File(_iosPlist);
  if (!file.existsSync()) {
    stderr.writeln('Not found: $_iosPlist');
    return false;
  }
  var plist = file.readAsStringSync();
  final original = plist;

  final buffer = StringBuffer();
  _iosEntries.forEach((key, value) {
    if (!plist.contains('<key>$key</key>')) {
      buffer.write('\t<key>$key</key>\n\t$value\n');
    }
  });
  if (buffer.isNotEmpty) {
    final end = plist.lastIndexOf('</dict>');
    if (end < 0) {
      stderr.writeln('No </dict> element in $_iosPlist');
      return false;
    }
    plist = plist.replaceRange(end, end, buffer.toString());
  }

  // Display name on the home screen.
  plist = plist.replaceFirstMapped(
    RegExp(r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)'),
    (m) => '${m[1]}Pickture${m[2]}',
  );

  if (plist != original) {
    file.writeAsStringSync(plist);
    stdout.writeln('Updated $_iosPlist');
  } else {
    stdout.writeln('No change needed: $_iosPlist');
  }
  return true;
}
