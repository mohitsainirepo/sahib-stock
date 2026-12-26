import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sahib_stock/app.dart';
import 'package:sahib_stock/core/services/app_updater_service.dart';
import 'package:sahib_stock/core/services/gst_lookup_service.dart';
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

  group('Multi-Item Documents', () {
    test('postMrnDocument handles multiple items atomically', () {
      final ctrl = SahibController();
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
      final ctrl = SahibController();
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
      final ctrl = SahibController();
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

    await tester.pumpWidget(const SahibApp());
    await tester.pumpAndSettle();

    // 1. Login
    await tester.tap(find.text('Sign In'));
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

    await tester.tap(find.text('Suppliers (GST)'));
    await tester.pumpAndSettle();
    expect(find.text('Add Supplier'), findsOneWidget);
    await tester.tap(find.text('Add Supplier'));
    await tester.pumpAndSettle();
    expect(find.text('Fetch by GST'), findsOneWidget);
    expect(find.text('Manual Add'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Number Series & GST API'));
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

  group('GST Lookup, Suppliers & Number Series', () {
    test('GstLookupService validates Mod-36 checksum and decodes state/PAN', () {
      final valid = GstLookupService.withValidCheckDigit('03AAACS5678B1Z');
      expect(GstLookupService.validateGstin(valid), isNull);
      final decoded = GstLookupService.decode(valid);
      expect(decoded, isNotNull);
      expect(decoded!.stateCode, '03');
      expect(decoded.stateName, 'Punjab');
      expect(decoded.pan, 'AAACS5678B');
      expect(decoded.entityType, 'Company');

      final tampered = '${valid.substring(0, 14)}${valid[14] == '0' ? '1' : '0'}';
      expect(GstLookupService.validateGstin(tampered), isNotNull);
    });

    test('GstLookupService parses standard live API JSON response', () {
      final valid = GstLookupService.withValidCheckDigit('24AABCG1234A1Z');
      final decoded = GstLookupService.decode(valid)!;
      final res = GstLookupService.parseApiResponse(
        '{"data":{"lgnm":"Agro Test Pvt Ltd","tradeNam":"Agro Test","sts":"Active","pradr":{"addr":{"bno":"12","st":"GIDC","dst":"Ankleshwar","stcd":"Gujarat","pncd":"393002"}}}}',
        decoded,
      );
      expect(res, isNotNull);
      expect(res!.fromLiveApi, isTrue);
      expect(res.legalName, 'Agro Test Pvt Ltd');
      expect(res.city, 'Ankleshwar');
      expect(res.pincode, '393002');
    });

    test('Supplier CRUD logs audit trail and prevents duplicate GSTIN', () {
      final ctrl = SahibController();
      expect(
        ctrl.signIn(email: 'admin@sahib.com', password: 'password123'),
        isNull,
      );
      final initialCount = ctrl.allSuppliers.length;
      final gstin = GstLookupService.withValidCheckDigit('03AABCP9999K1Z');

      expect(
        ctrl.addSupplier(
          name: 'Punjab Agro Solvents',
          gstin: gstin,
          city: 'Ludhiana',
          isGstVerified: true,
        ),
        isNull,
      );
      expect(ctrl.allSuppliers.length, initialCount + 1);
      expect(
        ctrl.addSupplier(name: 'Dup GST Supplier', gstin: gstin),
        isNotNull,
      );

      final added = ctrl.findSupplierByName('Punjab Agro Solvents')!;
      expect(
        ctrl.updateSupplier(
          id: added.id,
          name: 'Punjab Agro Solvents LLP',
          gstin: gstin,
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
      final ctrl = SahibController();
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
  });
}
