import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahib_stock/app.dart';
import 'package:sahib_stock/core/services/app_updater_service.dart';
import 'package:sahib_stock/core/theme/sahib_theme.dart';
import 'package:sahib_stock/core/utils/responsive.dart';
import 'package:sahib_stock/core/utils/stock_calculator.dart';
import 'package:sahib_stock/models/app_models.dart';
import 'package:sahib_stock/models/enums.dart';
import 'package:sahib_stock/screens/home_shell.dart';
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

  group('Multi-Item Documents', () {
    test('postMrnDocument handles multiple items atomically', () {
      final ctrl = SahibController(useDemoData: true);
      expect(
        ctrl.signIn(email: 'admin@sahib.com', password: 'password123'),
        isNull,
      );
      final rm = ctrl.rawMaterialsAt('loc_ldh').first;
      final bk = ctrl.bulkItemsAt('loc_ldh').first;
      final rmStart = rm.systemStock;
      final bkStart = bk.systemStock;

      final err = ctrl.postMrnDocument(
        locationId: 'loc_ldh',
        mrnNo: 'MRN-MULTI-1',
        supplierName: 'Multi Vendor',
        invoiceNo: 'INV-99',
        vehicleNo: 'PB-10-ZZ-9999',
        qcStatus: MrnQcStatus.accepted,
        lines: [
          DocumentLineItem(
            itemId: rm.id,
            itemCode: rm.code,
            itemName: rm.name,
            module: StockModule.rawMaterial,
            quantity: 120,
            unit: rm.unit,
            batchNo: 'B-1',
          ),
          DocumentLineItem(
            itemId: bk.id,
            itemCode: bk.code,
            itemName: bk.name,
            module: StockModule.bulk,
            quantity: 300,
            unit: bk.unit,
            batchNo: 'B-2',
          ),
        ],
        notes: 'Combined truck delivery',
      );

      expect(err, isNull);
      expect(
        ctrl.rawMaterials.firstWhere((e) => e.id == rm.id).systemStock,
        rmStart + 120,
      );
      expect(
        ctrl.bulkItems.firstWhere((e) => e.id == bk.id).systemStock,
        bkStart + 300,
      );
      expect(ctrl.documents.first.items.length, 2);
    });

    test('postTransferDocument transfers multiple items atomically', () {
      final ctrl = SahibController(useDemoData: true);
      expect(
        ctrl.signIn(email: 'admin@sahib.com', password: 'password123'),
        isNull,
      );
      final rm1 = ctrl.rawMaterialsAt('loc_ldh')[0];
      final rm2 = ctrl.rawMaterialsAt('loc_ldh')[1];
      final rm1Start = rm1.systemStock;
      final rm2Start = rm2.systemStock;

      final err = ctrl.postTransferDocument(
        sourceLocationId: 'loc_ldh',
        destinationLocationId: 'loc_bti',
        transferNo: 'TRF-MULTI-1',
        vehicleNo: 'PB-10-TT-1122',
        lines: [
          DocumentLineItem(
            itemId: rm1.id,
            itemCode: rm1.code,
            itemName: rm1.name,
            module: StockModule.rawMaterial,
            quantity: 100,
            unit: rm1.unit,
            batchNo: rm1.batchNo,
          ),
          DocumentLineItem(
            itemId: rm2.id,
            itemCode: rm2.code,
            itemName: rm2.name,
            module: StockModule.rawMaterial,
            quantity: 200,
            unit: rm2.unit,
            batchNo: rm2.batchNo,
          ),
        ],
        notes: 'Restock Bathinda godown',
      );

      expect(err, isNull);
      expect(
        ctrl.rawMaterials.firstWhere((e) => e.id == rm1.id).systemStock,
        rm1Start - 100,
      );
      expect(
        ctrl.rawMaterials.firstWhere((e) => e.id == rm2.id).systemStock,
        rm2Start - 200,
      );
      expect(ctrl.findRawMaterialByCodeAt(rm1.code, 'loc_bti')!.systemStock, 100);
      expect(ctrl.findRawMaterialByCodeAt(rm2.code, 'loc_bti')!.systemStock, 200);
    });

    test('postProductionIssueDocument deducts multiple items strictly for production',
        () {
      final ctrl = SahibController(useDemoData: true);
      expect(
        ctrl.signIn(email: 'admin@sahib.com', password: 'password123'),
        isNull,
      );
      final rm1 = ctrl.rawMaterialsAt('loc_ldh')[0];
      final rm2 = ctrl.rawMaterialsAt('loc_ldh')[1];
      final start1 = rm1.systemStock;
      final start2 = rm2.systemStock;

      final err = ctrl.postProductionIssueDocument(
        locationId: 'loc_ldh',
        issueNo: 'ISS-MULTI-1',
        productionLine: 'Blending Line A',
        productionBatchNo: 'PROD-2026-99',
        lines: [
          DocumentLineItem(
            itemId: rm1.id,
            itemCode: rm1.code,
            itemName: rm1.name,
            module: StockModule.rawMaterial,
            quantity: 50,
            unit: rm1.unit,
            batchNo: rm1.batchNo,
          ),
          DocumentLineItem(
            itemId: rm2.id,
            itemCode: rm2.code,
            itemName: rm2.name,
            module: StockModule.rawMaterial,
            quantity: 75,
            unit: rm2.unit,
            batchNo: rm2.batchNo,
          ),
        ],
        notes: 'Batch formulation',
      );

      expect(err, isNull);
      expect(
        ctrl.rawMaterials.firstWhere((e) => e.id == rm1.id).systemStock,
        start1 - 50,
      );
      expect(
        ctrl.rawMaterials.firstWhere((e) => e.id == rm2.id).systemStock,
        start2 - 75,
      );
      expect(ctrl.documents.first.productionBatchNo, 'PROD-2026-99');
    });
  });

  testWidgets('Full mobile Android audit (360x800) with Docs hub & clean cards',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final ctrl = SahibController(useDemoData: true);
    ctrl.signIn(email: 'admin@sahib.com', password: 'password123');
    addTearDown(ctrl.dispose);

    await tester.pumpWidget(
      SahibScope(
        controller: ctrl,
        child: MaterialApp(
          theme: SahibTheme.buildLight(AccentPreset.royalBlue),
          home: const HomeShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 2. Dashboard quick actions -> MRN, Transfer, Prod. Issue
    await tester.tap(find.text('+ MRN'));
    await tester.pumpAndSettle();
    expect(find.text('New MRN'), findsOneWidget);
    expect(find.text('Received Items (0)'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Transfer'));
    await tester.pumpAndSettle();
    expect(find.text('New Stock Transfer'), findsOneWidget);
    expect(find.text('Items to Transfer (0)'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Prod. Issue'));
    await tester.pumpAndSettle();
    expect(find.text('Production Issue'), findsOneWidget);
    expect(find.text('Production Batch Details'), findsOneWidget);
    expect(find.text('Issue (0)'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // 3. Docs hub tab & Document Detail screen
    await tester.tap(find.byIcon(Icons.description_outlined).last);
    await tester.pumpAndSettle();
    expect(find.text('MRN-2026-418'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MRN-2026-418'));
    await tester.pumpAndSettle();
    expect(find.text('Line Items (2)'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // 4. Clean Raw Material tab -> only Count button on cards!
    await tester.tap(find.byIcon(Icons.science_outlined).last);
    await tester.pumpAndSettle();
    expect(find.text('Count'), findsWidgets);
    expect(find.text('In / Out'), findsNothing);
    await tester.tap(find.text('Count').first);
    await tester.pumpAndSettle();
    expect(find.text('Packs + Loose'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // 5. Clean Bulk tab -> only Dip button on cards!
    await tester.tap(find.byIcon(Icons.propane_tank_outlined).last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Dip'), findsWidgets);
    await tester.tap(find.widgetWithText(FilledButton, 'Dip').first);
    await tester.pumpAndSettle();
    expect(find.text('Tank Dip'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // 6. Approvals opened from top-bar badged icon
    await tester.tap(find.byIcon(Icons.fact_check_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Pending Approvals'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // 7. Audit tab
    await tester.tap(find.byIcon(Icons.history_outlined).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 8. Profile & Settings -> Material Centres -> Users & Roles
    await tester.tap(find.text('HS'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & Settings'), findsOneWidget);
    await tester.tap(find.text('Material Centres'));
    await tester.pumpAndSettle();
    expect(find.text('Add Centre'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Suppliers'));
    await tester.pumpAndSettle();
    expect(find.text('Add Supplier'), findsOneWidget);
    await tester.tap(find.text('Add Supplier'));
    await tester.pumpAndSettle();
    expect(find.text('Business Details'), findsOneWidget);
    expect(find.text('Save Supplier'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Number Series'));
    await tester.pumpAndSettle();
    expect(find.text('SKU, Batch & Voucher Series'), findsOneWidget);
    await tester.tap(find.text('Raw Material SKU'));
    await tester.pumpAndSettle();
    expect(find.text('LIVE PREVIEW'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, -150));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Users & Roles'));
    await tester.pumpAndSettle();
    expect(find.text('Add User'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  group('Suppliers, Number Series & Auth UI', () {
    test('Supplier CRUD logs audit trail and prevents duplicate name', () {
      final ctrl = SahibController(useDemoData: true);
      expect(
        ctrl.signIn(email: 'admin@sahib.com', password: 'password123'),
        isNull,
      );
      final initialCount = ctrl.allSuppliers.length;

      expect(
        ctrl.addSupplier(
          name: 'Punjab Agro Solvents',
          city: 'Ludhiana',
          phone: '+91 98140 12345',
        ),
        isNull,
      );
      expect(ctrl.allSuppliers.length, initialCount + 1);
      expect(
        ctrl.addSupplier(name: 'Punjab Agro Solvents', city: 'Bathinda'),
        isNotNull,
      );

      final added = ctrl.findSupplierByName('Punjab Agro Solvents')!;
      expect(
        ctrl.updateSupplier(
          id: added.id,
          name: 'Punjab Agro Solvents LLP',
          city: 'Jalandhar',
        ),
        isNull,
      );
      expect(
        ctrl.deleteSupplier(
          ctrl.findSupplierByName('Punjab Agro Solvents LLP')!,
        ),
        isNull,
      );
      expect(ctrl.allSuppliers.length, initialCount);
    });

    test('Number series auto-generates and increments sequence on save', () {
      final ctrl = SahibController(useDemoData: true);
      expect(
        ctrl.signIn(email: 'admin@sahib.com', password: 'password123'),
        isNull,
      );
      final firstSku = ctrl.nextRawSku(categoryCode: 'TEC');
      expect(firstSku, 'RM-TEC-701');
      final firstBatch = ctrl.nextRawBatch();

      expect(
        ctrl.addRawMaterial(
          code: firstSku,
          name: 'Test Technical',
          category: RawMaterialCategory.technical,
          locationId: 'loc_ldh',
          unit: 'kg',
          defaultPackSize: 50,
          defaultTareKg: 1,
          minStock: 100,
          openingStock: 500,
          supplier: 'Gujarat Agro Chem',
          batchNo: firstBatch,
        ),
        isNull,
      );
      expect(ctrl.nextRawSku(categoryCode: 'TEC'), 'RM-TEC-702');
      expect(ctrl.nextRawBatch(), isNot(firstBatch));
    });

    test('Production controller starts empty without demo accounts or seed data',
        () {
      final ctrl = SahibController();
      expect(ctrl.useDemoData, isFalse);
      expect(ctrl.demoUsers, isEmpty);
      expect(ctrl.allSuppliers, isEmpty);
      expect(ctrl.rawMaterials, isEmpty);
      expect(ctrl.bulkItems, isEmpty);
      expect(ctrl.documents, isEmpty);
      expect(ctrl.movements, isEmpty);
      expect(ctrl.approvals, isEmpty);
      expect(ctrl.auditLogs, isEmpty);
      ctrl.dispose();
    });

    testWidgets('Login screen exposes Create Account and Forgot Password',
        (tester) async {
      await tester.pumpWidget(const SahibApp());
      await tester.pumpAndSettle();
      expect(find.textContaining('Demo Accounts'), findsNothing);
      expect(find.text('admin@sahib.com'), findsNothing);
      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('Register for Sahib Stock'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
    });
  });
}
