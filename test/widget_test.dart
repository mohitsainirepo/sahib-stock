import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahib_stock/app.dart';
import 'package:sahib_stock/core/services/app_updater_service.dart';
import 'package:sahib_stock/core/utils/responsive.dart';
import 'package:sahib_stock/core/utils/stock_calculator.dart';
import 'package:sahib_stock/models/app_models.dart';
import 'package:sahib_stock/models/enums.dart';
import 'package:sahib_stock/state/sahib_controller.dart';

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

  testWidgets('ResponsiveContainer never stretches vertically', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          bottomNavigationBar: ResponsiveContainer(
            child: SizedBox(height: 56, child: Text('Bottom')),
          ),
          body: Center(child: Text('Body')),
        ),
      ),
    );
    final bottomRect = tester.getRect(find.byType(ResponsiveContainer));
    expect(bottomRect.height, lessThan(100));
    expect(bottomRect.top, greaterThan(400));
  });

  group('MRN & Stock Transfer', () {
    test('MRN Accepted adds stock while QC Hold preserves book stock', () {
      final ctrl = SahibController();
      expect(
        ctrl.signIn(email: 'admin@sahib.com', password: 'password123'),
        isNull,
      );
      final item = ctrl.rawMaterials.first;
      final start = item.systemStock;

      expect(
        ctrl.recordRawMaterialMrn(
          item: item,
          quantity: 100,
          mrnNo: 'MRN-TEST-1',
          supplierName: 'Test Supplier',
          invoiceNo: 'INV-1',
          vehicleNo: '',
          batchNo: 'B-1',
          qcStatus: MrnQcStatus.qcHold,
          notes: 'Awaiting lab test',
        ),
        isNull,
      );
      expect(
        ctrl.rawMaterials.firstWhere((e) => e.id == item.id).systemStock,
        start,
      );

      expect(
        ctrl.recordRawMaterialMrn(
          item: item,
          quantity: 150,
          mrnNo: 'MRN-TEST-2',
          supplierName: 'Test Supplier',
          invoiceNo: 'INV-2',
          vehicleNo: '',
          batchNo: 'B-2',
          qcStatus: MrnQcStatus.accepted,
          notes: 'Passed QC',
        ),
        isNull,
      );
      expect(
        ctrl.rawMaterials.firstWhere((e) => e.id == item.id).systemStock,
        start + 150,
      );
    });

    test('Stock Transfer deducts source and creates/adds at destination', () {
      final ctrl = SahibController();
      expect(
        ctrl.signIn(email: 'admin@sahib.com', password: 'password123'),
        isNull,
      );
      final src = ctrl.rawMaterials.firstWhere((e) => e.id == 'rm_01');
      final srcStart = src.systemStock;
      const dstLoc = 'loc_bti';

      expect(
        ctrl.transferRawMaterial(
          sourceItem: src,
          destinationLocationId: dstLoc,
          quantity: 250,
          transferNo: 'TRF-TEST-1',
          vehicleNo: 'PB-10-AA-1111',
          batchNo: src.batchNo,
          notes: 'Inter-godown transfer',
        ),
        isNull,
      );

      expect(
        ctrl.rawMaterials.firstWhere((e) => e.id == src.id).systemStock,
        srcStart - 250,
      );
      final dst = ctrl.findRawMaterialByCodeAt(src.code, dstLoc);
      expect(dst, isNotNull);
      expect(dst!.systemStock, 250);
    });
  });

  testWidgets('Full mobile Android audit (360x800) across all screens & sheets',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const SahibApp());
    await tester.pumpAndSettle();

    // 1. Login
    expect(find.text('Sahib Stock'), findsOneWidget);
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 2. Dashboard -> Open full-screen Add Raw Material & verify bottom bar stays at bottom!
    final newMat = find.text('New Material');
    await tester.ensureVisible(newMat);
    await tester.pumpAndSettle();
    await tester.tap(newMat);
    await tester.pumpAndSettle();

    final rmAppBarRect = tester.getRect(find.text('Add Raw Material'));
    final rmSaveRect = tester.getRect(find.text('Save Material'));
    expect(rmAppBarRect.top, lessThan(80));
    expect(rmSaveRect.top, greaterThan(680));
    expect(find.text('Basic Details'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // 3. Dashboard -> Open full-screen Add Bulk & verify bottom bar stays at bottom!
    final newBulk = find.text('New Bulk');
    await tester.ensureVisible(newBulk);
    await tester.pumpAndSettle();
    await tester.tap(newBulk);
    await tester.pumpAndSettle();

    final bkAppBarRect = tester.getRect(find.text('Add Bulk Product'));
    final bkSaveRect = tester.getRect(find.text('Save Bulk'));
    expect(bkAppBarRect.top, lessThan(80));
    expect(bkSaveRect.top, greaterThan(680));
    expect(find.text('Bulk Formulation & Location'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // 4. Raw Material tab -> MRN, Transfer, Issue / Out sheet, Count sheet
    await tester.tap(find.byIcon(Icons.science_outlined).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('MRN').first);
    await tester.pumpAndSettle();
    expect(find.text('Material Receipt Note'), findsOneWidget);
    expect(find.text('Post MRN'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Transfer').first);
    await tester.pumpAndSettle();
    expect(find.text('Stock Transfer'), findsOneWidget);
    expect(find.text('Confirm Transfer'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Issue / Out').first);
    await tester.pumpAndSettle();
    expect(find.text('Issue Stock'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Count').first);
    await tester.pumpAndSettle();
    expect(find.text('Packs + Loose'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // 5. Bulk tab + Dip/Count sheet
    await tester.tap(find.byIcon(Icons.propane_tank_outlined).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Dip / Count').first);
    await tester.pumpAndSettle();
    expect(find.text('Tank Dip'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // 6. Approvals & Audit tabs
    await tester.tap(find.byIcon(Icons.fact_check_outlined).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.history_outlined).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 7. Profile & Settings -> Material Centres -> Users & Roles -> Dark Mode
    await tester.tap(find.text('HS'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & Settings'), findsOneWidget);
    expect(find.text('Administration'), findsOneWidget);

    await tester.tap(find.text('Material Centres'));
    await tester.pumpAndSettle();
    expect(find.text('Add Centre'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Add Centre'));
    await tester.pumpAndSettle();
    expect(find.text('Add Material Centre'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Users & Roles'));
    await tester.pumpAndSettle();
    expect(find.text('Add User'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Add User'));
    await tester.pumpAndSettle();
    expect(find.text('Create User'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Save Name'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    final darkBtn = find.text('Dark');
    await tester.ensureVisible(darkBtn);
    await tester.pumpAndSettle();
    await tester.tap(darkBtn);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
