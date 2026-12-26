/// Central configuration for the Sahib Stock in-app APK updater.
///
/// Points directly to the public `releases` branch manifest for
/// `mohitsainirepo/sahib-stock`. Also supports a GitHub Releases API URL
/// (`/releases/latest`) via `--dart-define=SAHIB_UPDATE_URL=<custom-url>`.
class AppUpdateConfig {
  AppUpdateConfig._();

  static const String manifestUrl = String.fromEnvironment(
    'SAHIB_UPDATE_URL',
    defaultValue:
        'https://raw.githubusercontent.com/mohitsainirepo/sahib-stock/releases/version.json',
  );

  static bool get isConfigured => manifestUrl.trim().isNotEmpty;
}
