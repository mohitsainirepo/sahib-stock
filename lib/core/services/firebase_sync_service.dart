import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';
import '../../models/app_models.dart';
import '../../models/enums.dart';

class CloudSnapshot {
  const CloudSnapshot({
    this.locations = const [],
    this.suppliers = const [],
    this.rawMaterials = const [],
    this.bulkItems = const [],
    this.documents = const [],
    this.movements = const [],
    this.approvals = const [],
    this.numberSeries = const {},
    this.auditLogs = const [],
    this.users = const [],
  });

  final List<StockLocation> locations;
  final List<Supplier> suppliers;
  final List<RawMaterialItem> rawMaterials;
  final List<BulkItem> bulkItems;
  final List<StockDocument> documents;
  final List<StockMovement> movements;
  final List<ApprovalRequest> approvals;
  final Map<SeriesType, NumberSeriesConfig> numberSeries;
  final List<AuditLogEntry> auditLogs;
  final List<AppUser> users;
}

class FirebaseSyncService {
  FirebaseSyncService._();
  static final FirebaseSyncService instance = FirebaseSyncService._();

  bool _initialized = false;
  bool get isReady => _initialized;

  FirebaseFirestore? _db;
  FirebaseAuth? _auth;
  final List<StreamSubscription<QuerySnapshot<Map<String, dynamic>>>> _subs = [];
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _selfUserSub;
  bool get isListening => _subs.isNotEmpty || _selfUserSub != null;

  String? lastError;

  String get projectId => DefaultFirebaseOptions.android.projectId;
  String get databaseId => DefaultFirebaseOptions.databaseId;
  String get region => DefaultFirebaseOptions.region;

