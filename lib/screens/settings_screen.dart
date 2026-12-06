import 'package:material_ui/material_ui.dart';

import '../services/app_controller.dart';
import '../utils/strings.dart';

/// Application version shown in "About".
const String kAppVersion = '1.0.0';

/// Settings screen (procedure §8.5).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.strings;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(s.t('settingsTitle'))),
      body: SafeArea(
        child: ListView(
          children: [
            _Header(s.t('appearance')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SegmentedButton<ThemeMode>(
                segments: [
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: const Icon(Icons.brightness_auto_outlined),
                    label: Text(s.t('themeSystem')),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: const Icon(Icons.light_mode_outlined),
                    label: Text(s.t('themeLight')),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: const Icon(Icons.dark_mode_outlined),
                    label: Text(s.t('themeDark')),
                  ),
                ],
                selected: {app.themeMode},
                onSelectionChanged: (selection) =>
                    app.setThemeMode(selection.first),
              ),
            ),
            _Header(s.t('language')),
            for (final code in Strings.supportedLanguages)
              ListTile(
                selected: app.languageCode == code,
                leading: Icon(
                  app.languageCode == code
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                title: Text(Strings.languageNames[code] ?? code),
                onTap: () => app.setLanguage(code),
              ),
            _Header(s.t('photoAccess')),
            if (app.isLimited)
              ListTile(
                leading: const Icon(Icons.add_photo_alternate_outlined),
                title: Text(s.t('selectMorePhotos')),
                onTap: app.manageLimitedSelection,
              ),
            ListTile(
              leading: const Icon(Icons.app_settings_alt_outlined),
              title: Text(s.t('openSystemSettings')),
              onTap: app.openSystemSettings,
            ),
            _Header(s.t('privacyAndData')),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(s.t('privacyTitle')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PrivacyScreen(),
                ),
              ),
            ),
            ListTile(
              leading: Icon(Icons.restart_alt, color: theme.colorScheme.error),
              title: Text(s.t('resetProgress')),
              subtitle: Text(s.t('resetProgressHint')),
              onTap: () => _confirmReset(context, app, s),
            ),
            _Header(s.t('about')),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(s.t('appInfo')),
              subtitle: const Text('Pickture $kAppVersion'),
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'Pickture',
                applicationVersion: kAppVersion,
                applicationIcon: const Icon(Icons.photo_library_outlined),
                children: [Text(s.t('aboutBody'))],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(
    BuildContext context,
    AppController app,
    Strings s,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('resetTitle')),
        content: Text(s.t('resetBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('resetConfirm')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await app.resetProgress();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.t('resetDone'))),
      );
    }
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
      ),
    );
  }
}

/// Privacy notice (procedure §14).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).strings;
    final theme = Theme.of(context);
    final sections = [
      ('privacyReadsTitle', 'privacyReadsBody'),
      ('privacyWhyTitle', 'privacyWhyBody'),
      ('privacyStoresTitle', 'privacyStoresBody'),
      ('privacyLeavesTitle', 'privacyLeavesBody'),
      ('privacyResetTitle', 'privacyResetBody'),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(s.t('privacyTitle'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final (title, body) in sections) ...[
              Text(s.t(title), style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(s.t(body)),
              const SizedBox(height: 20),
            ],
          ],
        ),
      ),
    );
  }
}
