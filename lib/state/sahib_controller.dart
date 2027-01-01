import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/services/firebase_sync_service.dart';
import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import 'seed_data.dart';

class SahibController extends ChangeNotifier {
  SahibController({this.useDemoData = false}) {
    if (useDemoData) {
      _locations = List.of(SeedData.locations);
      _suppliers = List.of(SeedData.suppliers);
      _numberSeries = Map.of(SeedData.defaultNumberSeries);
      _users = List.of(SeedData.users);
      _rawMaterials = List.of(SeedData.rawMaterials);
      _bulkItems = List.of(SeedData.bulkItems);
      _movements = List.of(SeedData.movements);
      _documents = List.of(SeedData.documents);
      _approvals = List.of(SeedData.approvals);
      _auditLogs = List.of(SeedData.auditLogs);
    } else {
      _locations = [];
      _suppliers = [];
      _numberSeries = Map.of(SeedData.defaultNumberSeries);
      _users = [];
      _rawMaterials = [];
      _bulkItems = [];
      _movements = [];
      _documents = [];
      _approvals = [];
      _auditLogs = [];
    }
  }

  /// Enabled only in automated unit/widget tests. Production builds always use `false`.
  final bool useDemoData;

  late List<StockLocation> _locations;
  late List<Supplier> _suppliers;
  late Map<SeriesType, NumberSeriesConfig> _numberSeries;
  late List<AppUser> _users;
  late List<RawMaterialItem> _rawMaterials;
  late List<BulkItem> _bulkItems;
  late List<StockMovement> _movements;
  late List<StockDocument> _documents;
  late List<ApprovalRequest> _approvals;
  late List<AuditLogEntry> _auditLogs;

  AppUser? _currentUser;
  String? _selectedLocationId; // null means 'All accessible locations'
  int _idCounter = 200;
  bool _cloudSignedIn = false;
  bool _isRestoringSession = false;
  String? _authNotice;
  DateTime? _lastSyncedAt;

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
  bool get isRestoringSession => _isRestoringSession;
  String? get authNotice => _authNotice;
  String? get selectedLocationId => _selectedLocationId;
  bool get isFirebaseReady => FirebaseSyncService.instance.isReady;
  bool get isCloudSignedIn => _cloudSignedIn;
  bool get isRealtimeActive => FirebaseSyncService.instance.isListening;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get cloudLastError => FirebaseSyncService.instance.lastError;
  String get cloudProjectId => FirebaseSyncService.instance.projectId;
  String get cloudDatabaseId => FirebaseSyncService.instance.databaseId;
  String get cloudRegion => FirebaseSyncService.instance.region;

  void clearAuthNotice() {
    if (_authNotice == null) return;
    _authNotice = null;
    notifyListeners();
  }

  ThemeMode get themeMode => _themeMode;
  AccentPreset get accentPreset => _accentPreset;
  AppTextScale get textScale => _textScale;
  int get defaultTabIndex => _defaultTabIndex;
  String get defaultRawUnit => _defaultRawUnit;
  bool get showLowStockBadges => _showLowStockBadges;
  bool get autoCheckUpdates => _autoCheckUpdates;