  User? get currentFirebaseUser => _initialized ? _auth?.currentUser : null;
  String? get currentUid => currentFirebaseUser?.uid;

  Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
      _auth = FirebaseAuth.instance;
      _db = FirebaseFirestore.instanceFor(
        app: Firebase.app(),
        databaseId: DefaultFirebaseOptions.databaseId,
      );
      _db!.settings = const Settings(persistenceEnabled: true);
      _initialized = true;
      lastError = null;
      return true;
    } catch (e) {
      _initialized = false;
      lastError = e.toString();
      return false;
    }
  }

  /// Restores an already persisted Firebase Auth session on app launch.
  /// Returns `user: null, error: null` when no session is stored.
  Future<({AppUser? user, String? error})> restoreCurrentUser() async {
    if (!_initialized || _auth == null || _db == null) {
      return (user: null, error: null);
    }
    final fbUser = _auth!.currentUser;
    if (fbUser == null) {
      return (user: null, error: null);
    }
    try {
      return await _resolveUserProfile(fbUser);
    } on FirebaseAuthException catch (e) {
      return (user: null, error: _friendlyAuthError(e));
    } on FirebaseException catch (e) {
      // Fallback to Firestore offline cache when launching without network.
      try {
        final cached = await _db!
            .collection('users')
            .doc(fbUser.uid)
            .get(const GetOptions(source: Source.cache));
        if (cached.exists && cached.data() != null) {
          final user = _userFromMap(cached.data()!);
          if (user.role == UserRole.storekeeper &&
              user.assignedLocationIds.isEmpty) {
            await _auth!.signOut();
            return (
              user: null,
              error:
                  'Ask your Admin to assign your Material Centres before signing in.',
            );
          }
          lastError = e.message ?? e.code;
          return (user: user, error: null);
        }
      } catch (_) {}
      lastError = e.message ?? e.code;
      return (user: null, error: 'Database error: ${e.message ?? e.code}');
    } catch (e) {
      lastError = e.toString();
      return (user: null, error: e.toString());
    }
  }

  /// Signs into Firebase Auth using Email & Password and resolves the user's RBAC profile
  /// from `users/{uid}` in `sahib-stock-db`.
  Future<({AppUser? user, String? error})> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!_initialized || _auth == null || _db == null) {
      return (user: null, error: 'Firebase is not initialized.');
    }
    try {
      final cred = await _auth!.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final fbUser = cred.user;
      if (fbUser == null) {
        return (user: null, error: 'Authentication failed. Try again.');
      }
      return await _resolveUserProfile(fbUser);
    } on FirebaseAuthException catch (e) {
      return (user: null, error: _friendlyAuthError(e));
    } on FirebaseException catch (e) {
      lastError = e.message ?? e.code;
      return (user: null, error: 'Database error: ${e.message ?? e.code}');
    } catch (e) {
      lastError = e.toString();
      return (user: null, error: e.toString());
    }
  }

  /// Signs in with Google via Firebase Auth's built-in OAuth flow (no extra package
  /// or SHA-1 required when Google Sign-In is enabled in Firebase).
  Future<({AppUser? user, String? error})> signInWithGoogle() async {
    if (!_initialized || _auth == null || _db == null) {
      return (user: null, error: 'Firebase is not initialized.');
    }
    try {
      final provider = GoogleAuthProvider()..addScope('email');
      final cred = await _auth!.signInWithProvider(provider);
      final fbUser = cred.user;
      if (fbUser == null) {
        return (user: null, error: 'Google sign-in was cancelled.');
      }
      return await _resolveUserProfile(fbUser);
    } on FirebaseAuthException catch (e) {
      return (user: null, error: _friendlyAuthError(e));
    } on FirebaseException catch (e) {
      lastError = e.message ?? e.code;
      return (user: null, error: 'Database error: ${e.message ?? e.code}');
    } catch (e) {
      lastError = e.toString();
      return (user: null, error: e.toString());
    }
  }

  Future<({AppUser? user, String? error})> _resolveUserProfile(
    User fbUser,
  ) async {
    final docRef = _db!.collection('users').doc(fbUser.uid);
    final snap = await docRef.get();

    if (snap.exists && snap.data() != null) {
      final user = _userFromMap(snap.data()!);
      if (user.role == UserRole.storekeeper &&
          user.assignedLocationIds.isEmpty) {
        await _auth!.signOut();
        return (
          user: null,
          error:
              'Your account is pending access. Ask your Admin to assign your Material Centres before signing in.',
        );
      }
      lastError = null;
      return (user: user, error: null);
    }

    final isBootstrap = (fbUser.email ?? '').toLowerCase() ==
            DefaultFirebaseOptions.bootstrapAdminEmail.toLowerCase() &&
        fbUser.emailVerified;

    if (isBootstrap) {
      final adminUser = AppUser(
        id: fbUser.uid,
        name: (fbUser.displayName ?? '').trim().isNotEmpty
            ? fbUser.displayName!.trim()
            : 'Sahib Admin',
        email: fbUser.email ?? '',
        password: '',
        role: UserRole.admin,
        assignedLocationIds: const [],
      );
      await docRef.set({
        'uid': adminUser.id,
        'name': adminUser.name,
        'email': adminUser.email,
        'role': adminUser.role.name,
        'assignedLocationIds': adminUser.assignedLocationIds,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      lastError = null;
      return (user: adminUser, error: null);
    }

    if (!fbUser.emailVerified) {
      await fbUser.sendEmailVerification();
      await _auth!.signOut();
      return (
        user: null,
        error:
            'Please verify your email address first. A verification link has been sent.',
      );
    }

    final staffUser = AppUser(
      id: fbUser.uid,
      name: (fbUser.displayName ?? '').trim().isNotEmpty
          ? fbUser.displayName!.trim()
          : (fbUser.email ?? 'staff').split('@').first,
      email: fbUser.email ?? '',
      password: '',
      role: UserRole.storekeeper,
      assignedLocationIds: const [],
    );
    await docRef.set({
      'uid': staffUser.id,
      'name': staffUser.name,
      'email': staffUser.email,
      'role': staffUser.role.name,
      'assignedLocationIds': const <String>[],
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await _auth!.signOut();
    return (
      user: null,
      error:
          'Account created. Ask your Admin to assign your Material Centres before signing in.',
    );
  }

  Future<String?> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!_initialized || _auth == null) {
      return 'Firebase is not initialized.';
    }
    try {
      final cred = await _auth!.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await cred.user?.updateDisplayName(name.trim());
      await cred.user?.sendEmailVerification();
      await _auth!.signOut();
      return null;
    } on FirebaseAuthException catch (e) {
      return _friendlyAuthError(e);
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> sendPasswordReset(String email) async {
    if (!_initialized || _auth == null) {
      return 'Firebase is not initialized.';
    }
    try {
      await _auth!.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return _friendlyAuthError(e);
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> signOut() async {
    await stopRealtimeListeners();
    if (!_initialized || _auth == null) return;
    try {
      await _auth!.signOut();
    } catch (_) {}
  }

  Future<void> stopRealtimeListeners() async {
    await _selfUserSub?.cancel();
    _selfUserSub = null;
    for (final sub in _subs) {
      await sub.cancel();
    }
    _subs.clear();
  }

  Query<Map<String, dynamic>> _locationScopedQuery(
    FirebaseFirestore db,
    String collection,
    AppUser user,
  ) {
    final col = db.collection(collection);
    if (user.role == UserRole.storekeeper &&
        user.assignedLocationIds.isNotEmpty &&
        user.assignedLocationIds.length <= 30) {
      return col.where('locationId', whereIn: user.assignedLocationIds);
    }
    return col;
  }

  Query<Map<String, dynamic>> _auditLogScopedQuery(
    FirebaseFirestore db,
    AppUser user,
  ) {
    final col = db.collection('audit_logs');
    if (user.role == UserRole.storekeeper) {
      return col.where('userId', isEqualTo: user.id);
    }
    return col;
  }

  /// Subscribes to live Firestore `.snapshots()` across all collections so changes on
  /// any phone update the UI immediately without tapping Sync Now.
  Future<void> startRealtimeListeners({
    required AppUser user,
    void Function(AppUser)? onSelfUser,
    void Function()? onSelfUserRemoved,
    void Function(List<StockLocation>)? onLocations,
    void Function(List<Supplier>)? onSuppliers,
    void Function(List<RawMaterialItem>)? onRawMaterials,
    void Function(List<BulkItem>)? onBulkItems,
    void Function(List<StockDocument>)? onDocuments,
    void Function(List<StockMovement>)? onMovements,
    void Function(List<ApprovalRequest>)? onApprovals,
    void Function(Map<SeriesType, NumberSeriesConfig>)? onNumberSeries,
    void Function(List<AuditLogEntry>)? onAuditLogs,
    void Function(List<AppUser>)? onUsers,
  }) async {
    await stopRealtimeListeners();
    if (!_initialized || _db == null || _auth?.currentUser == null) return;
    final db = _db!;

    void onErr(Object e) {
      lastError = e is FirebaseException ? (e.message ?? e.code) : e.toString();
    }

    if (onSelfUser != null || onSelfUserRemoved != null) {
      _selfUserSub = db.collection('users').doc(user.id).snapshots().listen(
            (doc) {
              if (!doc.exists || doc.data() == null) {
                onSelfUserRemoved?.call();
                return;
              }
              onSelfUser?.call(_userFromMap(doc.data()!));
            },
            onError: onErr,
          );
    }

    if (onLocations != null) {
      _subs.add(
        db.collection('locations').snapshots().listen(
              (s) => onLocations(
                s.docs.map((d) => _locationFromMap(d.data())).toList(),
              ),
              onError: onErr,
            ),
      );
    }
    if (onSuppliers != null) {
      _subs.add(
        db.collection('suppliers').snapshots().listen(
              (s) => onSuppliers(
                s.docs.map((d) => _supplierFromMap(d.data())).toList(),
              ),
              onError: onErr,
            ),
      );
    }
    if (onRawMaterials != null) {
      _subs.add(
        _locationScopedQuery(db, 'raw_materials', user).snapshots().listen(
              (s) => onRawMaterials(
                s.docs.map((d) => _rawMaterialFromMap(d.data())).toList(),
              ),
              onError: onErr,
            ),
      );
    }
    if (onBulkItems != null) {
      _subs.add(
        _locationScopedQuery(db, 'bulk_items', user).snapshots().listen(
              (s) => onBulkItems(
                s.docs.map((d) => _bulkItemFromMap(d.data())).toList(),
              ),
              onError: onErr,
            ),
      );
    }
    if (onDocuments != null) {
      _subs.add(
        _locationScopedQuery(db, 'documents', user).snapshots().listen(
              (s) => onDocuments(
                s.docs.map((d) => _documentFromMap(d.data())).toList(),
              ),
              onError: onErr,
            ),
      );
    }
    if (onMovements != null) {
      var rmMvs = <StockMovement>[];
      var bkMvs = <StockMovement>[];
      void emit() {
        final merged = <StockMovement>[...rmMvs, ...bkMvs]
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        onMovements(merged);
      }

      _subs.add(
        _locationScopedQuery(db, 'raw_material_movements', user)
            .snapshots()
            .listen(
              (s) {
                rmMvs = s.docs.map((d) => _movementFromMap(d.data())).toList();
                emit();
              },
              onError: onErr,
            ),
      );
      _subs.add(
        _locationScopedQuery(db, 'bulk_movements', user).snapshots().listen(
              (s) {
                bkMvs = s.docs.map((d) => _movementFromMap(d.data())).toList();
                emit();
              },
              onError: onErr,
            ),
      );
    }
    if (onApprovals != null) {
      _subs.add(
        _locationScopedQuery(db, 'approvals', user).snapshots().listen(
              (s) => onApprovals(
                s.docs.map((d) => _approvalFromMap(d.data())).toList(),
              ),
              onError: onErr,
            ),
      );
    }
    if (onNumberSeries != null) {
      _subs.add(
        db.collection('number_series').snapshots().listen(
              (s) {
                final map = <SeriesType, NumberSeriesConfig>{};
                for (final d in s.docs) {
                  final cfg = NumberSeriesConfig.fromJson(d.data());
                  map[cfg.type] = cfg;
                }
                onNumberSeries(map);
              },
              onError: onErr,
            ),
      );
    }
    if (onAuditLogs != null) {
      _subs.add(
        _auditLogScopedQuery(db, user).snapshots().listen(
              (s) => onAuditLogs(
                s.docs.map((d) => _auditLogFromMap(d.data())).toList(),
              ),
              onError: onErr,
            ),
      );
    }
    if (onUsers != null && user.role == UserRole.admin) {
      _subs.add(
        db.collection('users').snapshots().listen(
              (s) => onUsers(
                s.docs.map((d) => _userFromMap(d.data())).toList(),
              ),
              onError: onErr,
            ),
      );
    }
  }

  String _friendlyAuthError(FirebaseAuthException e) {
    return switch (e.code) {
      'user-not-found' || 'invalid-credential' =>
        'Invalid email or password.',
      'wrong-password' => 'Incorrect password.',
      'email-already-in-use' => 'An account with this email already exists.',
      'weak-password' => 'Password must be at least 6 characters.',
      'invalid-email' => 'Enter a valid email address.',
      'operation-not-allowed' =>
        'Email/Password sign-in is not enabled yet in Firebase Console.',
      'network-request-failed' => 'No internet connection.',
      _ => e.message ?? 'Authentication error (${e.code}).',
    };
  }

  Future<CloudSnapshot?> fetchSnapshot(AppUser user) async {
    if (!_initialized || _db == null || _auth?.currentUser == null) return null;
    try {
      final db = _db!;
      final locSnap = await db.collection('locations').get();
      final supSnap = await db.collection('suppliers').get();
      final seriesSnap = await db.collection('number_series').get();

      final rmSnap =
          await _locationScopedQuery(db, 'raw_materials', user).get();
      final bkSnap = await _locationScopedQuery(db, 'bulk_items', user).get();
      final docSnap = await _locationScopedQuery(db, 'documents', user).get();
      final rmMvSnap =
          await _locationScopedQuery(db, 'raw_material_movements', user).get();
      final bkMvSnap =
          await _locationScopedQuery(db, 'bulk_movements', user).get();
      final apSnap = await _locationScopedQuery(db, 'approvals', user).get();
      final logSnap = await _auditLogScopedQuery(db, user).get();

      final users = <AppUser>[];
      if (user.role == UserRole.admin) {
        final uSnap = await db.collection('users').get();
        for (final d in uSnap.docs) {
          users.add(_userFromMap(d.data()));
        }
      }

      final series = <SeriesType, NumberSeriesConfig>{};
      for (final d in seriesSnap.docs) {
        final cfg = NumberSeriesConfig.fromJson(d.data());
        series[cfg.type] = cfg;
      }

      final movements = <StockMovement>[
        ...rmMvSnap.docs.map((d) => _movementFromMap(d.data())),
        ...bkMvSnap.docs.map((d) => _movementFromMap(d.data())),
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      lastError = null;
      return CloudSnapshot(
        locations: locSnap.docs.map((d) => _locationFromMap(d.data())).toList(),
        suppliers: supSnap.docs.map((d) => _supplierFromMap(d.data())).toList(),
        rawMaterials:
            rmSnap.docs.map((d) => _rawMaterialFromMap(d.data())).toList(),
        bulkItems: bkSnap.docs.map((d) => _bulkItemFromMap(d.data())).toList(),
        documents: docSnap.docs.map((d) => _documentFromMap(d.data())).toList(),
        movements: movements,
        approvals: apSnap.docs.map((d) => _approvalFromMap(d.data())).toList(),
        numberSeries: series,
        auditLogs: logSnap.docs.map((d) => _auditLogFromMap(d.data())).toList(),
        users: users,
      );
    } on FirebaseException catch (e) {
      lastError = e.message ?? e.code;
      return null;
    } catch (e) {
      lastError = e.toString();
      return null;
    }
  }

  /// Admin-only helper to push initial seed master data into an empty `sahib-stock-db`.
  Future<String?> seedInitialMasterData({
    required List<StockLocation> locations,
    required List<Supplier> suppliers,
    required List<RawMaterialItem> rawMaterials,
    required List<BulkItem> bulkItems,
    required List<NumberSeriesConfig> numberSeries,
  }) async {
    if (!_initialized || _db == null || _auth?.currentUser == null) {
      return 'Sign in with Firebase Admin first.';
    }
    try {
      final batch = _db!.batch();
      for (final loc in locations) {
        batch.set(_db!.collection('locations').doc(loc.id), _locationToMap(loc));
      }
      for (final sup in suppliers) {
        batch.set(_db!.collection('suppliers').doc(sup.id), _supplierToMap(sup));
      }
      for (final rm in rawMaterials) {
        batch.set(
          _db!.collection('raw_materials').doc(rm.id),
          _rawMaterialToMap(rm),
        );
      }
      for (final bk in bulkItems) {
        batch.set(_db!.collection('bulk_items').doc(bk.id), _bulkItemToMap(bk));
      }
      for (final s in numberSeries) {
        batch.set(
          _db!.collection('number_series').doc(s.type.name),
          {...s.toJson(), 'updatedAt': FieldValue.serverTimestamp()},
        );
      }
      await batch.commit();
      lastError = null;
      return null;
    } on FirebaseException catch (e) {
      lastError = e.message ?? e.code;
      return e.message ?? e.code;
    }
  }

  // ==================== SAFE FIRE-AND-FORGET SYNC WRITERS ====================

  Future<void> saveLocation(StockLocation loc) =>
      _safeRun(() => _db!.collection('locations').doc(loc.id).set(_locationToMap(loc)));

  Future<void> deleteLocation(String id) =>
      _safeRun(() => _db!.collection('locations').doc(id).delete());

  Future<void> saveSupplier(Supplier sup) =>
      _safeRun(() => _db!.collection('suppliers').doc(sup.id).set(_supplierToMap(sup)));

  Future<void> deleteSupplier(String id) =>
      _safeRun(() => _db!.collection('suppliers').doc(id).delete());

  Future<void> saveRawMaterial(RawMaterialItem item) => _safeRun(
        () => _db!
            .collection('raw_materials')
            .doc(item.id)
            .set(_rawMaterialToMap(item)),
      );

  Future<void> deleteRawMaterial(String id) =>
      _safeRun(() => _db!.collection('raw_materials').doc(id).delete());

  Future<void> saveBulkItem(BulkItem item) => _safeRun(
        () => _db!.collection('bulk_items').doc(item.id).set(_bulkItemToMap(item)),
      );

  Future<void> deleteBulkItem(String id) =>
      _safeRun(() => _db!.collection('bulk_items').doc(id).delete());

  Future<void> saveNumberSeries(NumberSeriesConfig cfg) => _safeRun(
        () => _db!.collection('number_series').doc(cfg.type.name).set({
          ...cfg.toJson(),
          'updatedAt': FieldValue.serverTimestamp(),
        }),
      );

  Future<void> saveApproval(ApprovalRequest ap) => _safeRun(
        () => _db!.collection('approvals').doc(ap.id).set({
          'id': ap.id,
          'module': ap.module.name,
          'locationId': ap.locationId,
          'itemId': ap.itemId,
          'itemName': ap.itemName,
          'unit': ap.unit,
          'systemQty': ap.systemQty,
          'physicalQty': ap.physicalQty,
          'calcBreakdown': ap.calcBreakdown,
          'reason': ap.reason,
          'requestedByUid': currentUid ?? '',
          'requestedByName': ap.requestedByName,
          'requestedByRole': ap.requestedByRole.toLowerCase(),
          'requestedAt': FieldValue.serverTimestamp(),
          'status': 'pending',
        }),
      );

  Future<void> saveAuditLog(AuditLogEntry entry) => _safeRun(
        () => _db!.collection('audit_logs').doc(entry.id).set({
          'id': entry.id,
          'module': entry.module.name,
          'locationId': entry.locationId,
          'action': entry.action,
          'targetName': entry.targetName,
          'beforeValue': entry.beforeValue,
          'afterValue': entry.afterValue,
          'reason': entry.reason,
          'userId': currentUid ?? '',
          'userName': entry.userName,
          'userRole': entry.userRole.toLowerCase(),
          'timestamp': FieldValue.serverTimestamp(),
        }),
      );

  Future<void> updateMyDisplayName(String newName) => _safeRun(() async {
        final uid = currentUid;
        if (uid == null) return;
        await _db!.collection('users').doc(uid).update({
          'name': newName.trim(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        await _auth?.currentUser?.updateDisplayName(newName.trim());
      });

  Future<void> upsertUserProfile(AppUser user) => _safeRun(
        () => _db!.collection('users').doc(user.id).set(
          {
            'uid': user.id,
            'name': user.name,
            'email': user.email,
            'role': user.role.name,
            'assignedLocationIds': user.assignedLocationIds,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        ),
      );

  Future<void> deleteUserProfile(String uid) =>
      _safeRun(() => _db!.collection('users').doc(uid).delete());

  Future<void> commitDocumentAndMovements({
    required StockDocument document,
    required List<StockMovement> movements,
    required List<RawMaterialItem> updatedRawMaterials,
    required List<BulkItem> updatedBulkItems,
    required Map<String, String> lastMovementByItemId,
  }) =>
      _safeRun(() async {
        final db = _db!;
        final batch = db.batch();
        batch.set(
          db.collection('documents').doc(document.id),
          _documentToMap(document, currentUid ?? ''),
        );
        for (final mv in movements) {
          final col = mv.module == StockModule.bulk
              ? 'bulk_movements'
              : 'raw_material_movements';
          batch.set(
            db.collection(col).doc(mv.id),
            _movementToMap(mv, currentUid ?? ''),
          );
        }
        for (final rm in updatedRawMaterials) {
          final mvId = lastMovementByItemId[rm.id];
          batch.set(
            db.collection('raw_materials').doc(rm.id),
            {
              ..._rawMaterialToMap(rm),
              'lastMovementId': ?mvId,
            },
          );
        }
        for (final bk in updatedBulkItems) {
          final mvId = lastMovementByItemId[bk.id];
          batch.set(
            db.collection('bulk_items').doc(bk.id),
            {
              ..._bulkItemToMap(bk),
              'lastMovementId': ?mvId,
            },
          );
        }
        await batch.commit();
      });

  Future<void> _safeRun(Future<void> Function() op) async {
    if (!_initialized || _db == null || _auth?.currentUser == null) return;
    try {
      await op();
      lastError = null;
    } on FirebaseException catch (e) {
      lastError = e.message ?? e.code;
    } catch (e) {
      lastError = e.toString();
    }
  }

  // ==================== MAPPERS ====================

  Map<String, dynamic> _locationToMap(StockLocation loc) => {
        'id': loc.id,
        'name': loc.name,
        'code': loc.code,
        'type': loc.type,
        'city': loc.city,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  StockLocation _locationFromMap(Map<String, dynamic> m) => StockLocation(
        id: m['id']?.toString() ?? '',
        name: m['name']?.toString() ?? '',
        code: m['code']?.toString() ?? '',
        type: m['type']?.toString() ?? '',
        city: m['city']?.toString() ?? '',
      );

  Map<String, dynamic> _supplierToMap(Supplier s) => {
        'id': s.id,
        'name': s.name,
        'tradeName': s.tradeName,
        'address': s.address,
        'city': s.city,
        'pincode': s.pincode,
        'contactPerson': s.contactPerson,
        'phone': s.phone,
        'email': s.email,
        'notes': s.notes,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  Supplier _supplierFromMap(Map<String, dynamic> m) => Supplier(
        id: m['id']?.toString() ?? '',
        name: m['name']?.toString() ?? '',
        tradeName: m['tradeName']?.toString() ?? '',
        address: m['address']?.toString() ?? '',
        city: m['city']?.toString() ?? '',
        pincode: m['pincode']?.toString() ?? '',
        contactPerson: m['contactPerson']?.toString() ?? '',
        phone: m['phone']?.toString() ?? '',
        email: m['email']?.toString() ?? '',
        notes: m['notes']?.toString() ?? '',
      );

  Map<String, dynamic> _rawMaterialToMap(RawMaterialItem i) => {
        'id': i.id,
        'code': i.code,
        'name': i.name,
        'category': i.category.name,
        'locationId': i.locationId,
        'unit': i.unit,
        'defaultPackSize': i.defaultPackSize,
        'defaultTareKg': i.defaultTareKg,
        'minStock': i.minStock,
        'systemStock': i.systemStock,
        'batchNo': i.batchNo,
        'supplier': i.supplier,
        if (i.expiryDate != null)
          'expiryDate': Timestamp.fromDate(i.expiryDate!),
        if (i.lastCountedAt != null)
          'lastCountedAt': Timestamp.fromDate(i.lastCountedAt!),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  RawMaterialItem _rawMaterialFromMap(Map<String, dynamic> m) =>
      RawMaterialItem(
        id: m['id']?.toString() ?? '',
        code: m['code']?.toString() ?? '',
        name: m['name']?.toString() ?? '',
        category: RawMaterialCategory.values.firstWhere(
          (e) => e.name == m['category'],
          orElse: () => RawMaterialCategory.technical,
        ),
        locationId: m['locationId']?.toString() ?? '',
        unit: m['unit']?.toString() ?? 'kg',
        defaultPackSize: (m['defaultPackSize'] as num?)?.toDouble() ?? 0,
        defaultTareKg: (m['defaultTareKg'] as num?)?.toDouble() ?? 0,
        minStock: (m['minStock'] as num?)?.toDouble() ?? 0,
        systemStock: (m['systemStock'] as num?)?.toDouble() ?? 0,
        batchNo: m['batchNo']?.toString() ?? '',
        supplier: m['supplier']?.toString() ?? '-',
        expiryDate: _toDate(m['expiryDate']),
        lastCountedAt: _toDate(m['lastCountedAt']),
      );

  Map<String, dynamic> _bulkItemToMap(BulkItem i) => {
        'id': i.id,
        'code': i.code,
        'name': i.name,
        'tankOrBayCode': i.tankOrBayCode,
        'containerType': i.containerType.name,
        'locationId': i.locationId,
        'unit': i.unit,
        'capacity': i.capacity,
        'densityKgPerL': i.densityKgPerL,
        'litersPerCm': i.litersPerCm,
        'dipChart':
            i.dipChart.map((p) => {'cm': p.cm, 'liters': p.liters}).toList(),
        'defaultContainerSize': i.defaultContainerSize,
        'minStock': i.minStock,
        'systemStock': i.systemStock,
        'batchNo': i.batchNo,
        if (i.expiryDate != null)
          'expiryDate': Timestamp.fromDate(i.expiryDate!),
        if (i.lastCountedAt != null)
          'lastCountedAt': Timestamp.fromDate(i.lastCountedAt!),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  BulkItem _bulkItemFromMap(Map<String, dynamic> m) => BulkItem(
        id: m['id']?.toString() ?? '',
        code: m['code']?.toString() ?? '',
        name: m['name']?.toString() ?? '',
        tankOrBayCode: m['tankOrBayCode']?.toString() ?? '',
        containerType: BulkContainerType.values.firstWhere(
          (e) => e.name == m['containerType'],
          orElse: () => BulkContainerType.tank,
        ),
        locationId: m['locationId']?.toString() ?? '',
        unit: m['unit']?.toString() ?? 'L',
        capacity: (m['capacity'] as num?)?.toDouble() ?? 1,
        densityKgPerL: (m['densityKgPerL'] as num?)?.toDouble() ?? 1,
        litersPerCm: (m['litersPerCm'] as num?)?.toDouble() ?? 0,
        dipChart: ((m['dipChart'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(
              (p) => DipPoint(
                cm: (p['cm'] as num?)?.toDouble() ?? 0,
                liters: (p['liters'] as num?)?.toDouble() ?? 0,
              ),
            )
            .toList(),
        defaultContainerSize:
            (m['defaultContainerSize'] as num?)?.toDouble() ?? 0,
        minStock: (m['minStock'] as num?)?.toDouble() ?? 0,
        systemStock: (m['systemStock'] as num?)?.toDouble() ?? 0,
        batchNo: m['batchNo']?.toString() ?? '',
        expiryDate: _toDate(m['expiryDate']),
        lastCountedAt: _toDate(m['lastCountedAt']),
      );

  Map<String, dynamic> _documentToMap(StockDocument d, String uid) => {
        'id': d.id,
        'type': d.type.name,
        'docNumber': d.docNumber,
        'locationId': d.locationId,
        if (d.type == DocumentType.transfer && d.destinationLocationId != null)
          'destinationLocationId': d.destinationLocationId,
        'partyOrLine': d.partyOrLine,
        if (d.invoiceNo != null) 'invoiceNo': d.invoiceNo,
        if (d.vehicleNo != null) 'vehicleNo': d.vehicleNo,
        if (d.type == DocumentType.productionIssue &&
            d.productionBatchNo != null)
          'productionBatchNo': d.productionBatchNo,
        if (d.type == DocumentType.mrn && d.qcStatus != null)
          'qcStatus': d.qcStatus!.name,
        'items': d.items
            .map(
              (e) => {
                'itemId': e.itemId,
                'itemCode': e.itemCode,
                'itemName': e.itemName,
                'module': e.module.name,
                'quantity': e.quantity,
                'unit': e.unit,
                'batchNo': e.batchNo,
                if (e.beforeQty != null) 'beforeQty': e.beforeQty,
                if (e.afterQty != null) 'afterQty': e.afterQty,
              },
            )
            .toList(),
        'notes': d.notes,
        'createdByUid': uid,
        'createdByName': d.createdByName,
        'createdByRole': d.createdByRole.toLowerCase(),
        'createdAt': FieldValue.serverTimestamp(),
      };

  StockDocument _documentFromMap(Map<String, dynamic> m) => StockDocument(
        id: m['id']?.toString() ?? '',
        type: DocumentType.values.firstWhere(
          (e) => e.name == m['type'],
          orElse: () => DocumentType.mrn,
        ),
        docNumber: m['docNumber']?.toString() ?? '',
        locationId: m['locationId']?.toString() ?? '',
        destinationLocationId: m['destinationLocationId']?.toString(),
        partyOrLine: m['partyOrLine']?.toString() ?? '',
        invoiceNo: m['invoiceNo']?.toString(),
        vehicleNo: m['vehicleNo']?.toString(),
        productionBatchNo: m['productionBatchNo']?.toString(),
        qcStatus: m['qcStatus'] == null
            ? null
            : MrnQcStatus.values.firstWhere(
                (e) => e.name == m['qcStatus'],
                orElse: () => MrnQcStatus.accepted,
              ),
        items: ((m['items'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(
              (e) => DocumentLineItem(
                itemId: e['itemId']?.toString() ?? '',
                itemCode: e['itemCode']?.toString() ?? '',
                itemName: e['itemName']?.toString() ?? '',
                module: StockModule.values.firstWhere(
                  (mod) => mod.name == e['module'],
                  orElse: () => StockModule.rawMaterial,
                ),
                quantity: (e['quantity'] as num?)?.toDouble() ?? 0,
                unit: e['unit']?.toString() ?? '',
                batchNo: e['batchNo']?.toString() ?? '',
                beforeQty: (e['beforeQty'] as num?)?.toDouble(),
                afterQty: (e['afterQty'] as num?)?.toDouble(),
              ),
            )
            .toList(),
        notes: m['notes']?.toString() ?? '',
        createdByName: m['createdByName']?.toString() ?? '',
        createdByRole: m['createdByRole']?.toString() ?? '',
        createdAt: _toDate(m['createdAt']) ?? DateTime.now(),
      );

  Map<String, dynamic> _movementToMap(StockMovement mv, String uid) => {
        'id': mv.id,
        'module': mv.module.name,
        'type': mv.type.name,
        'locationId': mv.locationId,
        'itemId': mv.itemId,
        'itemName': mv.itemName,
        'quantity': mv.quantity,
        'unit': mv.unit,
        'partyOrTarget': mv.partyOrTarget,
        'referenceNo': mv.referenceNo,
        'batchNo': mv.batchNo,
        'notes': mv.notes,
        'createdByUid': uid,
        'createdByName': mv.createdByName,
        'createdByRole': mv.createdByRole.toLowerCase(),
        'createdAt': FieldValue.serverTimestamp(),
        if (mv.invoiceNo != null) 'invoiceNo': mv.invoiceNo,
        if (mv.vehicleNo != null) 'vehicleNo': mv.vehicleNo,
        if (mv.type == MovementType.mrn && mv.qcStatus != null)
          'qcStatus': mv.qcStatus!.name,
        if ((mv.type == MovementType.transferIn ||
                mv.type == MovementType.transferOut) &&
            mv.counterpartLocationId != null)
          'counterpartLocationId': mv.counterpartLocationId,
      };

  StockMovement _movementFromMap(Map<String, dynamic> m) => StockMovement(
        id: m['id']?.toString() ?? '',
        module: StockModule.values.firstWhere(
          (e) => e.name == m['module'],
          orElse: () => StockModule.rawMaterial,
        ),
        type: MovementType.values.firstWhere(
          (e) => e.name == m['type'],
          orElse: () => MovementType.mrn,
        ),
        locationId: m['locationId']?.toString() ?? '',
        itemId: m['itemId']?.toString() ?? '',
        itemName: m['itemName']?.toString() ?? '',
        quantity: (m['quantity'] as num?)?.toDouble() ?? 0,
        unit: m['unit']?.toString() ?? '',
        partyOrTarget: m['partyOrTarget']?.toString() ?? '',
        referenceNo: m['referenceNo']?.toString() ?? '',
        batchNo: m['batchNo']?.toString() ?? '',
        notes: m['notes']?.toString() ?? '',
        createdByName: m['createdByName']?.toString() ?? '',
        createdByRole: m['createdByRole']?.toString() ?? '',
        createdAt: _toDate(m['createdAt']) ?? DateTime.now(),
        invoiceNo: m['invoiceNo']?.toString(),
        vehicleNo: m['vehicleNo']?.toString(),
        qcStatus: m['qcStatus'] == null
            ? null
            : MrnQcStatus.values.firstWhere(
                (e) => e.name == m['qcStatus'],
                orElse: () => MrnQcStatus.accepted,
              ),
        counterpartLocationId: m['counterpartLocationId']?.toString(),
      );

  ApprovalRequest _approvalFromMap(Map<String, dynamic> m) => ApprovalRequest(
        id: m['id']?.toString() ?? '',
        module: StockModule.values.firstWhere(
          (e) => e.name == m['module'],
          orElse: () => StockModule.rawMaterial,
        ),
        locationId: m['locationId']?.toString() ?? '',
        itemId: m['itemId']?.toString() ?? '',
        itemName: m['itemName']?.toString() ?? '',
        unit: m['unit']?.toString() ?? '',
        systemQty: (m['systemQty'] as num?)?.toDouble() ?? 0,
        physicalQty: (m['physicalQty'] as num?)?.toDouble() ?? 0,
        calcBreakdown: ((m['calcBreakdown'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        reason: m['reason']?.toString() ?? '',
        requestedByName: m['requestedByName']?.toString() ?? '',
        requestedByRole: m['requestedByRole']?.toString() ?? '',
        requestedAt: _toDate(m['requestedAt']) ?? DateTime.now(),
        status: ApprovalStatus.values.firstWhere(
          (e) => e.name == m['status'],
          orElse: () => ApprovalStatus.pending,
        ),
        reviewedByName: m['reviewedByName']?.toString(),
        reviewedAt: _toDate(m['reviewedAt']),
        reviewNote: m['reviewNote']?.toString(),
      );

  AuditLogEntry _auditLogFromMap(Map<String, dynamic> m) => AuditLogEntry(
        id: m['id']?.toString() ?? '',
        module: StockModule.values.firstWhere(
          (e) => e.name == m['module'],
          orElse: () => StockModule.system,
        ),
        locationId: m['locationId']?.toString() ?? 'all',
        action: m['action']?.toString() ?? '',
        targetName: m['targetName']?.toString() ?? '',
        beforeValue: m['beforeValue']?.toString() ?? '',
        afterValue: m['afterValue']?.toString() ?? '',
        reason: m['reason']?.toString() ?? '',
        userName: m['userName']?.toString() ?? '',
        userRole: m['userRole']?.toString() ?? '',
        timestamp: _toDate(m['timestamp']) ?? DateTime.now(),
      );

  AppUser _userFromMap(Map<String, dynamic> m) => AppUser(
        id: m['uid']?.toString() ?? '',
        name: m['name']?.toString() ?? '',
        email: m['email']?.toString() ?? '',
        password: '',
        role: UserRole.values.firstWhere(
          (e) => e.name == m['role'],
          orElse: () => UserRole.storekeeper,
        ),
        assignedLocationIds: ((m['assignedLocationIds'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
      );

  DateTime? _toDate(dynamic val) {
    if (val is Timestamp) return val.toDate();
    if (val is DateTime) return val;
    return null;
  }
}
