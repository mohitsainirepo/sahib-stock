# In-App Auto-Updater Guide — Sahib Stock

## How It Works
- On startup (and via the update button in the top bar), Sahib Stock checks `AppUpdateConfig.manifestUrl` (or `--dart-define=SAHIB_UPDATE_URL=...`).
- If a newer version (`versionCode` or semver `versionName`) is found, staff see an **Update Available** dialog with release notes and a download progress bar.
- The APK downloads inside the app (`cacheDir/updates/sahib-stock-update.apk`) and opens Android's **1-tap Update** installer via `FileProvider`.
- On Android 8+, the dialog automatically guides staff to allow **"Install unknown apps"** for Sahib Stock the first time.

## 1. Set Up Your Permanent Release Keystore (Do Once)
Generate a single keystore and **back it up safely** (never lose it — every future update must use this same key):
```bash
keytool -genkey -v -keystore ~/sahib-release.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias sahib_release
```
Then copy `android/key.properties.example` to `android/key.properties` and fill in your passwords and path to `sahib-release.jks`.

## 2. Choose Where Updates Live

### Option A — GitHub Releases (Active)
This repository is connected to **`https://github.com/mohitsainirepo/sahib-stock`**.
The app automatically checks:
`https://api.github.com/repos/mohitsainirepo/sahib-stock/releases/latest`

When releasing a new version:
- Bump `version` in `pubspec.yaml` (e.g., `1.1.0+2` → `1.2.0+3`).
- Build:
  ```bash
  flutter build apk --release
  ```
- Create a GitHub Release tagged `v1.2.0+3`, add release notes (include `[FORCE]` anywhere in the notes to make the update mandatory), and attach `build/app/outputs/flutter-apk/app-release.apk`.

### Option B — Custom `version.json` (Firebase / Any HTTPS Host)
Host a JSON file like:
```json
{
  "versionCode": 2,
  "versionName": "1.0.1",
  "apkUrl": "https://your-host.com/sahib-stock-v1.0.1.apk",
  "changelog": "Improved bulk dip calculator and PDF export.",
  "forceUpdate": false
}
```
And build with `--dart-define=SAHIB_UPDATE_URL=https://your-host.com/version.json`.
