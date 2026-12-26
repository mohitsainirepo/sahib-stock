import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../config/app_update_config.dart';

class AppVersionInfo {
  const AppVersionInfo({
    required this.versionName,
    required this.versionCode,
  });

  final String versionName;
  final int versionCode;

  String get displayLabel => 'v$versionName ($versionCode)';
}

class UpdateManifest {
  const UpdateManifest({
    required this.versionName,
    required this.versionCode,
    required this.apkUrl,
    required this.changelog,
    required this.forceUpdate,
  });

  final String versionName;
  final int versionCode;
  final String apkUrl;
  final String changelog;
  final bool forceUpdate;

  /// Parses either a custom `version.json` object or a GitHub Releases API response.
  static UpdateManifest? tryParseJson(Map<String, dynamic> json) {
    // Format 1: Custom version.json manifest
    if (json.containsKey('apkUrl') || json.containsKey('apk_url')) {
      final rawUrl = (json['apkUrl'] ?? json['apk_url'])?.toString().trim() ?? '';
      if (rawUrl.isEmpty) return null;

      final rawVersion =
          (json['versionName'] ?? json['version_name'] ?? '1.0.0').toString();
      final rawCode = json['versionCode'] ?? json['version_code'];
      final parsedCode = rawCode is int
          ? rawCode
          : int.tryParse(rawCode?.toString() ?? '') ?? 0;

      return UpdateManifest(
        versionName: _cleanVersionName(rawVersion),
        versionCode: parsedCode,
        apkUrl: rawUrl,
        changelog: (json['changelog'] ?? json['notes'] ?? '').toString().trim(),
        forceUpdate: json['forceUpdate'] == true || json['force_update'] == true,
      );
    }

    // Format 2: GitHub Releases API (/repos/<owner>/<repo>/releases/latest)
    if (json.containsKey('tag_name') && json['assets'] is List) {
      final assets = json['assets'] as List;
      String apkUrl = '';
      for (final asset in assets) {
        if (asset is Map) {
          final name = (asset['name'] ?? '').toString().toLowerCase();
          final url = (asset['browser_download_url'] ?? '').toString().trim();
          if (name.endsWith('.apk') && url.isNotEmpty) {
            apkUrl = url;
            break;
          }
        }
      }
      if (apkUrl.isEmpty) return null;

      final tag = _cleanVersionName(json['tag_name']?.toString() ?? '1.0.0');
      final body = (json['body'] ?? '').toString().trim();
      final force = body.toUpperCase().contains('[FORCE]');
      final cleanBody = body.replaceAll(RegExp(r'\[FORCE\]', caseSensitive: false), '').trim();

      // Support optional `+build` suffix in tag name, e.g. `v1.0.2+3`
      int versionCode = 0;
      String versionName = tag;
      if (tag.contains('+')) {
        final parts = tag.split('+');
        versionName = parts.first.trim();
        versionCode = int.tryParse(parts.last.trim()) ?? 0;
      }

      return UpdateManifest(
        versionName: versionName,
        versionCode: versionCode,
        apkUrl: apkUrl,
        changelog: cleanBody,
        forceUpdate: force,
      );
    }

    return null;
  }

  static String _cleanVersionName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('v') || trimmed.startsWith('V')) {
      return trimmed.substring(1).trim();
    }
    return trimmed;
  }
}

class UpdateCheckResult {
  const UpdateCheckResult._({
    required this.hasUpdate,
    this.current,
    this.manifest,
    this.error,
    this.notConfigured = false,
  });

  final bool hasUpdate;
  final AppVersionInfo? current;
  final UpdateManifest? manifest;
  final String? error;
  final bool notConfigured;

  factory UpdateCheckResult.notConfigured(AppVersionInfo current) =>
      UpdateCheckResult._(
        hasUpdate: false,
        current: current,
        notConfigured: true,
      );

  factory UpdateCheckResult.upToDate(
    AppVersionInfo current,
    UpdateManifest manifest,
  ) =>
      UpdateCheckResult._(
        hasUpdate: false,
        current: current,
        manifest: manifest,
      );

  factory UpdateCheckResult.available(
    AppVersionInfo current,
    UpdateManifest manifest,
  ) =>
      UpdateCheckResult._(
        hasUpdate: true,
        current: current,
        manifest: manifest,
      );

  factory UpdateCheckResult.failure(String error, {AppVersionInfo? current}) =>
      UpdateCheckResult._(
        hasUpdate: false,
        current: current,
        error: error,
      );
}

class AppUpdaterService {
  AppUpdaterService._();

  static const MethodChannel _channel = MethodChannel('com.sahib.stock/updater');

  static bool get isSupportedPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Returns true if [remote] represents a newer release than [current].
  static bool isUpdateAvailable({
    required AppVersionInfo current,
    required UpdateManifest remote,
  }) {
    if (remote.versionCode > 0 && current.versionCode > 0) {
      if (remote.versionCode != current.versionCode) {
        return remote.versionCode > current.versionCode;
      }
    }
    return compareSemver(remote.versionName, current.versionName) > 0;
  }

