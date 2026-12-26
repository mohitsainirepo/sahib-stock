import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahib_stock/app.dart';
import 'package:sahib_stock/core/services/app_updater_service.dart';
import 'package:sahib_stock/core/utils/stock_calculator.dart';
import 'package:sahib_stock/models/app_models.dart';

void main() {
  group('StockCalculator', () {
    test('calculates units plus loose correctly', () {
      expect(
        StockCalculator.unitsPlusLoose(
          fullUnits: 12,
          unitSize: 200,
          looseQty: 18.5,
        ),
        2418.5,
      );
    });

    test('calculates gross minus tare and clamps negative to zero', () {
      expect(
        StockCalculator.grossMinusTare(grossWeight: 36.5, tareWeight: 18),
        18.5,
      );
      expect(
        StockCalculator.grossMinusTare(grossWeight: 10, tareWeight: 15),
        0,
      );
    });

    test('converts liters and kg using density', () {
      expect(
        StockCalculator.litersToKg(liters: 1000, densityKgPerL: 0.96),
        closeTo(960, 0.001),
      );
      expect(
        StockCalculator.kgToLiters(kg: 1180, densityKgPerL: 1.18),
        closeTo(1000, 0.001),
      );
    });

    test('interpolates tank dip reading from calibrated chart', () {
      const chart = [
        DipPoint(cm: 0, liters: 0),
        DipPoint(cm: 100, liters: 5000),
        DipPoint(cm: 200, liters: 10000),
      ];
      expect(
        StockCalculator.tankDipToLiters(
          dipCm: 150,
          litersPerCm: null,
          dipChart: chart,
        ),
        closeTo(7500, 0.001),
      );
    });
  });

  group('AppUpdaterService', () {
    test('parses custom version.json manifest', () {
      final manifest = UpdateManifest.tryParseJson({
        'versionCode': 2,
        'versionName': '1.0.1',
        'apkUrl': 'https://example.com/sahib.apk',
        'changelog': 'Bug fixes',
        'forceUpdate': true,
      });
      expect(manifest, isNotNull);
      expect(manifest!.versionCode, 2);
      expect(manifest.versionName, '1.0.1');
      expect(manifest.forceUpdate, isTrue);
    });

    test('parses GitHub Releases API JSON with apk asset and [FORCE]', () {
      final manifest = UpdateManifest.tryParseJson({
        'tag_name': 'v1.2.0+5',
        'body': '[FORCE] New tank dip calculator',
        'assets': [
          {
            'name': 'notes.txt',
            'browser_download_url': 'https://example.com/notes.txt',
          },
          {
            'name': 'app-release.apk',
            'browser_download_url': 'https://example.com/app-release.apk',
          },
        ],
      });
      expect(manifest, isNotNull);
      expect(manifest!.versionName, '1.2.0');
      expect(manifest.versionCode, 5);
      expect(manifest.apkUrl, 'https://example.com/app-release.apk');
      expect(manifest.forceUpdate, isTrue);
      expect(manifest.changelog, 'New tank dip calculator');
    });

    test('detects update availability by versionCode and semver', () {
      const current = AppVersionInfo(versionName: '1.0.0', versionCode: 1);
      const newerByCode = UpdateManifest(
        versionName: '1.0.0',
        versionCode: 2,
        apkUrl: 'https://example.com/app.apk',
        changelog: '',
        forceUpdate: false,
      );
      const newerBySemver = UpdateManifest(
        versionName: '1.1.0',
        versionCode: 0,
        apkUrl: 'https://example.com/app.apk',
        changelog: '',
        forceUpdate: false,
      );
      const same = UpdateManifest(
        versionName: '1.0.0',
        versionCode: 1,
        apkUrl: 'https://example.com/app.apk',
        changelog: '',
        forceUpdate: false,
      );

      expect(
        AppUpdaterService.isUpdateAvailable(
          current: current,
          remote: newerByCode,
        ),
        isTrue,
      );
      expect(
        AppUpdaterService.isUpdateAvailable(
          current: current,
          remote: newerBySemver,
        ),
        isTrue,
      );
      expect(
        AppUpdaterService.isUpdateAvailable(current: current, remote: same),
        isFalse,
      );
    });
  });

  testWidgets('SahibApp login, full-screen Add Raw Material, and Settings work',
      (tester) async {
    tester.view.physicalSize = const Size(1100, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const SahibApp());
    await tester.pumpAndSettle();

    expect(find.text('Sahib Stock'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);

    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    // Wide screen shows NavigationRail with Settings
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Sahib Pesticides & Fertilizer'), findsOneWidget);

    // Open full-screen Add Raw Material page (not a popup dialog)
    final newRmFinder = find.text('New Raw Material');
    await tester.ensureVisible(newRmFinder);
    await tester.pumpAndSettle();
    await tester.tap(newRmFinder);
    await tester.pumpAndSettle();
    expect(find.text('Add Raw Material'), findsOneWidget);
    expect(find.text('Save Raw Material'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // Navigate to Settings & Profile
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Appearance & Theme'), findsOneWidget);
    expect(find.text('Workspace Customisation'), findsOneWidget);

    // Switch to Dark mode live
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SahibApp renders cleanly on compact phone viewport',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const SahibApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
