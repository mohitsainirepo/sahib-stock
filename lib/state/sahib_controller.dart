import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import 'seed_data.dart';

class SahibController extends ChangeNotifier {
  SahibController() {
    _locations = List.of(SeedData.locations);
    _users = List.of(SeedData.users);
    _rawMaterials = List.of(SeedData.rawMaterials);
    _bulkItems = List.of(SeedData.bulkItems);
    _movements = List.of(SeedData.movements);
    _approvals = List.of(SeedData.approvals);
    _auditLogs = List.of(SeedData.auditLogs);
  }

  late final List<StockLocation> _locations;
  late List<AppUser> _users;
  late List<RawMaterialItem> _rawMaterials;
  late List<BulkItem> _bulkItems;
  late List<StockMovement> _movements;
  late List<ApprovalRequest> _approvals;
  late List<AuditLogEntry> _auditLogs;

  AppUser? _currentUser;
  String? _selectedLocationId; // null means 'All accessible locations'
  int _idCounter = 200;

  // Theme & app customisation settings
  ThemeMode _themeMode = ThemeMode.system;
  AccentPreset _accentPreset = AccentPreset.royalBlue;
  AppTextScale _textScale = AppTextScale.normal;
  int _defaultTabIndex = 0;
  String _defaultRawUnit = 'kg';
  bool _showLowStockBadges = true;
  bool _autoCheckUpdates = true;

  AppUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  String? get selectedLocationId => _selectedLocationId;

  ThemeMode get themeMode => _themeMode;
  AccentPreset get accentPreset => _accentPreset;
  AppTextScale get textScale => _textScale;
  int get defaultTabIndex => _defaultTabIndex;
  String get defaultRawUnit => _defaultRawUnit;
  bool get showLowStockBadges => _showLowStockBadges;
  bool get autoCheckUpdates => _autoCheckUpdates;