  /// Compares semantic versions like `1.2.3` vs `1.2.10`.
  /// Returns > 0 if [a] > [b], < 0 if [a] < [b], 0 if equal.
  static int compareSemver(String a, String b) {
    final partsA = a
        .split('+')
        .first
        .split('.')
        .map((e) => int.tryParse(e.trim()) ?? 0)
        .toList();
    final partsB = b
        .split('+')
        .first
        .split('.')
        .map((e) => int.tryParse(e.trim()) ?? 0)
        .toList();
    final maxLen = partsA.length > partsB.length ? partsA.length : partsB.length;
    for (int i = 0; i < maxLen; i++) {
      final numA = i < partsA.length ? partsA[i] : 0;
      final numB = i < partsB.length ? partsB[i] : 0;
      if (numA != numB) return numA.compareTo(numB);
    }
    return 0;
  }

  static Future<AppVersionInfo> getInstalledVersion() async {
    if (!isSupportedPlatform) {
      return const AppVersionInfo(versionName: '1.0.0', versionCode: 1);
    }
    try {
      final result =
          await _channel.invokeMapMethod<String, dynamic>('getAppVersion');
      if (result != null) {
        return AppVersionInfo(
          versionName: result['versionName']?.toString() ?? '1.0.0',
          versionCode: (result['versionCode'] as num?)?.toInt() ?? 1,
        );
      }
    } catch (_) {
      // Fallback if running in test/non-Android host
    }
    return const AppVersionInfo(versionName: '1.0.0', versionCode: 1);
  }

  static Future<bool> canInstallPackages() async {
    if (!isSupportedPlatform) return false;
    try {
      return await _channel.invokeMethod<bool>('canInstallPackages') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openInstallSettings() async {
    if (!isSupportedPlatform) return;
    await _channel.invokeMethod<void>('openInstallSettings');
  }

  static Future<void> installApk(String apkFilePath) async {
    if (!isSupportedPlatform) {
      throw UnsupportedError('APK installation is only supported on Android.');
    }
    await _channel.invokeMethod<void>('installApk', {'path': apkFilePath});
  }

  static Future<UpdateCheckResult> checkForUpdate({
    String? manifestUrl,
    http.Client? client,
  }) async {
    final current = await getInstalledVersion();
    final url = (manifestUrl ?? AppUpdateConfig.manifestUrl).trim();
    if (url.isEmpty) {
      return UpdateCheckResult.notConfigured(current);
    }

    final httpClient = client ?? http.Client();
    final shouldClose = client == null;
    try {
      final parsedUri = Uri.parse(url);
      final uri = parsedUri.host.contains('raw.githubusercontent.com')
          ? parsedUri.replace(
              queryParameters: {
                ...parsedUri.queryParameters,
                't': DateTime.now().millisecondsSinceEpoch.toString(),
              },
            )
          : parsedUri;
      final response = await httpClient
          .get(
            uri,
            headers: const {
              'Accept': 'application/json',
              'Cache-Control': 'no-cache',
            },
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        return UpdateCheckResult.failure(
          'Update server returned HTTP ${response.statusCode}.',
          current: current,
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return UpdateCheckResult.failure(
          'Invalid update manifest format.',
          current: current,
        );
      }

      final manifest = UpdateManifest.tryParseJson(decoded);
      if (manifest == null) {
        return UpdateCheckResult.failure(
          'No valid APK download link found in update feed.',
          current: current,
        );
      }

      if (isUpdateAvailable(current: current, remote: manifest)) {
        return UpdateCheckResult.available(current, manifest);
      }
      return UpdateCheckResult.upToDate(current, manifest);
    } catch (e) {
      return UpdateCheckResult.failure(
        'Could not check for updates: $e',
        current: current,
      );
    } finally {
      if (shouldClose) httpClient.close();
    }
  }

  /// Downloads the APK into `cacheDir/updates/` (matching Android FileProvider).
  static Future<String> downloadApk({
    required String url,
    required void Function(double progress, int receivedBytes, int totalBytes)
        onProgress,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final updatesDir = Directory('${tempDir.path}/updates');
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }

    final file = File('${updatesDir.path}/sahib-stock-update.apk');
    if (await file.exists()) {
      await file.delete();
    }

    final client = http.Client();
    IOSink? sink;
    try {
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request);
      if (response.statusCode != 200) {
        throw HttpException('Download failed with HTTP ${response.statusCode}');
      }

      final totalBytes = response.contentLength ?? 0;
      int receivedBytes = 0;
      sink = file.openWrite();

      await for (final chunk in response.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        final progress =
            totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : 0.0;
        onProgress(progress, receivedBytes, totalBytes);
      }

      await sink.flush();
      return file.path;
    } catch (_) {
      if (await file.exists()) {
        await file.delete();
      }
      rethrow;
    } finally {
      await sink?.close();
      client.close();
    }
  }
}
