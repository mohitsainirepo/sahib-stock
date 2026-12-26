/// Central configuration for the Sahib Stock in-app APK updater.
///
/// Points directly to the public GitHub Releases "latest" API for
/// `mohitsainirepo/sahib-stock` (automatically picks the attached `.apk` asset
/// and release notes). Can be overridden at build time with:
/// `--dart-define=SAHIB_UPDATE_URL=<custom-url>`
class AppUpdateConfig {
  AppUpdateConfig._();

  static const String manifestUrl = String.fromEnvironment(
    'SAHIB_UPDATE_URL',
    defaultValue:
        'https://api.github.com/repos/mohitsainirepo/sahib-stock/releases/latest',
  );

  static bool get isConfigured => manifestUrl.trim().isNotEmpty;
}