  List<Supplier> get allSuppliers {
    final list = List.of(_suppliers);
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  NumberSeriesConfig seriesConfig(SeriesType type) =>
      _numberSeries[type] ?? SeedData.defaultNumberSeries[type]!;

  List<NumberSeriesConfig> get allNumberSeries =>
      SeriesType.values.map(seriesConfig).toList();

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
      final seriesRaw = prefs.getString('numberSeriesJson');
      if (seriesRaw != null && seriesRaw.isNotEmpty) {
        final decoded = jsonDecode(seriesRaw);
        if (decoded is Map<String, dynamic>) {
          for (final entry in decoded.entries) {
            if (entry.value is Map<String, dynamic>) {
              final cfg =
                  NumberSeriesConfig.fromJson(entry.value as Map<String, dynamic>);
              _numberSeries[cfg.type] = cfg;
            }
          }
        }
      }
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
    if (_cloudSignedIn) {
      FirebaseSyncService.instance.updateMyDisplayName(trimmed);
    }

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

  List<StockDocument> get documents => _documents.where((doc) {
        final user = _currentUser;
        if (user == null) return false;
        final canSeeSrc = user.canAccessLocation(doc.locationId);
        final canSeeDst = doc.destinationLocationId != null &&
            user.canAccessLocation(doc.destinationLocationId!);
        if (!canSeeSrc && !canSeeDst) return false;
        if (_selectedLocationId != null &&
            doc.locationId != _selectedLocationId &&
            doc.destinationLocationId != _selectedLocationId) {
          return false;
        }
        return true;
      }).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<RawMaterialItem> rawMaterialsAt(String locationId) =>
      _rawMaterials.where((e) => e.locationId == locationId).toList();

  List<BulkItem> bulkItemsAt(String locationId) =>
      _bulkItems.where((e) => e.locationId == locationId).toList();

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

  Future<void> restoreSession() async {
    if (!isFirebaseReady) return;
    if (FirebaseSyncService.instance.currentFirebaseUser == null) return;
    _isRestoringSession = true;
    notifyListeners();
    try {
      final result = await FirebaseSyncService.instance.restoreCurrentUser();
      if (result.user != null) {
        _authNotice = null;
        await _finishCloudSignIn(
          result.user!,
          reason: 'Session restored automatically',
          logSignIn: false,
        );
      } else if (result.error != null) {
        _authNotice = result.error;
      }
    } finally {
      _isRestoringSession = false;
      notifyListeners();
    }
  }

  Future<String?> signInWithFirebase({
    required String email,
    required String password,
  }) async {
    _authNotice = null;
    final result = await FirebaseSyncService.instance.signInWithEmail(
      email: email,
      password: password,
    );
    if (result.error != null || result.user == null) {
      return result.error ?? 'Sign-in failed.';
    }
    await _finishCloudSignIn(
      result.user!,
      reason: 'Firebase Email & password sign-in',
    );
    return null;
  }

  Future<String?> signInWithGoogle() async {
    _authNotice = null;
    final result = await FirebaseSyncService.instance.signInWithGoogle();
    if (result.error != null || result.user == null) {
      return result.error ?? 'Google sign-in failed.';
    }
    await _finishCloudSignIn(
      result.user!,
      reason: 'Firebase Google Sign-In',
    );
    return null;
  }

  Future<void> _finishCloudSignIn(
    AppUser user, {
    required String reason,
    bool logSignIn = true,
  }) async {
    _currentUser = user;
    _cloudSignedIn = true;
    _selectedLocationId =
        user.role.canViewAllLocations || user.assignedLocationIds.isEmpty
            ? null
            : user.assignedLocationIds.first;
    _locations = [];
    _suppliers = [];
    _rawMaterials = [];
    _bulkItems = [];
    _documents = [];
    _movements = [];
    _approvals = [];
    _auditLogs = [];
    _users = [user];
    _numberSeries = Map.of(SeedData.defaultNumberSeries);
    await syncFromCloud();
    await _startLiveListeners(user);
    if (logSignIn) {
      _appendAudit(
        module: StockModule.system,
        locationId: 'all',
        action: 'USER_SIGNED_IN',
        targetName: user.email,
        beforeValue: '-',
        afterValue: 'Active (${user.role.label})',
        reason: reason,
      );
    }
    notifyListeners();
  }

  Future<void> _startLiveListeners(AppUser user) async {
    await FirebaseSyncService.instance.startRealtimeListeners(
      user: user,
      onSelfUser: (updated) {
        if (!_cloudSignedIn) return;
        if (updated.role == UserRole.storekeeper &&
            updated.assignedLocationIds.isEmpty) {
          _authNotice =
              'Your access has been updated. Ask your Admin to assign your Material Centres.';
          signOut();
          return;
        }
        final prev = _currentUser;
        final prevLocs = (prev?.assignedLocationIds ?? const []).join(',');
        final nextLocs = updated.assignedLocationIds.join(',');
        final accessChanged = prev == null ||
            prev.role != updated.role ||
            prevLocs != nextLocs;
        _currentUser = updated;
        if (!updated.role.canViewAllLocations &&
            _selectedLocationId != null &&
            !updated.assignedLocationIds.contains(_selectedLocationId)) {
          _selectedLocationId = updated.assignedLocationIds.isEmpty
              ? null
              : updated.assignedLocationIds.first;
        }
        if (accessChanged) {
          syncFromCloud();
          _startLiveListeners(updated);
        }
        notifyListeners();
      },
      onSelfUserRemoved: () {
        if (!_cloudSignedIn) return;
        _authNotice = 'Your account was removed by an Admin.';
        signOut();
      },
      onLocations: (list) {
        _locations = list;
        _lastSyncedAt = DateTime.now();
        notifyListeners();
      },
      onSuppliers: (list) {
        _suppliers = list;
        _lastSyncedAt = DateTime.now();
        notifyListeners();
      },
      onRawMaterials: (list) {
        _rawMaterials = list;
        _lastSyncedAt = DateTime.now();
        notifyListeners();
      },
      onBulkItems: (list) {
        _bulkItems = list;
        _lastSyncedAt = DateTime.now();
        notifyListeners();
      },
      onDocuments: (list) {
        _documents = list;
        _lastSyncedAt = DateTime.now();
        notifyListeners();
      },
      onMovements: (list) {
        _movements = list;
        _lastSyncedAt = DateTime.now();
        notifyListeners();
      },
      onApprovals: (list) {
        _approvals = list;
        _lastSyncedAt = DateTime.now();
        notifyListeners();
      },
      onNumberSeries: (map) {
        _numberSeries = map.isNotEmpty
            ? Map.of(map)
            : Map.of(SeedData.defaultNumberSeries);
        _lastSyncedAt = DateTime.now();
        notifyListeners();
      },
      onAuditLogs: (list) {
        _auditLogs = list;
        _lastSyncedAt = DateTime.now();
        notifyListeners();
      },
      onUsers: (list) {
        _users = list.isNotEmpty ? list : [user];
        _lastSyncedAt = DateTime.now();
        notifyListeners();
      },
    );
  }

  Future<String?> registerWithFirebase({
    required String name,
    required String email,
    required String password,
  }) =>
      FirebaseSyncService.instance.registerWithEmail(
        name: name,
        email: email,
        password: password,
      );

  Future<String?> sendPasswordReset(String email) =>
      FirebaseSyncService.instance.sendPasswordReset(email);

  Future<String?> syncFromCloud() async {
    final user = _currentUser;
    if (user == null || !_cloudSignedIn) {
      return 'Sign in with a Firebase account to sync.';
    }
    final snap = await FirebaseSyncService.instance.fetchSnapshot(user);
    if (snap == null) {
      return FirebaseSyncService.instance.lastError ?? 'Could not sync data.';
    }
    _locations = snap.locations;
    _suppliers = snap.suppliers;
    _rawMaterials = snap.rawMaterials;
    _bulkItems = snap.bulkItems;
    _documents = snap.documents;
    _movements = snap.movements;
    _approvals = snap.approvals;
    _numberSeries = snap.numberSeries.isNotEmpty
        ? Map.of(snap.numberSeries)
        : Map.of(SeedData.defaultNumberSeries);
    _auditLogs = snap.auditLogs;
    _users = snap.users.isNotEmpty ? snap.users : [user];
    _lastSyncedAt = DateTime.now();
    notifyListeners();
    return null;
  }

  void signOut() {
    final wasCloud = _cloudSignedIn;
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
    if (wasCloud) {
      FirebaseSyncService.instance.signOut();
    }
    if (useDemoData) {
      _locations = List.of(SeedData.locations);
      _suppliers = List.of(SeedData.suppliers);
      _numberSeries = Map.of(SeedData.defaultNumberSeries);
      _users = List.of(SeedData.users);
      _rawMaterials = List.of(SeedData.rawMaterials);
      _bulkItems = List.of(SeedData.bulkItems);
      _movements = List.of(SeedData.movements);
      _documents = List.of(SeedData.documents);
      _approvals = List.of(SeedData.approvals);
      _auditLogs = List.of(SeedData.auditLogs);
    } else {
      _locations = [];
      _suppliers = [];
      _numberSeries = Map.of(SeedData.defaultNumberSeries);
      _users = [];
      _rawMaterials = [];
      _bulkItems = [];
      _movements = [];
      _documents = [];
      _approvals = [];
      _auditLogs = [];
    }
    _lastSyncedAt = null;
    _cloudSignedIn = false;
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
    final entry = AuditLogEntry(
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
    );
    _auditLogs.insert(0, entry);
    if (_cloudSignedIn) {
      FirebaseSyncService.instance.saveAuditLog(entry);
    }
  }

  String previewSeriesNumber(SeriesType type, {String? tag}) =>
      seriesConfig(type).formatNumber(tag: tag);

  bool isSeriesAuto(SeriesType type) => seriesConfig(type).mode == SeriesMode.auto;

  void _saveNumberSeries() {
    final map = <String, dynamic>{
      for (final entry in _numberSeries.entries)
        entry.key.name: entry.value.toJson(),
    };
    _savePref((p) => p.setString('numberSeriesJson', jsonEncode(map)));
  }

  /// Increments the sequence counter when the submitted value matches the auto-generated
  /// preview for [type] (or whenever [forceAdvance] is true).
  void _consumeSeriesIfAuto(
    SeriesType type,
    String submittedValue, {
    String? tag,
    bool forceAdvance = false,
  }) {
    final cfg = seriesConfig(type);
    final trimmed = submittedValue.trim().toUpperCase();
    final expected = cfg.formatNumber(tag: tag).toUpperCase();
    if (forceAdvance || (cfg.mode == SeriesMode.auto && trimmed == expected)) {
      _numberSeries[type] = cfg.copyWith(nextSequence: cfg.nextSequence + 1);
      _saveNumberSeries();
    }
  }

  String nextRawSku({String? categoryCode}) =>
      previewSeriesNumber(SeriesType.rawSku, tag: categoryCode);
  String nextBulkSku({String? containerCode}) =>
      previewSeriesNumber(SeriesType.bulkSku, tag: containerCode);
  String nextRawBatch({String? categoryCode}) =>
      previewSeriesNumber(SeriesType.rawBatch, tag: categoryCode);
  String nextProductionBatch({String? tag}) =>
      previewSeriesNumber(SeriesType.productionBatch, tag: tag);
  String nextMrnNumber() => previewSeriesNumber(SeriesType.mrn);
  String nextTransferNumber() => previewSeriesNumber(SeriesType.transfer);
  String nextIssueNumber() => previewSeriesNumber(SeriesType.productionIssue);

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

  /// Posts a single multi-item Material Receipt Note (MRN) atomically.
  String? postMrnDocument({
    required String locationId,
    required String mrnNo,
    required String supplierName,
    required String invoiceNo,
    required String vehicleNo,
    required MrnQcStatus qcStatus,
    required List<DocumentLineItem> lines,
    required String notes,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canRecordMovement) {
      return 'Your role cannot post MRNs.';
    }
    if (lines.isEmpty) return 'Add at least one item to the MRN.';
    for (final line in lines) {
      if (line.quantity <= 0) {
        return 'Quantity for "${line.itemName}" must be greater than zero.';
      }
    }

    final ref = mrnNo.trim().isEmpty ? nextMrnNumber() : mrnNo.trim();
    final party = supplierName.trim().isEmpty ? '-' : supplierName.trim();
    final now = DateTime.now();
    final recordedLines = <DocumentLineItem>[];

    for (final line in lines) {
      if (line.module == StockModule.rawMaterial) {
        final idx = _rawMaterials.indexWhere((e) => e.id == line.itemId);
        if (idx == -1) return 'Item "${line.itemName}" not found.';
        final old = _rawMaterials[idx];
        final before = old.systemStock;
        final after =
            qcStatus == MrnQcStatus.accepted ? before + line.quantity : before;
        final batch = line.batchNo.trim().isEmpty ? old.batchNo : line.batchNo.trim();
        if (qcStatus == MrnQcStatus.accepted) {
          _rawMaterials[idx] = old.copyWith(systemStock: after, batchNo: batch);
        }
        recordedLines.add(
          DocumentLineItem(
            itemId: old.id,
            itemCode: old.code,
            itemName: old.name,
            module: StockModule.rawMaterial,
            quantity: line.quantity,
            unit: old.unit,
            batchNo: batch,
            beforeQty: before,
            afterQty: after,
          ),
        );
        _movements.insert(
          0,
          StockMovement(
            id: _nextId('mv'),
            module: StockModule.rawMaterial,
            type: MovementType.mrn,
            locationId: locationId,
            itemId: old.id,
            itemName: old.name,
            quantity: line.quantity,
            unit: old.unit,
            partyOrTarget: party,
            referenceNo: ref,
            invoiceNo: invoiceNo.trim().isEmpty ? null : invoiceNo.trim(),
            vehicleNo: vehicleNo.trim().isEmpty ? null : vehicleNo.trim(),
            qcStatus: qcStatus,
            batchNo: batch,
            notes: notes.trim(),
            createdByName: user.name,
            createdByRole: user.role.label,
            createdAt: now,
          ),
        );
        _appendAudit(
          module: StockModule.rawMaterial,
          locationId: locationId,
          action: qcStatus == MrnQcStatus.accepted
              ? 'RM_MRN_ACCEPTED'
              : 'RM_MRN_HOLD',
          targetName: old.name,
          beforeValue: SahibFormat.qty(before, unit: old.unit),
          afterValue: qcStatus == MrnQcStatus.accepted
              ? SahibFormat.qty(after, unit: old.unit)
              : '${SahibFormat.qty(before, unit: old.unit)} (QC Hold: +${SahibFormat.qty(line.quantity, unit: old.unit)})',
          reason:
              '$ref · $party${invoiceNo.trim().isEmpty ? '' : ' · Inv ${invoiceNo.trim()}'}',
        );
      } else {
        final idx = _bulkItems.indexWhere((e) => e.id == line.itemId);
        if (idx == -1) return 'Bulk item "${line.itemName}" not found.';
        final old = _bulkItems[idx];
        final before = old.systemStock;
        final after =
            qcStatus == MrnQcStatus.accepted ? before + line.quantity : before;
        final batch = line.batchNo.trim().isEmpty ? old.batchNo : line.batchNo.trim();
        if (qcStatus == MrnQcStatus.accepted) {
          _bulkItems[idx] = old.copyWith(systemStock: after, batchNo: batch);
        }
        recordedLines.add(
          DocumentLineItem(
            itemId: old.id,
            itemCode: old.code,
            itemName: old.name,
            module: StockModule.bulk,
            quantity: line.quantity,
            unit: old.unit,
            batchNo: batch,
            beforeQty: before,
            afterQty: after,
          ),
        );
        _movements.insert(
          0,
          StockMovement(
            id: _nextId('mv'),
            module: StockModule.bulk,
            type: MovementType.mrn,
            locationId: locationId,
            itemId: old.id,
            itemName: old.name,
            quantity: line.quantity,
            unit: old.unit,
            partyOrTarget: party,
            referenceNo: ref,
            invoiceNo: invoiceNo.trim().isEmpty ? null : invoiceNo.trim(),
            vehicleNo: vehicleNo.trim().isEmpty ? null : vehicleNo.trim(),
            qcStatus: qcStatus,
            batchNo: batch,
            notes: notes.trim(),
            createdByName: user.name,
            createdByRole: user.role.label,
            createdAt: now,
          ),
        );
        _appendAudit(
          module: StockModule.bulk,
          locationId: locationId,
          action: qcStatus == MrnQcStatus.accepted
              ? 'BULK_MRN_ACCEPTED'
              : 'BULK_MRN_HOLD',
          targetName: old.name,
          beforeValue: SahibFormat.qty(before, unit: old.unit),
          afterValue: qcStatus == MrnQcStatus.accepted
              ? SahibFormat.qty(after, unit: old.unit)
              : '${SahibFormat.qty(before, unit: old.unit)} (QC Hold: +${SahibFormat.qty(line.quantity, unit: old.unit)})',
          reason:
              '$ref · $party${invoiceNo.trim().isEmpty ? '' : ' · Inv ${invoiceNo.trim()}'}',
        );
      }
    }

    _documents.insert(
      0,
      StockDocument(
        id: _nextId('doc'),
        type: DocumentType.mrn,
        docNumber: ref,
        locationId: locationId,
        partyOrLine: party,
        invoiceNo: invoiceNo.trim().isEmpty ? null : invoiceNo.trim(),
        vehicleNo: vehicleNo.trim().isEmpty ? null : vehicleNo.trim(),
        qcStatus: qcStatus,
        items: recordedLines,
        notes: notes.trim(),
        createdByName: user.name,
        createdByRole: user.role.label,
        createdAt: now,
      ),
    );
    _consumeSeriesIfAuto(SeriesType.mrn, ref);
    for (final line in recordedLines) {
      _consumeSeriesIfAuto(SeriesType.rawBatch, line.batchNo);
    }
    notifyListeners();
    return null;
  }

  /// Posts an atomic multi-item Stock Transfer from [sourceLocationId] to [destinationLocationId].
  String? postTransferDocument({
    required String sourceLocationId,
    required String destinationLocationId,
    required String transferNo,
    required String vehicleNo,
    required List<DocumentLineItem> lines,
    required String notes,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canRecordMovement) {
      return 'Your role cannot transfer stock.';
    }
    if (!user.canAccessLocation(sourceLocationId) ||
        !user.canAccessLocation(destinationLocationId)) {
      return 'You can only transfer stock between your assigned centres.';
    }
    if (sourceLocationId == destinationLocationId) {
      return 'Destination centre must differ from the source centre.';
    }
    if (lines.isEmpty) return 'Add at least one item to transfer.';

    // Validate ALL items before mutating any stock (atomic check)
    final requestedByItem = <String, double>{};
    for (final line in lines) {
      if (line.quantity <= 0) {
        return 'Quantity for "${line.itemName}" must be greater than zero.';
      }
      requestedByItem[line.itemId] =
          (requestedByItem[line.itemId] ?? 0) + line.quantity;
    }
    for (final entry in requestedByItem.entries) {
      final rmIdx = _rawMaterials.indexWhere((e) => e.id == entry.key);
      if (rmIdx != -1) {
        final item = _rawMaterials[rmIdx];
        if (entry.value > item.systemStock) {
          return 'Insufficient stock for ${item.name}. Available: ${SahibFormat.qty(item.systemStock, unit: item.unit)}.';
        }
        continue;
      }
      final bkIdx = _bulkItems.indexWhere((e) => e.id == entry.key);
      if (bkIdx != -1) {
        final item = _bulkItems[bkIdx];
        if (entry.value > item.systemStock) {
          return 'Insufficient bulk stock for ${item.name}. Available: ${SahibFormat.qty(item.systemStock, unit: item.unit)}.';
        }
        continue;
      }
      return 'One of the selected items no longer exists.';
    }

    final ref =
        transferNo.trim().isEmpty ? nextTransferNumber() : transferNo.trim();
    final srcName = locationName(sourceLocationId);
    final dstName = locationName(destinationLocationId);
    final now = DateTime.now();
    final recordedLines = <DocumentLineItem>[];

    for (final line in lines) {
      if (line.module == StockModule.rawMaterial) {
        final srcIdx = _rawMaterials.indexWhere((e) => e.id == line.itemId);
        final src = _rawMaterials[srcIdx];
        final srcBefore = src.systemStock;
        final srcAfter = srcBefore - line.quantity;
        final batch = line.batchNo.trim().isEmpty ? src.batchNo : line.batchNo.trim();
        _rawMaterials[srcIdx] = src.copyWith(systemStock: srcAfter);

        final dstIdx = _rawMaterials.indexWhere(
          (e) =>
              e.code.toUpperCase() == src.code.toUpperCase() &&
              e.locationId == destinationLocationId,
        );
        late final String dstId;
        late final double dstBefore;
        late final double dstAfter;
        if (dstIdx != -1) {
          dstBefore = _rawMaterials[dstIdx].systemStock;
          dstAfter = dstBefore + line.quantity;
          dstId = _rawMaterials[dstIdx].id;
          _rawMaterials[dstIdx] = _rawMaterials[dstIdx].copyWith(
            systemStock: dstAfter,
            batchNo: batch,
          );
        } else {
          dstBefore = 0;
          dstAfter = line.quantity;
          dstId = _nextId('rm');
          _rawMaterials.insert(
            0,
            RawMaterialItem(
              id: dstId,
              code: src.code,
              name: src.name,
              category: src.category,
              locationId: destinationLocationId,
              unit: src.unit,
              defaultPackSize: src.defaultPackSize,
              defaultTareKg: src.defaultTareKg,
              minStock: src.minStock,
              systemStock: dstAfter,
              batchNo: batch,
              supplier: src.supplier,
              expiryDate: src.expiryDate,
            ),
          );
        }
        recordedLines.add(
          DocumentLineItem(
            itemId: src.id,
            itemCode: src.code,
            itemName: src.name,
            module: StockModule.rawMaterial,
            quantity: line.quantity,
            unit: src.unit,
            batchNo: batch,
            beforeQty: srcBefore,
            afterQty: srcAfter,
          ),
        );
        _movements.insert(
          0,
          StockMovement(
            id: _nextId('mv'),
            module: StockModule.rawMaterial,
            type: MovementType.transferIn,
            locationId: destinationLocationId,
            counterpartLocationId: sourceLocationId,
            itemId: dstId,
            itemName: src.name,
            quantity: line.quantity,
            unit: src.unit,
            partyOrTarget: 'From $srcName',
            referenceNo: ref,
            vehicleNo: vehicleNo.trim().isEmpty ? null : vehicleNo.trim(),
            batchNo: batch,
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
            locationId: sourceLocationId,
            counterpartLocationId: destinationLocationId,
            itemId: src.id,
            itemName: src.name,
            quantity: line.quantity,
            unit: src.unit,
            partyOrTarget: 'To $dstName',
            referenceNo: ref,
            vehicleNo: vehicleNo.trim().isEmpty ? null : vehicleNo.trim(),
            batchNo: batch,
            notes: notes.trim(),
            createdByName: user.name,
            createdByRole: user.role.label,
            createdAt: now,
          ),
        );
        _appendAudit(
          module: StockModule.rawMaterial,
          locationId: sourceLocationId,
          action: 'RM_TRANSFER_OUT',
          targetName: src.name,
          beforeValue: SahibFormat.qty(srcBefore, unit: src.unit),
          afterValue: SahibFormat.qty(srcAfter, unit: src.unit),
          reason: '$ref · To $dstName',
        );
        _appendAudit(
          module: StockModule.rawMaterial,
          locationId: destinationLocationId,
          action: 'RM_TRANSFER_IN',
          targetName: src.name,
          beforeValue: SahibFormat.qty(dstBefore, unit: src.unit),
          afterValue: SahibFormat.qty(dstAfter, unit: src.unit),
          reason: '$ref · From $srcName',
        );
      } else {
        final srcIdx = _bulkItems.indexWhere((e) => e.id == line.itemId);
        final src = _bulkItems[srcIdx];
        final srcBefore = src.systemStock;
        final srcAfter = srcBefore - line.quantity;
        final batch = line.batchNo.trim().isEmpty ? src.batchNo : line.batchNo.trim();
        _bulkItems[srcIdx] = src.copyWith(systemStock: srcAfter);

        final dstIdx = _bulkItems.indexWhere(
          (e) =>
              e.code.toUpperCase() == src.code.toUpperCase() &&
              e.locationId == destinationLocationId,
        );
        late final String dstId;
        late final double dstBefore;
        late final double dstAfter;
        if (dstIdx != -1) {
          dstBefore = _bulkItems[dstIdx].systemStock;
          dstAfter = dstBefore + line.quantity;
          dstId = _bulkItems[dstIdx].id;
          _bulkItems[dstIdx] = _bulkItems[dstIdx].copyWith(
            systemStock: dstAfter,
            batchNo: batch,
          );
        } else {
          dstBefore = 0;
          dstAfter = line.quantity;
          dstId = _nextId('bk');
          _bulkItems.insert(
            0,
            BulkItem(
              id: dstId,
              code: src.code,
              name: src.name,
              tankOrBayCode: '${src.tankOrBayCode}-T',
              containerType: src.containerType,
              locationId: destinationLocationId,
              unit: src.unit,
              capacity: src.capacity,
              densityKgPerL: src.densityKgPerL,
              litersPerCm: src.litersPerCm,
              dipChart: src.dipChart,
              defaultContainerSize: src.defaultContainerSize,
              minStock: src.minStock,
              systemStock: dstAfter,
              batchNo: batch,
              expiryDate: src.expiryDate,
            ),
          );
        }
        recordedLines.add(
          DocumentLineItem(
            itemId: src.id,
            itemCode: src.code,
            itemName: src.name,
            module: StockModule.bulk,
            quantity: line.quantity,
            unit: src.unit,
            batchNo: batch,
            beforeQty: srcBefore,
            afterQty: srcAfter,
          ),
        );
        _movements.insert(
          0,
          StockMovement(
            id: _nextId('mv'),
            module: StockModule.bulk,
            type: MovementType.transferIn,
            locationId: destinationLocationId,
            counterpartLocationId: sourceLocationId,
            itemId: dstId,
            itemName: src.name,
            quantity: line.quantity,
            unit: src.unit,
            partyOrTarget: 'From $srcName',
            referenceNo: ref,
            vehicleNo: vehicleNo.trim().isEmpty ? null : vehicleNo.trim(),
            batchNo: batch,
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
            locationId: sourceLocationId,
            counterpartLocationId: destinationLocationId,
            itemId: src.id,
            itemName: src.name,
            quantity: line.quantity,
            unit: src.unit,
            partyOrTarget: 'To $dstName',
            referenceNo: ref,
            vehicleNo: vehicleNo.trim().isEmpty ? null : vehicleNo.trim(),
            batchNo: batch,
            notes: notes.trim(),
            createdByName: user.name,
            createdByRole: user.role.label,
            createdAt: now,
          ),
        );
        _appendAudit(
          module: StockModule.bulk,
          locationId: sourceLocationId,
          action: 'BULK_TRANSFER_OUT',
          targetName: src.name,
          beforeValue: SahibFormat.qty(srcBefore, unit: src.unit),
          afterValue: SahibFormat.qty(srcAfter, unit: src.unit),
          reason: '$ref · To $dstName',
        );
        _appendAudit(
          module: StockModule.bulk,
          locationId: destinationLocationId,
          action: 'BULK_TRANSFER_IN',
          targetName: src.name,
          beforeValue: SahibFormat.qty(dstBefore, unit: src.unit),
          afterValue: SahibFormat.qty(dstAfter, unit: src.unit),
          reason: '$ref · From $srcName',
        );
      }
    }

    _documents.insert(
      0,
      StockDocument(
        id: _nextId('doc'),
        type: DocumentType.transfer,
        docNumber: ref,
        locationId: sourceLocationId,
        destinationLocationId: destinationLocationId,
        partyOrLine: '$srcName → $dstName',
        vehicleNo: vehicleNo.trim().isEmpty ? null : vehicleNo.trim(),
        items: recordedLines,
        notes: notes.trim(),
        createdByName: user.name,
        createdByRole: user.role.label,
        createdAt: now,
      ),
    );
    _consumeSeriesIfAuto(SeriesType.transfer, ref);
    notifyListeners();
    return null;
  }

  /// Posts an atomic multi-item Production Issue voucher (strictly for Production use).
  String? postProductionIssueDocument({
    required String locationId,
    required String issueNo,
    required String productionLine,
    required String productionBatchNo,
    required List<DocumentLineItem> lines,
    required String notes,
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canRecordMovement) {
      return 'Your role cannot issue stock for production.';
    }
    if (lines.isEmpty) return 'Add at least one item to issue.';

    final requestedByItem = <String, double>{};
    for (final line in lines) {
      if (line.quantity <= 0) {
        return 'Quantity for "${line.itemName}" must be greater than zero.';
      }
      requestedByItem[line.itemId] =
          (requestedByItem[line.itemId] ?? 0) + line.quantity;
    }
    for (final entry in requestedByItem.entries) {
      final rmIdx = _rawMaterials.indexWhere((e) => e.id == entry.key);
      if (rmIdx != -1) {
        final item = _rawMaterials[rmIdx];
        if (entry.value > item.systemStock) {
          return 'Insufficient stock for ${item.name}. Available: ${SahibFormat.qty(item.systemStock, unit: item.unit)}.';
        }
        continue;
      }
      final bkIdx = _bulkItems.indexWhere((e) => e.id == entry.key);
      if (bkIdx != -1) {
        final item = _bulkItems[bkIdx];
        if (entry.value > item.systemStock) {
          return 'Insufficient bulk stock for ${item.name}. Available: ${SahibFormat.qty(item.systemStock, unit: item.unit)}.';
        }
        continue;
      }
      return 'One of the selected items no longer exists.';
    }

    final ref = issueNo.trim().isEmpty ? nextIssueNumber() : issueNo.trim();
    final lineLabel =
        productionLine.trim().isEmpty ? 'Production' : productionLine.trim();
    final batchLabel = productionBatchNo.trim();
    final now = DateTime.now();
    final recordedLines = <DocumentLineItem>[];

    for (final line in lines) {
      if (line.module == StockModule.rawMaterial) {
        final idx = _rawMaterials.indexWhere((e) => e.id == line.itemId);
        final old = _rawMaterials[idx];
        final before = old.systemStock;
        final after = before - line.quantity;
        final batch = line.batchNo.trim().isEmpty ? old.batchNo : line.batchNo.trim();
        _rawMaterials[idx] = old.copyWith(systemStock: after);

        recordedLines.add(
          DocumentLineItem(
            itemId: old.id,
            itemCode: old.code,
            itemName: old.name,
            module: StockModule.rawMaterial,
            quantity: line.quantity,
            unit: old.unit,
            batchNo: batch,
            beforeQty: before,
            afterQty: after,
          ),
        );
        _movements.insert(
          0,
          StockMovement(
            id: _nextId('mv'),
            module: StockModule.rawMaterial,
            type: MovementType.outward,
            locationId: locationId,
            itemId: old.id,
            itemName: old.name,
            quantity: line.quantity,
            unit: old.unit,
            partyOrTarget: batchLabel.isEmpty
                ? lineLabel
                : '$lineLabel · Batch $batchLabel',
            referenceNo: ref,
            batchNo: batch,
            notes: notes.trim(),
            createdByName: user.name,
            createdByRole: user.role.label,
            createdAt: now,
          ),
        );
        _appendAudit(
          module: StockModule.rawMaterial,
          locationId: locationId,
          action: 'RM_PROD_ISSUE',
          targetName: old.name,
          beforeValue: SahibFormat.qty(before, unit: old.unit),
          afterValue: SahibFormat.qty(after, unit: old.unit),
          reason:
              '$ref · $lineLabel${batchLabel.isEmpty ? '' : ' (Batch $batchLabel)'}',
        );
      } else {
        final idx = _bulkItems.indexWhere((e) => e.id == line.itemId);
        final old = _bulkItems[idx];
        final before = old.systemStock;
        final after = before - line.quantity;
        final batch = line.batchNo.trim().isEmpty ? old.batchNo : line.batchNo.trim();
        _bulkItems[idx] = old.copyWith(systemStock: after);

        recordedLines.add(
          DocumentLineItem(
            itemId: old.id,
            itemCode: old.code,
            itemName: old.name,
            module: StockModule.bulk,
            quantity: line.quantity,
            unit: old.unit,
            batchNo: batch,
            beforeQty: before,
            afterQty: after,
          ),
        );
        _movements.insert(
          0,
          StockMovement(
            id: _nextId('mv'),
            module: StockModule.bulk,
            type: MovementType.outward,
            locationId: locationId,
            itemId: old.id,
            itemName: old.name,
            quantity: line.quantity,
            unit: old.unit,
            partyOrTarget: batchLabel.isEmpty
                ? lineLabel
                : '$lineLabel · Batch $batchLabel',
            referenceNo: ref,
            batchNo: batch,
            notes: notes.trim(),
            createdByName: user.name,
            createdByRole: user.role.label,
            createdAt: now,
          ),
        );
        _appendAudit(
          module: StockModule.bulk,
          locationId: locationId,
          action: 'BULK_PROD_ISSUE',
          targetName: old.name,
          beforeValue: SahibFormat.qty(before, unit: old.unit),
          afterValue: SahibFormat.qty(after, unit: old.unit),
          reason:
              '$ref · $lineLabel${batchLabel.isEmpty ? '' : ' (Batch $batchLabel)'}',
        );
      }
    }

    _documents.insert(
      0,
      StockDocument(
        id: _nextId('doc'),
        type: DocumentType.productionIssue,
        docNumber: ref,
        locationId: locationId,
        partyOrLine: lineLabel,
        productionBatchNo: batchLabel.isEmpty ? null : batchLabel,
        items: recordedLines,
        notes: notes.trim(),
        createdByName: user.name,
        createdByRole: user.role.label,
        createdAt: now,
      ),
    );
    _consumeSeriesIfAuto(SeriesType.productionIssue, ref);
    if (batchLabel.isNotEmpty) {
      _consumeSeriesIfAuto(SeriesType.productionBatch, batchLabel);
    }
    notifyListeners();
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
    _consumeSeriesIfAuto(
      SeriesType.rawSku,
      item.code,
      tag: category.shortCode,
    );
    _consumeSeriesIfAuto(
      SeriesType.rawBatch,
      item.batchNo,
      tag: category.shortCode,
    );
    if (_cloudSignedIn) FirebaseSyncService.instance.saveRawMaterial(item);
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
    _consumeSeriesIfAuto(
      SeriesType.bulkSku,
      item.code,
      tag: containerType.shortCode,
    );
    _consumeSeriesIfAuto(
      SeriesType.productionBatch,
      item.batchNo,
      tag: containerType.shortCode,
    );
    if (_cloudSignedIn) FirebaseSyncService.instance.saveBulkItem(item);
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
    if (_cloudSignedIn) FirebaseSyncService.instance.saveRawMaterial(updated);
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
    if (_cloudSignedIn) FirebaseSyncService.instance.deleteRawMaterial(item.id);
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
    if (_cloudSignedIn) FirebaseSyncService.instance.saveBulkItem(updated);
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
    if (_cloudSignedIn) FirebaseSyncService.instance.deleteBulkItem(item.id);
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
    if (_cloudSignedIn) FirebaseSyncService.instance.saveLocation(loc);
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
    if (_cloudSignedIn) FirebaseSyncService.instance.saveLocation(updated);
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
    if (_cloudSignedIn) FirebaseSyncService.instance.deleteLocation(loc.id);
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
    final locations = assignedLocationIds.isEmpty && role.canViewAllLocations
        ? const <String>[]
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
    if (_cloudSignedIn) {
      FirebaseSyncService.instance.upsertUserProfile(updated);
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
    if (_cloudSignedIn) {
      FirebaseSyncService.instance.deleteUserProfile(target.id);
    }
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

  // ==================== SUPPLIERS CRUD ====================

  Supplier? findSupplierByName(String name) {
    final normalized = name.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    for (final s in _suppliers) {
      if (s.name.toLowerCase() == normalized ||
          s.tradeName.toLowerCase() == normalized) {
        return s;
      }
    }
    return null;
  }

  String? addSupplier({
    required String name,
    String tradeName = '',
    String address = '',
    String city = '',
    String pincode = '',
    String contactPerson = '',
    String phone = '',
    String email = '',
    String notes = '',
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canManageMasterData) {
      return 'Only Admin or Manager can add suppliers.';
    }
    final cleanName = name.trim();
    if (cleanName.length < 2) {
      return 'Supplier name must be at least 2 characters.';
    }
    final dupName = _suppliers.any(
      (s) => s.name.toLowerCase() == cleanName.toLowerCase(),
    );
    if (dupName) return 'A supplier named "$cleanName" already exists.';

    final sup = Supplier(
      id: _nextId('sup'),
      name: cleanName,
      tradeName: tradeName.trim(),
      address: address.trim(),
      city: city.trim(),
      pincode: pincode.trim(),
      contactPerson: contactPerson.trim(),
      phone: phone.trim(),
      email: email.trim(),
      notes: notes.trim(),
    );
    _suppliers.insert(0, sup);
    _appendAudit(
      module: StockModule.system,
      locationId: 'all',
      action: 'SUPPLIER_ADDED',
      targetName: sup.name,
      beforeValue: '-',
      afterValue: sup.city.isEmpty ? sup.name : '${sup.name} · ${sup.city}',
      reason: 'Added supplier',
    );
    if (_cloudSignedIn) FirebaseSyncService.instance.saveSupplier(sup);
    notifyListeners();
    return null;
  }

  String? updateSupplier({
    required String id,
    required String name,
    String tradeName = '',
    String address = '',
    String city = '',
    String pincode = '',
    String contactPerson = '',
    String phone = '',
    String email = '',
    String notes = '',
  }) {
    final user = _currentUser;
    if (user == null || !user.role.canManageMasterData) {
      return 'Only Admin or Manager can edit suppliers.';
    }
    final idx = _suppliers.indexWhere((s) => s.id == id);
    if (idx == -1) return 'Supplier not found.';
    final cleanName = name.trim();
    if (cleanName.length < 2) {
      return 'Supplier name must be at least 2 characters.';
    }
    final dupName = _suppliers.any(
      (s) => s.id != id && s.name.toLowerCase() == cleanName.toLowerCase(),
    );
    if (dupName) return 'Another supplier already has the name "$cleanName".';

    final old = _suppliers[idx];
    final updated = old.copyWith(
      name: cleanName,
      tradeName: tradeName.trim(),
      address: address.trim(),
      city: city.trim(),
      pincode: pincode.trim(),
      contactPerson: contactPerson.trim(),
      phone: phone.trim(),
      email: email.trim(),
      notes: notes.trim(),
    );
    _suppliers[idx] = updated;
    _appendAudit(
      module: StockModule.system,
      locationId: 'all',
      action: 'SUPPLIER_UPDATED',
      targetName: updated.name,
      beforeValue: old.name,
      afterValue: updated.name,
      reason: 'Updated supplier master record',
    );
    if (_cloudSignedIn) FirebaseSyncService.instance.saveSupplier(updated);
    notifyListeners();
    return null;
  }

  String? deleteSupplier(Supplier sup) {
    final user = _currentUser;
    if (user == null || !user.role.canManageMasterData) {
      return 'Only Admin or Manager can delete suppliers.';
    }
    _suppliers.removeWhere((s) => s.id == sup.id);
    _appendAudit(
      module: StockModule.system,
      locationId: 'all',
      action: 'SUPPLIER_DELETED',
      targetName: sup.name,
      beforeValue: sup.name,
      afterValue: 'Deleted',
      reason: 'Removed supplier from master list',
    );
    if (_cloudSignedIn) FirebaseSyncService.instance.deleteSupplier(sup.id);
    notifyListeners();
    return null;
  }

  // ==================== NUMBER SERIES ====================

  String? updateNumberSeries(NumberSeriesConfig updated) {
    final user = _currentUser;
    if (user == null || !user.role.canManageMasterData) {
      return 'Only Admin or Manager can edit numbering series.';
    }
    if (updated.nextSequence < 1) {
      return 'Next sequence number must be at least 1.';
    }
    final old = seriesConfig(updated.type);
    _numberSeries[updated.type] = updated;
    _saveNumberSeries();
    _appendAudit(
      module: StockModule.system,
      locationId: 'all',
      action: 'SERIES_CONFIG_UPDATED',
      targetName: updated.type.label,
      beforeValue: '${old.mode.label} · ${old.formatNumber(tag: 'TAG')}',
      afterValue: '${updated.mode.label} · ${updated.formatNumber(tag: 'TAG')}',
      reason: 'Updated numbering series configuration',
    );
    if (_cloudSignedIn) FirebaseSyncService.instance.saveNumberSeries(updated);
    notifyListeners();
    return null;
  }

  String? resetNumberSeriesDefaults() {
    final user = _currentUser;
    if (user == null || !user.role.canManageMasterData) {
      return 'Only Admin or Manager can reset numbering series.';
    }
    _numberSeries = Map.of(SeedData.defaultNumberSeries);
    _saveNumberSeries();
    _appendAudit(
      module: StockModule.system,
      locationId: 'all',
      action: 'SERIES_CONFIG_RESET',
      targetName: 'All Number Series',
      beforeValue: 'Custom',
      afterValue: 'Factory Defaults',
      reason: 'Reset all SKU, Batch & Voucher series to defaults',
    );
    notifyListeners();
    return null;
  }

  @override
  void dispose() {
    FirebaseSyncService.instance.stopRealtimeListeners();
    super.dispose();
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