  Future<void> loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final modeIndex = prefs.getInt('themeMode');
      if (modeIndex != null && modeIndex >= 0 && modeIndex < ThemeMode.values.length) {
        _themeMode = ThemeMode.values[modeIndex];
      }
      final accentIndex = prefs.getInt('accentPreset');
      if (accentIndex != null &&
          accentIndex >= 0 &&
          accentIndex < AccentPreset.values.length) {
        _accentPreset = AccentPreset.values[accentIndex];
      }
      final scaleIndex = prefs.getInt('textScale');
      if (scaleIndex != null &&
          scaleIndex >= 0 &&
          scaleIndex < AppTextScale.values.length) {
        _textScale = AppTextScale.values[scaleIndex];
      }
      _defaultTabIndex = (prefs.getInt('defaultTabIndex') ?? 0).clamp(0, 2);
      _defaultRawUnit = prefs.getString('defaultRawUnit') ?? 'kg';
      _showLowStockBadges = prefs.getBool('showLowStockBadges') ?? true;
      _autoCheckUpdates = prefs.getBool('autoCheckUpdates') ?? true;
      notifyListeners();
    } catch (_) {
      // Gracefully keep defaults in test or restricted environments
    }
  }

  Future<void> _savePref(void Function(SharedPreferences prefs) write) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      write(prefs);
    } catch (_) {
      // Ignore storage errors silently in ephemeral test contexts
    }
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    _savePref((p) => p.setInt('themeMode', mode.index));
    notifyListeners();
  }

  void setAccentPreset(AccentPreset preset) {
    if (_accentPreset == preset) return;
    _accentPreset = preset;
    _savePref((p) => p.setInt('accentPreset', preset.index));
    notifyListeners();
  }

  void setTextScale(AppTextScale scale) {
    if (_textScale == scale) return;
    _textScale = scale;
    _savePref((p) => p.setInt('textScale', scale.index));
    notifyListeners();
  }

  void setDefaultTabIndex(int tabIndex) {
    final clamped = tabIndex.clamp(0, 2);
    if (_defaultTabIndex == clamped) return;
    _defaultTabIndex = clamped;
    _savePref((p) => p.setInt('defaultTabIndex', clamped));
    notifyListeners();
  }

  void setDefaultRawUnit(String unit) {
    if (_defaultRawUnit == unit) return;
    _defaultRawUnit = unit;
    _savePref((p) => p.setString('defaultRawUnit', unit));
    notifyListeners();
  }

  void setShowLowStockBadges(bool value) {
    if (_showLowStockBadges == value) return;
    _showLowStockBadges = value;
    _savePref((p) => p.setBool('showLowStockBadges', value));
    notifyListeners();
  }

  void setAutoCheckUpdates(bool value) {
    if (_autoCheckUpdates == value) return;
    _autoCheckUpdates = value;
    _savePref((p) => p.setBool('autoCheckUpdates', value));
    notifyListeners();
  }

  String? updateProfileName(String newName) {
    final user = _currentUser;
    if (user == null) return 'Not signed in.';
    final trimmed = newName.trim();
    if (trimmed.length < 2) return 'Display name must be at least 2 characters.';
    if (trimmed == user.name) return null;

    final oldName = user.name;
    final updated = user.copyWith(name: trimmed);
    _currentUser = updated;
    final idx = _users.indexWhere((u) => u.id == user.id);
    if (idx != -1) _users[idx] = updated;

    _appendAudit(
      module: StockModule.system,
      locationId: 'all',
      action: 'PROFILE_UPDATED',
      targetName: user.email,
      beforeValue: oldName,
      afterValue: trimmed,
      reason: 'User updated display name from Profile settings',
    );
    notifyListeners();
    return null;
  }

  List<StockLocation> get accessibleLocations {
    final user = _currentUser;
    if (user == null) return const [];
    return _locations.where((l) => user.canAccessLocation(l.id)).toList();
  }

  StockLocation? locationById(String id) {
    for (final loc in _locations) {
      if (loc.id == id) return loc;
    }
    return null;
  }

  String locationName(String id) => locationById(id)?.name ?? id;

  List<RawMaterialItem> get rawMaterials => _rawMaterials.where((item) {
        final user = _currentUser;
        if (user == null || !user.canAccessLocation(item.locationId)) {
          return false;
        }
        if (_selectedLocationId != null && item.locationId != _selectedLocationId) {
          return false;
        }
        return true;
      }).toList();

  List<BulkItem> get bulkItems => _bulkItems.where((item) {
        final user = _currentUser;
        if (user == null || !user.canAccessLocation(item.locationId)) {
          return false;
        }
        if (_selectedLocationId != null && item.locationId != _selectedLocationId) {
          return false;
        }
        return true;
      }).toList();

  List<StockMovement> get movements => _movements.where((mv) {
        final user = _currentUser;
        if (user == null || !user.canAccessLocation(mv.locationId)) {
          return false;
        }
        if (_selectedLocationId != null && mv.locationId != _selectedLocationId) {
          return false;
        }
        return true;
      }).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<ApprovalRequest> get approvals => _approvals.where((ap) {
        final user = _currentUser;
        if (user == null || !user.canAccessLocation(ap.locationId)) {
          return false;
        }
        if (_selectedLocationId != null && ap.locationId != _selectedLocationId) {
          return false;
        }
        return true;
      }).toList()
        ..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));

  int get pendingApprovalCount =>
      approvals.where((a) => a.status == ApprovalStatus.pending).length;

  List<AuditLogEntry> get auditLogs {
    final user = _currentUser;
    if (user == null) return const [];
    final list = _auditLogs.where((log) {
      if (!user.canAccessLocation(log.locationId) && log.locationId != 'all') {
        return false;
      }
      if (user.role == UserRole.storekeeper && log.userName != user.name) {
        return false;
      }
      if (_selectedLocationId != null &&
          log.locationId != _selectedLocationId &&
          log.locationId != 'all') {
        return false;
      }
      return true;
    }).toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  List<AppUser> get demoUsers => _users;

  String? signIn({required String email, required String password}) {
    final normalizedEmail = email.trim().toLowerCase();
    for (final user in _users) {
      if (user.email.toLowerCase() == normalizedEmail &&
          user.password == password) {
        _currentUser = user;
        _selectedLocationId =
            user.role.canViewAllLocations ? null : user.assignedLocationIds.first;
        _appendAudit(
          module: StockModule.system,
          locationId: _selectedLocationId ?? 'all',
          action: 'USER_SIGNED_IN',
          targetName: user.email,
          beforeValue: '-',
          afterValue: 'Active (${user.role.label})',
          reason: 'Email & password sign-in',
        );
        notifyListeners();
        return null;
      }
    }
    return 'Invalid email or password.';
  }

  void signOut() {
    final user = _currentUser;
    if (user != null) {
      _appendAudit(
        module: StockModule.system,
        locationId: 'all',
        action: 'USER_SIGNED_OUT',
        targetName: user.email,
        beforeValue: 'Active',
        afterValue: 'Signed Out',
        reason: 'Manual sign-out',
      );
    }
    _currentUser = null;
    _selectedLocationId = null;
    notifyListeners();
  }

  void selectLocation(String? locationId) {
    _selectedLocationId = locationId;
    notifyListeners();
  }

  String _nextId(String prefix) => '${prefix}_${_idCounter++}';

  void _appendAudit({
    required StockModule module,
    required String locationId,
    required String action,
    required String targetName,
    required String beforeValue,
    required String afterValue,
    required String reason,
  }) {
    final user = _currentUser;
    if (user == null) return;
    _auditLogs.insert(
      0,
      AuditLogEntry(
        id: _nextId('log'),
        module: module,
        locationId: locationId,
        action: action,
        targetName: targetName,
        beforeValue: beforeValue,
        afterValue: afterValue,
        reason: reason.trim().isEmpty ? 'No remarks' : reason.trim(),
        userName: user.name,
        userRole: user.role.label,
        timestamp: DateTime.now(),
      ),
    );
  }

  String nextMrnNumber() => 'MRN-${DateTime.now().year}-${420 + _movements.length}';
  String nextTransferNumber() =>
      'TRF-${DateTime.now().year}-${101 + _movements.length}';
  String nextIssueNumber() =>
      'ISS-${DateTime.now().year}-${905 + _movements.length}';

  RawMaterialItem? findRawMaterialByCodeAt(String code, String locationId) {
    final normalized = code.trim().toUpperCase();
    for (final item in _rawMaterials) {
      if (item.code.toUpperCase() == normalized &&
          item.locationId == locationId) {
        return item;
      }
    }
    return null;
  }

  BulkItem? findBulkByCodeAt(String code, String locationId) {
    final normalized = code.trim().toUpperCase();
    for (final item in _bulkItems) {
      if (item.code.toUpperCase() == normalized &&
          item.locationId == locationId) {
        return item;
      }
    }
    return null;
  }

  /// Record a Material Receipt Note (MRN) for Raw Material.
  String? recordRawMaterialMrn({
    required RawMaterialItem item,
    required double quantity,
    required String mrnNo,
    required String supplierName,
    required String invoiceNo,
    required String vehicleNo,
    required String batchNo,
    required MrnQcStatus qcStatus,
    required String notes,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canRecordMovement) {
      return 'Your role cannot record MRNs.';
    }
    if (quantity <= 0) return 'Received quantity must be greater than zero.';

    final idx = _rawMaterials.indexWhere((e) => e.id == item.id);
    if (idx == -1) return 'Raw material item not found.';

    final before = _rawMaterials[idx].systemStock;
    final after = qcStatus == MrnQcStatus.accepted ? before + quantity : before;

    if (qcStatus == MrnQcStatus.accepted) {
      _rawMaterials[idx] = _rawMaterials[idx].copyWith(
        systemStock: after,
        batchNo: batchNo.trim().isEmpty ? item.batchNo : batchNo.trim(),
      );
    }

    final ref = mrnNo.trim().isEmpty ? nextMrnNumber() : mrnNo.trim();
    _movements.insert(
      0,
      StockMovement(
        id: _nextId('mv'),
        module: StockModule.rawMaterial,
        type: MovementType.mrn,
        locationId: item.locationId,
        itemId: item.id,
        itemName: item.name,
        quantity: quantity,
        unit: item.unit,
        partyOrTarget:
            supplierName.trim().isEmpty ? item.supplier : supplierName.trim(),
        referenceNo: ref,
        invoiceNo: invoiceNo.trim().isEmpty ? null : invoiceNo.trim(),
        vehicleNo: vehicleNo.trim().isEmpty ? null : vehicleNo.trim(),
        qcStatus: qcStatus,
        batchNo: batchNo.trim().isEmpty ? item.batchNo : batchNo.trim(),
        notes: notes.trim(),
        createdByName: user.name,
        createdByRole: user.role.label,
        createdAt: DateTime.now(),
      ),
    );

    _appendAudit(
      module: StockModule.rawMaterial,
      locationId: item.locationId,
      action: qcStatus == MrnQcStatus.accepted ? 'RM_MRN_ACCEPTED' : 'RM_MRN_HOLD',
      targetName: item.name,
      beforeValue: SahibFormat.qty(before, unit: item.unit),
      afterValue: qcStatus == MrnQcStatus.accepted
          ? SahibFormat.qty(after, unit: item.unit)
          : '${SahibFormat.qty(before, unit: item.unit)} (QC Hold: +${SahibFormat.qty(quantity, unit: item.unit)})',
      reason:
          '$ref · ${supplierName.trim().isEmpty ? item.supplier : supplierName.trim()}${invoiceNo.trim().isEmpty ? '' : ' · Inv ${invoiceNo.trim()}'}${notes.trim().isEmpty ? '' : ' (${notes.trim()})'}',
    );
    notifyListeners();
    return null;
  }

  /// Record a Material Receipt Note (MRN) for Bulk Stock.
  String? recordBulkMrn({
    required BulkItem item,
    required double quantity,
    required String mrnNo,
    required String supplierName,
    required String invoiceNo,
    required String vehicleNo,
    required String batchNo,
    required MrnQcStatus qcStatus,
    required String notes,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canRecordMovement) {
      return 'Your role cannot record bulk MRNs.';
    }
    if (quantity <= 0) return 'Received quantity must be greater than zero.';

    final idx = _bulkItems.indexWhere((e) => e.id == item.id);
    if (idx == -1) return 'Bulk item not found.';

    final before = _bulkItems[idx].systemStock;
    final after = qcStatus == MrnQcStatus.accepted ? before + quantity : before;

    if (qcStatus == MrnQcStatus.accepted) {
      _bulkItems[idx] = _bulkItems[idx].copyWith(
        systemStock: after,
        batchNo: batchNo.trim().isEmpty ? item.batchNo : batchNo.trim(),
      );
    }

    final ref = mrnNo.trim().isEmpty ? nextMrnNumber() : mrnNo.trim();
    _movements.insert(
      0,
      StockMovement(
        id: _nextId('mv'),
        module: StockModule.bulk,
        type: MovementType.mrn,
        locationId: item.locationId,
        itemId: item.id,
        itemName: item.name,
        quantity: quantity,
        unit: item.unit,
        partyOrTarget: supplierName.trim().isEmpty ? '-' : supplierName.trim(),
        referenceNo: ref,
        invoiceNo: invoiceNo.trim().isEmpty ? null : invoiceNo.trim(),
        vehicleNo: vehicleNo.trim().isEmpty ? null : vehicleNo.trim(),
        qcStatus: qcStatus,
        batchNo: batchNo.trim().isEmpty ? item.batchNo : batchNo.trim(),
        notes: notes.trim(),
        createdByName: user.name,
        createdByRole: user.role.label,
        createdAt: DateTime.now(),
      ),
    );

    _appendAudit(
      module: StockModule.bulk,
      locationId: item.locationId,
      action: qcStatus == MrnQcStatus.accepted
          ? 'BULK_MRN_ACCEPTED'
          : 'BULK_MRN_HOLD',
      targetName: item.name,
      beforeValue: SahibFormat.qty(before, unit: item.unit),
      afterValue: qcStatus == MrnQcStatus.accepted
          ? SahibFormat.qty(after, unit: item.unit)
          : '${SahibFormat.qty(before, unit: item.unit)} (QC Hold: +${SahibFormat.qty(quantity, unit: item.unit)})',
      reason:
          '$ref · $supplierName${invoiceNo.trim().isEmpty ? '' : ' · Inv ${invoiceNo.trim()}'}${notes.trim().isEmpty ? '' : ' (${notes.trim()})'}',
    );
    notifyListeners();
    return null;
  }

  /// Record Issue / Outward consumption for Raw Material.
  String? recordRawMaterialOutward({
    required RawMaterialItem item,
    required double quantity,
    required String partyOrTarget,
    required String referenceNo,
    required String batchNo,
    required String notes,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canRecordMovement) {
      return 'Your role cannot issue stock.';
    }
    if (quantity <= 0) return 'Quantity must be greater than zero.';

    final idx = _rawMaterials.indexWhere((e) => e.id == item.id);
    if (idx == -1) return 'Raw material item not found.';

    final before = _rawMaterials[idx].systemStock;
    final after = before - quantity;
    if (after < 0) {
      return 'Insufficient stock. Available: ${SahibFormat.qty(before, unit: item.unit)}.';
    }

    _rawMaterials[idx] = _rawMaterials[idx].copyWith(
      systemStock: after,
      batchNo: batchNo.trim().isEmpty ? item.batchNo : batchNo.trim(),
    );

    final ref = referenceNo.trim().isEmpty ? nextIssueNumber() : referenceNo.trim();
    _movements.insert(
      0,
      StockMovement(
        id: _nextId('mv'),
        module: StockModule.rawMaterial,
        type: MovementType.outward,
        locationId: item.locationId,
        itemId: item.id,
        itemName: item.name,
        quantity: quantity,
        unit: item.unit,
        partyOrTarget: partyOrTarget.trim().isEmpty ? '-' : partyOrTarget.trim(),
        referenceNo: ref,
        batchNo: batchNo.trim().isEmpty ? item.batchNo : batchNo.trim(),
        notes: notes.trim(),
        createdByName: user.name,
        createdByRole: user.role.label,
        createdAt: DateTime.now(),
      ),
    );

    _appendAudit(
      module: StockModule.rawMaterial,
      locationId: item.locationId,
      action: 'RM_ISSUED_OUT',
      targetName: item.name,
      beforeValue: SahibFormat.qty(before, unit: item.unit),
      afterValue: SahibFormat.qty(after, unit: item.unit),
      reason: '$ref · $partyOrTarget${notes.isEmpty ? '' : ' ($notes)'}',
    );
    notifyListeners();
    return null;
  }

  /// Record Issue / Outward consumption for Bulk Stock.
  String? recordBulkOutward({
    required BulkItem item,
    required double quantity,
    required String partyOrTarget,
    required String referenceNo,
    required String batchNo,
    required String notes,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canRecordMovement) {
      return 'Your role cannot issue bulk stock.';
    }
    if (quantity <= 0) return 'Quantity must be greater than zero.';

    final idx = _bulkItems.indexWhere((e) => e.id == item.id);
    if (idx == -1) return 'Bulk item not found.';

    final before = _bulkItems[idx].systemStock;
    final after = before - quantity;
    if (after < 0) {
      return 'Insufficient bulk stock. Available: ${SahibFormat.qty(before, unit: item.unit)}.';
    }

    _bulkItems[idx] = _bulkItems[idx].copyWith(
      systemStock: after,
      batchNo: batchNo.trim().isEmpty ? item.batchNo : batchNo.trim(),
    );

    final ref = referenceNo.trim().isEmpty ? nextIssueNumber() : referenceNo.trim();
    _movements.insert(
      0,
      StockMovement(
        id: _nextId('mv'),
        module: StockModule.bulk,
        type: MovementType.outward,
        locationId: item.locationId,
        itemId: item.id,
        itemName: item.name,
        quantity: quantity,
        unit: item.unit,
        partyOrTarget: partyOrTarget.trim().isEmpty ? '-' : partyOrTarget.trim(),
        referenceNo: ref,
        batchNo: batchNo.trim().isEmpty ? item.batchNo : batchNo.trim(),
        notes: notes.trim(),
        createdByName: user.name,
        createdByRole: user.role.label,
        createdAt: DateTime.now(),
      ),
    );

    _appendAudit(
      module: StockModule.bulk,
      locationId: item.locationId,
      action: 'BULK_ISSUED_OUT',
      targetName: item.name,
      beforeValue: SahibFormat.qty(before, unit: item.unit),
      afterValue: SahibFormat.qty(after, unit: item.unit),
      reason: '$ref · $partyOrTarget${notes.isEmpty ? '' : ' ($notes)'}',
    );
    notifyListeners();
    return null;
  }

  /// Atomically transfers Raw Material stock from its current centre to [destinationLocationId].
  String? transferRawMaterial({
    required RawMaterialItem sourceItem,
    required String destinationLocationId,
    required double quantity,
    required String transferNo,
    required String vehicleNo,
    required String batchNo,
    required String notes,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canRecordMovement) {
      return 'Your role cannot transfer stock.';
    }
    if (destinationLocationId == sourceItem.locationId) {
      return 'Destination centre must be different from the source centre.';
    }
    if (quantity <= 0) return 'Transfer quantity must be greater than zero.';

    final srcIdx = _rawMaterials.indexWhere((e) => e.id == sourceItem.id);
    if (srcIdx == -1) return 'Source raw material not found.';

    final srcBefore = _rawMaterials[srcIdx].systemStock;
    if (quantity > srcBefore) {
      return 'Insufficient stock. Available: ${SahibFormat.qty(srcBefore, unit: sourceItem.unit)}.';
    }

    final srcAfter = srcBefore - quantity;
    final usedBatch =
        batchNo.trim().isEmpty ? sourceItem.batchNo : batchNo.trim();
    final ref =
        transferNo.trim().isEmpty ? nextTransferNumber() : transferNo.trim();
    final now = DateTime.now();

    _rawMaterials[srcIdx] = _rawMaterials[srcIdx].copyWith(systemStock: srcAfter);

    // Match existing item by code at destination, otherwise auto-create it.
    final dstIdx = _rawMaterials.indexWhere(
      (e) =>
          e.code.toUpperCase() == sourceItem.code.toUpperCase() &&
          e.locationId == destinationLocationId,
    );
    late final String dstItemId;
    late final double dstBefore;
    late final double dstAfter;
    if (dstIdx != -1) {
      dstBefore = _rawMaterials[dstIdx].systemStock;
      dstAfter = dstBefore + quantity;
      dstItemId = _rawMaterials[dstIdx].id;
      _rawMaterials[dstIdx] = _rawMaterials[dstIdx].copyWith(
        systemStock: dstAfter,
        batchNo: usedBatch,
      );
    } else {
      dstBefore = 0;
      dstAfter = quantity;
      dstItemId = _nextId('rm');
      _rawMaterials.insert(
        0,
        RawMaterialItem(
          id: dstItemId,
          code: sourceItem.code,
          name: sourceItem.name,
          category: sourceItem.category,
          locationId: destinationLocationId,
          unit: sourceItem.unit,
          defaultPackSize: sourceItem.defaultPackSize,
          defaultTareKg: sourceItem.defaultTareKg,
          minStock: sourceItem.minStock,
          systemStock: dstAfter,
          batchNo: usedBatch,
          supplier: sourceItem.supplier,
          expiryDate: sourceItem.expiryDate,
        ),
      );
    }

    final srcName = locationName(sourceItem.locationId);
    final dstName = locationName(destinationLocationId);

    _movements.insert(
      0,
      StockMovement(
        id: _nextId('mv'),
        module: StockModule.rawMaterial,
        type: MovementType.transferIn,
        locationId: destinationLocationId,
        counterpartLocationId: sourceItem.locationId,
        itemId: dstItemId,
        itemName: sourceItem.name,
        quantity: quantity,
        unit: sourceItem.unit,
        partyOrTarget: 'From $srcName',
        referenceNo: ref,
        vehicleNo: vehicleNo.trim().isEmpty ? null : vehicleNo.trim(),
        batchNo: usedBatch,
        notes: notes.trim(),
        createdByName: user.name,
        createdByRole: user.role.label,
        createdAt: now,
      ),
    );
    _movements.insert(
      0,
      StockMovement(
        id: _nextId('mv'),
        module: StockModule.rawMaterial,
        type: MovementType.transferOut,
        locationId: sourceItem.locationId,
        counterpartLocationId: destinationLocationId,
        itemId: sourceItem.id,
        itemName: sourceItem.name,
        quantity: quantity,
        unit: sourceItem.unit,
        partyOrTarget: 'To $dstName',
        referenceNo: ref,
        vehicleNo: vehicleNo.trim().isEmpty ? null : vehicleNo.trim(),
        batchNo: usedBatch,
        notes: notes.trim(),
        createdByName: user.name,
        createdByRole: user.role.label,
        createdAt: now,
      ),
    );

    _appendAudit(
      module: StockModule.rawMaterial,
      locationId: sourceItem.locationId,
      action: 'RM_TRANSFER_OUT',
      targetName: sourceItem.name,
      beforeValue: SahibFormat.qty(srcBefore, unit: sourceItem.unit),
      afterValue: SahibFormat.qty(srcAfter, unit: sourceItem.unit),
      reason: '$ref · To $dstName${notes.trim().isEmpty ? '' : ' (${notes.trim()})'}',
    );
    _appendAudit(
      module: StockModule.rawMaterial,
      locationId: destinationLocationId,
      action: 'RM_TRANSFER_IN',
      targetName: sourceItem.name,
      beforeValue: SahibFormat.qty(dstBefore, unit: sourceItem.unit),
      afterValue: SahibFormat.qty(dstAfter, unit: sourceItem.unit),
      reason: '$ref · From $srcName${notes.trim().isEmpty ? '' : ' (${notes.trim()})'}',
    );
    notifyListeners();
    return null;
  }

  /// Atomically transfers Bulk stock from its current centre to [destinationLocationId].
  String? transferBulkItem({
    required BulkItem sourceItem,
    required String destinationLocationId,
    required double quantity,
    required String transferNo,
    required String vehicleNo,
    required String batchNo,
    required String notes,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canRecordMovement) {
      return 'Your role cannot transfer bulk stock.';
    }
    if (destinationLocationId == sourceItem.locationId) {
      return 'Destination centre must be different from the source centre.';
    }
    if (quantity <= 0) return 'Transfer quantity must be greater than zero.';

    final srcIdx = _bulkItems.indexWhere((e) => e.id == sourceItem.id);
    if (srcIdx == -1) return 'Source bulk item not found.';

    final srcBefore = _bulkItems[srcIdx].systemStock;
    if (quantity > srcBefore) {
      return 'Insufficient bulk stock. Available: ${SahibFormat.qty(srcBefore, unit: sourceItem.unit)}.';
    }

    final srcAfter = srcBefore - quantity;
    final usedBatch =
        batchNo.trim().isEmpty ? sourceItem.batchNo : batchNo.trim();
    final ref =
        transferNo.trim().isEmpty ? nextTransferNumber() : transferNo.trim();
    final now = DateTime.now();

    _bulkItems[srcIdx] = _bulkItems[srcIdx].copyWith(systemStock: srcAfter);

    final dstIdx = _bulkItems.indexWhere(
      (e) =>
          e.code.toUpperCase() == sourceItem.code.toUpperCase() &&
          e.locationId == destinationLocationId,
    );
    late final String dstItemId;
    late final double dstBefore;
    late final double dstAfter;
    if (dstIdx != -1) {
      dstBefore = _bulkItems[dstIdx].systemStock;
      dstAfter = dstBefore + quantity;
      dstItemId = _bulkItems[dstIdx].id;
      _bulkItems[dstIdx] = _bulkItems[dstIdx].copyWith(
        systemStock: dstAfter,
        batchNo: usedBatch,
      );
    } else {
      dstBefore = 0;
      dstAfter = quantity;
      dstItemId = _nextId('bk');
      _bulkItems.insert(
        0,
        BulkItem(
          id: dstItemId,
          code: sourceItem.code,
          name: sourceItem.name,
          tankOrBayCode: '${sourceItem.tankOrBayCode}-T',
          containerType: sourceItem.containerType,
          locationId: destinationLocationId,
          unit: sourceItem.unit,
          capacity: sourceItem.capacity,
          densityKgPerL: sourceItem.densityKgPerL,
          litersPerCm: sourceItem.litersPerCm,
          dipChart: sourceItem.dipChart,
          defaultContainerSize: sourceItem.defaultContainerSize,
          minStock: sourceItem.minStock,
          systemStock: dstAfter,
          batchNo: usedBatch,
          expiryDate: sourceItem.expiryDate,
        ),
      );
    }

    final srcName = locationName(sourceItem.locationId);
    final dstName = locationName(destinationLocationId);

    _movements.insert(
      0,
      StockMovement(
        id: _nextId('mv'),
        module: StockModule.bulk,
        type: MovementType.transferIn,
        locationId: destinationLocationId,
        counterpartLocationId: sourceItem.locationId,
        itemId: dstItemId,
        itemName: sourceItem.name,
        quantity: quantity,
        unit: sourceItem.unit,
        partyOrTarget: 'From $srcName',
        referenceNo: ref,
        vehicleNo: vehicleNo.trim().isEmpty ? null : vehicleNo.trim(),
        batchNo: usedBatch,
        notes: notes.trim(),
        createdByName: user.name,
        createdByRole: user.role.label,
        createdAt: now,
      ),
    );
    _movements.insert(
      0,
      StockMovement(
        id: _nextId('mv'),
        module: StockModule.bulk,
        type: MovementType.transferOut,
        locationId: sourceItem.locationId,
        counterpartLocationId: destinationLocationId,
        itemId: sourceItem.id,
        itemName: sourceItem.name,
        quantity: quantity,
        unit: sourceItem.unit,
        partyOrTarget: 'To $dstName',
        referenceNo: ref,
        vehicleNo: vehicleNo.trim().isEmpty ? null : vehicleNo.trim(),
        batchNo: usedBatch,
        notes: notes.trim(),
        createdByName: user.name,
        createdByRole: user.role.label,
        createdAt: now,
      ),
    );

    _appendAudit(
      module: StockModule.bulk,
      locationId: sourceItem.locationId,
      action: 'BULK_TRANSFER_OUT',
      targetName: sourceItem.name,
      beforeValue: SahibFormat.qty(srcBefore, unit: sourceItem.unit),
      afterValue: SahibFormat.qty(srcAfter, unit: sourceItem.unit),
      reason: '$ref · To $dstName${notes.trim().isEmpty ? '' : ' (${notes.trim()})'}',
    );
    _appendAudit(
      module: StockModule.bulk,
      locationId: destinationLocationId,
      action: 'BULK_TRANSFER_IN',
      targetName: sourceItem.name,
      beforeValue: SahibFormat.qty(dstBefore, unit: sourceItem.unit),
      afterValue: SahibFormat.qty(dstAfter, unit: sourceItem.unit),
      reason: '$ref · From $srcName${notes.trim().isEmpty ? '' : ' (${notes.trim()})'}',
    );
    notifyListeners();
    return null;
  }

  String? submitPhysicalCount({
    required StockModule module,
    required String locationId,
    required String itemId,
    required String itemName,
    required String unit,
    required double systemQty,
    required double physicalQty,
    required List<String> calcBreakdown,
    required String reason,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canCountStock) {
      return 'Your role cannot submit physical stock counts.';
    }

    final variance = physicalQty - systemQty;
    final hasVariance = variance.abs() >= 0.01;

    if (!hasVariance) {
      if (module == StockModule.rawMaterial) {
        final idx = _rawMaterials.indexWhere((e) => e.id == itemId);
        if (idx != -1) {
          _rawMaterials[idx] =
              _rawMaterials[idx].copyWith(lastCountedAt: DateTime.now());
        }
      } else {
        final idx = _bulkItems.indexWhere((e) => e.id == itemId);
        if (idx != -1) {
          _bulkItems[idx] =
              _bulkItems[idx].copyWith(lastCountedAt: DateTime.now());
        }
      }
      _appendAudit(
        module: module,
        locationId: locationId,
        action: module == StockModule.rawMaterial
            ? 'RM_COUNT_VERIFIED'
            : 'BULK_COUNT_VERIFIED',
        targetName: itemName,
        beforeValue: SahibFormat.qty(systemQty, unit: unit),
        afterValue: '${SahibFormat.qty(physicalQty, unit: unit)} (Matched)',
        reason: reason.isEmpty ? 'Physical count matched book stock' : reason,
      );
      notifyListeners();
      return null;
    }

    _approvals.insert(
      0,
      ApprovalRequest(
        id: _nextId('ap'),
        module: module,
        locationId: locationId,
        itemId: itemId,
        itemName: itemName,
        unit: unit,
        systemQty: systemQty,
        physicalQty: physicalQty,
        calcBreakdown: calcBreakdown,
        reason: reason.trim().isEmpty
            ? 'Variance detected during physical count'
            : reason.trim(),
        requestedByName: user.name,
        requestedByRole: user.role.label,
        requestedAt: DateTime.now(),
        status: ApprovalStatus.pending,
      ),
    );

    _appendAudit(
      module: module,
      locationId: locationId,
      action: module == StockModule.rawMaterial
          ? 'RM_COUNT_SUBMITTED'
          : 'BULK_COUNT_SUBMITTED',
      targetName: itemName,
      beforeValue: SahibFormat.qty(systemQty, unit: unit),
      afterValue:
          '${SahibFormat.qty(physicalQty, unit: unit)} (Pending Approval)',
      reason: reason.trim().isEmpty
          ? 'Variance awaiting manager/admin approval'
          : reason.trim(),
    );
    notifyListeners();
    return null;
  }

  String? reviewApproval({
    required ApprovalRequest request,
    required bool approve,
    required String reviewNote,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canApprove) {
      return 'Only Admin or Manager can approve or reject adjustments.';
    }

    final idx = _approvals.indexWhere((a) => a.id == request.id);
    if (idx == -1) return 'Approval request not found.';

    final now = DateTime.now();
    _approvals[idx] = request.copyWith(
      status: approve ? ApprovalStatus.approved : ApprovalStatus.rejected,
      reviewedByName: user.name,
      reviewedAt: now,
      reviewNote: reviewNote.trim().isEmpty ? '-' : reviewNote.trim(),
    );

    if (approve) {
      if (request.module == StockModule.rawMaterial) {
        final rmIdx = _rawMaterials.indexWhere((e) => e.id == request.itemId);
        if (rmIdx != -1) {
          _rawMaterials[rmIdx] = _rawMaterials[rmIdx].copyWith(
            systemStock: request.physicalQty,
            lastCountedAt: now,
          );
        }
      } else {
        final bkIdx = _bulkItems.indexWhere((e) => e.id == request.itemId);
        if (bkIdx != -1) {
          _bulkItems[bkIdx] = _bulkItems[bkIdx].copyWith(
            systemStock: request.physicalQty,
            lastCountedAt: now,
          );
        }
      }
    }

    _appendAudit(
      module: request.module,
      locationId: request.locationId,
      action: approve ? 'ADJUSTMENT_APPROVED' : 'ADJUSTMENT_REJECTED',
      targetName: request.itemName,
      beforeValue: SahibFormat.qty(request.systemQty, unit: request.unit),
      afterValue: approve
          ? SahibFormat.qty(request.physicalQty, unit: request.unit)
          : 'Unchanged (${SahibFormat.qty(request.systemQty, unit: request.unit)})',
      reason: reviewNote.trim().isEmpty
          ? (approve
              ? 'Approved variance adjustment'
              : 'Rejected variance request')
          : reviewNote.trim(),
    );
    notifyListeners();
    return null;
  }

  String? addRawMaterial({
    required String code,
    required String name,
    required RawMaterialCategory category,
    required String locationId,
    required String unit,
    required double defaultPackSize,
    required double defaultTareKg,
    required double minStock,
    required double openingStock,
    required String supplier,
    required String batchNo,
    DateTime? expiryDate,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canManageMasterData) {
      return 'Only Admin or Manager can add raw materials.';
    }
    final item = RawMaterialItem(
      id: _nextId('rm'),
      code: code.trim().toUpperCase(),
      name: name.trim(),
      category: category,
      locationId: locationId,
      unit: unit.trim(),
      defaultPackSize: defaultPackSize,
      defaultTareKg: defaultTareKg,
      minStock: minStock,
      systemStock: openingStock,
      batchNo: batchNo.trim().isEmpty ? 'OPENING' : batchNo.trim(),
      supplier: supplier.trim().isEmpty ? '-' : supplier.trim(),
      expiryDate: expiryDate,
    );
    _rawMaterials.insert(0, item);
    _appendAudit(
      module: StockModule.rawMaterial,
      locationId: locationId,
      action: 'RM_ITEM_CREATED',
      targetName: item.name,
      beforeValue: '-',
      afterValue:
          '${SahibFormat.qty(openingStock, unit: unit)} (${category.label})',
      reason: 'Added new raw material master item',
    );
    notifyListeners();
    return null;
  }

  String? addBulkItem({
    required String code,
    required String name,
    required String tankOrBayCode,
    required BulkContainerType containerType,
    required String locationId,
    required String unit,
    required double capacity,
    required double densityKgPerL,
    required double litersPerCm,
    required double defaultContainerSize,
    required double minStock,
    required double openingStock,
    required String batchNo,
    DateTime? expiryDate,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canManageMasterData) {
      return 'Only Admin or Manager can add bulk items.';
    }
    final item = BulkItem(
      id: _nextId('bk'),
      code: code.trim().toUpperCase(),
      name: name.trim(),
      tankOrBayCode: tankOrBayCode.trim().toUpperCase(),
      containerType: containerType,
      locationId: locationId,
      unit: unit.trim(),
      capacity: capacity,
      densityKgPerL: densityKgPerL,
      litersPerCm: litersPerCm,
      dipChart: const [],
      defaultContainerSize: defaultContainerSize,
      minStock: minStock,
      systemStock: openingStock,
      batchNo: batchNo.trim().isEmpty ? 'OPENING' : batchNo.trim(),
      expiryDate: expiryDate,
    );
    _bulkItems.insert(0, item);
    _appendAudit(
      module: StockModule.bulk,
      locationId: locationId,
      action: 'BULK_ITEM_CREATED',
      targetName: item.name,
      beforeValue: '-',
      afterValue:
          '${SahibFormat.qty(openingStock, unit: unit)} in ${item.tankOrBayCode}',
      reason: 'Added new bulk storage item',
    );
    notifyListeners();
    return null;
  }

  String? updateRawMaterial({
    required String id,
    required String code,
    required String name,
    required RawMaterialCategory category,
    required String locationId,
    required String unit,
    required double defaultPackSize,
    required double defaultTareKg,
    required double minStock,
    required double systemStock,
    required String supplier,
    required String batchNo,
    DateTime? expiryDate,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canManageMasterData) {
      return 'Only Admin or Manager can edit raw materials.';
    }
    final idx = _rawMaterials.indexWhere((e) => e.id == id);
    if (idx == -1) return 'Raw material not found.';

    final old = _rawMaterials[idx];
    final updated = RawMaterialItem(
      id: old.id,
      code: code.trim().toUpperCase(),
      name: name.trim(),
      category: category,
      locationId: locationId,
      unit: unit.trim(),
      defaultPackSize: defaultPackSize,
      defaultTareKg: defaultTareKg,
      minStock: minStock,
      systemStock: systemStock,
      batchNo: batchNo.trim().isEmpty ? old.batchNo : batchNo.trim(),
      supplier: supplier.trim().isEmpty ? '-' : supplier.trim(),
      expiryDate: expiryDate,
      lastCountedAt: old.lastCountedAt,
    );
    _rawMaterials[idx] = updated;
    _appendAudit(
      module: StockModule.rawMaterial,
      locationId: locationId,
      action: 'RM_ITEM_UPDATED',
      targetName: updated.name,
      beforeValue:
          '${old.name} (${SahibFormat.qty(old.systemStock, unit: old.unit)})',
      afterValue:
          '${updated.name} (${SahibFormat.qty(updated.systemStock, unit: updated.unit)})',
      reason: 'Updated raw material details',
    );
    notifyListeners();
    return null;
  }

  String? deleteRawMaterial(RawMaterialItem item) {
    final user = _currentUser;
    if (user == null || !user.role.canManageMasterData) {
      return 'Only Admin or Manager can delete raw materials.';
    }
    final idx = _rawMaterials.indexWhere((e) => e.id == item.id);
    if (idx == -1) return 'Raw material not found.';

    _rawMaterials.removeAt(idx);
    _appendAudit(
      module: StockModule.rawMaterial,
      locationId: item.locationId,
      action: 'RM_ITEM_DELETED',
      targetName: item.name,
      beforeValue:
          '${item.code} · ${SahibFormat.qty(item.systemStock, unit: item.unit)}',
      afterValue: 'Deleted',
      reason: 'Removed raw material from catalog',
    );
    notifyListeners();
    return null;
  }

  String? updateBulkItem({
    required String id,
    required String code,
    required String name,
    required String tankOrBayCode,
    required BulkContainerType containerType,
    required String locationId,
    required String unit,
    required double capacity,
    required double densityKgPerL,
    required double litersPerCm,
    required double defaultContainerSize,
    required double minStock,
    required double systemStock,
    required String batchNo,
    DateTime? expiryDate,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canManageMasterData) {
      return 'Only Admin or Manager can edit bulk items.';
    }
    final idx = _bulkItems.indexWhere((e) => e.id == id);
    if (idx == -1) return 'Bulk item not found.';

    final old = _bulkItems[idx];
    final updated = BulkItem(
      id: old.id,
      code: code.trim().toUpperCase(),
      name: name.trim(),
      tankOrBayCode: tankOrBayCode.trim().toUpperCase(),
      containerType: containerType,
      locationId: locationId,
      unit: unit.trim(),
      capacity: capacity,
      densityKgPerL: densityKgPerL,
      litersPerCm: litersPerCm,
      dipChart: old.dipChart,
      defaultContainerSize: defaultContainerSize,
      minStock: minStock,
      systemStock: systemStock,
      batchNo: batchNo.trim().isEmpty ? old.batchNo : batchNo.trim(),
      expiryDate: expiryDate,
      lastCountedAt: old.lastCountedAt,
    );
    _bulkItems[idx] = updated;
    _appendAudit(
      module: StockModule.bulk,
      locationId: locationId,
      action: 'BULK_ITEM_UPDATED',
      targetName: updated.name,
      beforeValue:
          '${old.tankOrBayCode} (${SahibFormat.qty(old.systemStock, unit: old.unit)})',
      afterValue:
          '${updated.tankOrBayCode} (${SahibFormat.qty(updated.systemStock, unit: updated.unit)})',
      reason: 'Updated bulk product details',
    );
    notifyListeners();
    return null;
  }

  String? deleteBulkItem(BulkItem item) {
    final user = _currentUser;
    if (user == null || !user.role.canManageMasterData) {
      return 'Only Admin or Manager can delete bulk items.';
    }
    final idx = _bulkItems.indexWhere((e) => e.id == item.id);
    if (idx == -1) return 'Bulk item not found.';

    _bulkItems.removeAt(idx);
    _appendAudit(
      module: StockModule.bulk,
      locationId: item.locationId,
      action: 'BULK_ITEM_DELETED',
      targetName: item.name,
      beforeValue:
          '${item.tankOrBayCode} · ${SahibFormat.qty(item.systemStock, unit: item.unit)}',
      afterValue: 'Deleted',
      reason: 'Removed bulk item from catalog',
    );
    notifyListeners();
    return null;
  }

  // ---- Material Centres / Locations CRUD ----

  List<StockLocation> get allLocations => List.unmodifiable(_locations);

  int rawMaterialCountInLocation(String locationId) =>
      _rawMaterials.where((e) => e.locationId == locationId).length;

  int bulkCountInLocation(String locationId) =>
      _bulkItems.where((e) => e.locationId == locationId).length;

  String? addLocation({
    required String name,
    required String code,
    required String type,
    required String city,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canManageMasterData) {
      return 'Only Admin or Manager can add material centres.';
    }
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return 'Centre name is required.';

    final loc = StockLocation(
      id: _nextId('loc'),
      name: trimmedName,
      code: code.trim().toUpperCase().isEmpty
          ? 'CTR-$_idCounter'
          : code.trim().toUpperCase(),
      type: type.trim().isEmpty ? 'Warehouse / Godown' : type.trim(),
      city: city.trim().isEmpty ? '-' : city.trim(),
    );
    _locations.add(loc);
    _appendAudit(
      module: StockModule.system,
      locationId: loc.id,
      action: 'CENTRE_CREATED',
      targetName: loc.name,
      beforeValue: '-',
      afterValue: '${loc.code} · ${loc.city}',
      reason: 'Added new material centre',
    );
    notifyListeners();
    return null;
  }

  String? updateLocation({
    required String id,
    required String name,
    required String code,
    required String type,
    required String city,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canManageMasterData) {
      return 'Only Admin or Manager can edit material centres.';
    }
    final idx = _locations.indexWhere((l) => l.id == id);
    if (idx == -1) return 'Material centre not found.';

    final old = _locations[idx];
    final updated = old.copyWith(
      name: name.trim(),
      code: code.trim().toUpperCase(),
      type: type.trim().isEmpty ? old.type : type.trim(),
      city: city.trim().isEmpty ? '-' : city.trim(),
    );
    _locations[idx] = updated;
    _appendAudit(
      module: StockModule.system,
      locationId: updated.id,
      action: 'CENTRE_UPDATED',
      targetName: updated.name,
      beforeValue: '${old.name} (${old.code})',
      afterValue: '${updated.name} (${updated.code})',
      reason: 'Updated material centre details',
    );
    notifyListeners();
    return null;
  }

  String? deleteLocation(StockLocation loc) {
    final user = _currentUser;
    if (user == null || !user.role.canManageMasterData) {
      return 'Only Admin or Manager can delete material centres.';
    }
    final rmCount = rawMaterialCountInLocation(loc.id);
    final bkCount = bulkCountInLocation(loc.id);
    if (rmCount > 0 || bkCount > 0) {
      return 'Cannot delete "${loc.name}" while it has $rmCount raw material and $bkCount bulk items. Move or delete them first.';
    }
    if (_locations.length <= 1) {
      return 'At least one material centre is required.';
    }
    _locations.removeWhere((l) => l.id == loc.id);
    if (_selectedLocationId == loc.id) {
      _selectedLocationId = null;
    }
    // Remove deleted centre from user assignments
    _users = _users
        .map(
          (u) => u.copyWith(
            assignedLocationIds:
                u.assignedLocationIds.where((id) => id != loc.id).toList(),
          ),
        )
        .toList();
    _appendAudit(
      module: StockModule.system,
      locationId: 'all',
      action: 'CENTRE_DELETED',
      targetName: loc.name,
      beforeValue: '${loc.code} · ${loc.city}',
      afterValue: 'Deleted',
      reason: 'Removed material centre',
    );
    notifyListeners();
    return null;
  }

  // ---- Admin User Management & Roles CRUD ----

  List<AppUser> get allUsers => List.unmodifiable(_users);

  String? addUser({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    required List<String> assignedLocationIds,
  }) {
    final current = _currentUser;
    if (current == null || current.role != UserRole.admin) {
      return 'Only Admin can add users.';
    }
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || !normalizedEmail.contains('@')) {
      return 'Enter a valid email address.';
    }
    if (_users.any((u) => u.email.toLowerCase() == normalizedEmail)) {
      return 'A user with this email already exists.';
    }
    if (password.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    final locations = assignedLocationIds.isEmpty
        ? _locations.map((l) => l.id).toList()
        : List<String>.from(assignedLocationIds);

    final newUser = AppUser(
      id: _nextId('u'),
      name: name.trim(),
      email: normalizedEmail,
      password: password,
      role: role,
      assignedLocationIds: locations,
    );
    _users.add(newUser);
    _appendAudit(
      module: StockModule.system,
      locationId: 'all',
      action: 'USER_CREATED',
      targetName: '${newUser.name} (${newUser.email})',
      beforeValue: '-',
      afterValue: role.label,
      reason: 'Admin created new user account',
    );
    notifyListeners();
    return null;
  }

  String? updateUser({
    required String id,
    required String name,
    required String email,
    String? newPassword,
    required UserRole role,
    required List<String> assignedLocationIds,
  }) {
    final current = _currentUser;
    if (current == null || current.role != UserRole.admin) {
      return 'Only Admin can update users.';
    }
    final idx = _users.indexWhere((u) => u.id == id);
    if (idx == -1) return 'User not found.';

    final old = _users[idx];
    final normalizedEmail = email.trim().toLowerCase();
    if (_users.any(
      (u) => u.id != id && u.email.toLowerCase() == normalizedEmail,
    )) {
      return 'Another user already uses that email.';
    }
    if (old.role == UserRole.admin && role != UserRole.admin) {
      final adminCount = _users.where((u) => u.role == UserRole.admin).length;
      if (adminCount <= 1) {
        return 'Cannot demote the last Admin account.';
      }
    }
    final locations = assignedLocationIds.isEmpty
        ? _locations.map((l) => l.id).toList()
        : List<String>.from(assignedLocationIds);

    final updated = old.copyWith(
      name: name.trim(),
      email: normalizedEmail,
      password: (newPassword != null && newPassword.trim().length >= 6)
          ? newPassword.trim()
          : old.password,
      role: role,
      assignedLocationIds: locations,
    );
    _users[idx] = updated;
    if (_currentUser?.id == id) {
      _currentUser = updated;
    }
    _appendAudit(
      module: StockModule.system,
      locationId: 'all',
      action: 'USER_UPDATED',
      targetName: '${updated.name} (${updated.email})',
      beforeValue: '${old.name} · ${old.role.label}',
      afterValue: '${updated.name} · ${updated.role.label}',
      reason: 'Admin updated user account & role',
    );
    notifyListeners();
    return null;
  }

  String? deleteUser(AppUser target) {
    final current = _currentUser;
    if (current == null || current.role != UserRole.admin) {
      return 'Only Admin can remove users.';
    }
    if (target.id == current.id) {
      return 'You cannot remove the currently signed-in account.';
    }
    if (target.role == UserRole.admin) {
      final adminCount = _users.where((u) => u.role == UserRole.admin).length;
      if (adminCount <= 1) {
        return 'Cannot remove the last Admin account.';
      }
    }
    _users.removeWhere((u) => u.id == target.id);
    _appendAudit(
      module: StockModule.system,
      locationId: 'all',
      action: 'USER_REMOVED',
      targetName: '${target.name} (${target.email})',
      beforeValue: target.role.label,
      afterValue: 'Removed',
      reason: 'Admin removed user account',
    );
    notifyListeners();
    return null;
  }
}

class SahibScope extends InheritedNotifier<SahibController> {
  const SahibScope({
    super.key,
    required SahibController controller,
    required super.child,
  }) : super(notifier: controller);

  static SahibController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SahibScope>();
    assert(scope != null, 'No SahibScope found in widget tree');
    return scope!.notifier!;
  }
}
