import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/utils/safe_notifier.dart';
import '../core/utils/save_helper.dart';
import 'medicine_model.dart';

/// The inventory. Data lives in Firestore at users/{uid}/medicines.
/// Displayed quantities exclude doses reserved by pending alarms.
/// Every save waits for Firestore, but gives up after 10 seconds with a
/// clear message, so the screen never loads forever.
class MedicineProvider extends ChangeNotifier with SafeNotifier {
  MedicineProvider() {
    _authSub = _auth.userChanges().listen(_onUserChanged);
  }

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  late final StreamSubscription<User?> _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _medicineSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _pendingDoseSub;

  String? _uid;
  List<Medicine> _medicines = const [];
  Map<String, int> _pendingDoseCounts = const {};
  bool _isLoading = true;
  String? _errorMessage;

  List<Medicine> get medicines => List.unmodifiable([
    for (final medicine in _medicines)
      medicine.copyWith(quantity: _availableQuantity(medicine)),
  ]);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Medicines that are expired or have 30 days or less left,
  /// the closest first. Used by the Home screen.
  List<Medicine> get expiringSoon {
    final list = _medicines.where((m) => m.isExpiringSoon).toList()
      ..sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
    return list;
  }

  CollectionReference<Map<String, dynamic>>? get _medicinesRef => _uid == null
      ? null
      : _db.collection('users').doc(_uid).collection('medicines');

  // ---------------------------------------------------------------- Loading
  void _onUserChanged(User? user) {
    if (user?.uid == _uid) return; // same user, nothing to reload

    _medicineSub?.cancel();
    _pendingDoseSub?.cancel();
    _uid = user?.uid;
    _medicines = const [];
    _pendingDoseCounts = const {};
    _errorMessage = null;

    if (user == null) {
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    _medicineSub = _medicinesRef!.snapshots().listen(
      _onSnapshot,
      onError: (Object error) {
        debugPrint('MEDICINE LOAD ERROR: $error');
        _isLoading = false;
        _errorMessage = 'Could not load your medicines.';
        notifyListeners();
      },
    );
    _pendingDoseSub = _db
        .collection('users')
        .doc(user.uid)
        .collection('doses')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .listen(
          _onPendingDoses,
          onError: (Object error) {
            debugPrint('MEDICINE DOSE LOAD ERROR: $error');
            _errorMessage = 'Could not load scheduled medicine quantities.';
            notifyListeners();
          },
        );
  }

  void _onSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final list = <Medicine>[];
    for (final doc in snapshot.docs) {
      try {
        list.add(Medicine.fromMap(doc.id, doc.data()));
      } catch (e) {
        debugPrint('MEDICINE SKIPPED (${doc.id}): $e');
      }
    }
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    _medicines = list;
    _isLoading = false;
    notifyListeners();
  }

  void _onPendingDoses(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final counts = <String, int>{};
    for (final doc in snapshot.docs) {
      final medicineId = doc.data()['medicineId'];
      if (medicineId is String && medicineId.isNotEmpty) {
        counts.update(
          medicineId,
          (previous) => previous + 1,
          ifAbsent: () => 1,
        );
      }
    }

    _pendingDoseCounts = counts;
    notifyListeners();
  }

  int _availableQuantity(Medicine medicine) {
    final available =
        medicine.quantity - (_pendingDoseCounts[medicine.id] ?? 0);
    return available > 0 ? available : 0;
  }

  // ------------------------------------------------------------------- Add
  Future<bool> addMedicine({
    required String name,
    required String brand,
    required String type,
    required int mg,
    required int quantity,
    required DateTime expiryDate,
  }) async {
    final ref = _medicinesRef;
    final uid = _uid;
    if (ref == null) {
      _errorMessage = 'Your session has ended. Please sign in again.';
      notifyListeners();
      return false;
    }
    _errorMessage = null;
    notifyListeners();

    final medicineRef = ref.doc();
    final medicine = Medicine(
      id: medicineRef.id,
      name: name.trim(),
      brand: brand.trim(),
      type: type,
      mg: mg,
      quantity: quantity,
      expiryDate: expiryDate,
      createdAt: DateTime.now(),
    );

    try {
      await medicineRef.set({
        ...medicine.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(firestoreSaveTimeout);
    } catch (error) {
      _onWriteError(error);
      return false;
    }

    if (_uid == uid) {
      _medicines = [
        ..._medicines.where((item) => item.id != medicine.id),
        medicine,
      ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      notifyListeners();
    }
    return true;
  }

  // ----------------------------------------------------------------- Update
  Future<bool> updateMedicine(Medicine medicine) async {
    final ref = _medicinesRef;
    final uid = _uid;
    if (ref == null) {
      _errorMessage = 'Your session has ended. Please sign in again.';
      notifyListeners();
      return false;
    }
    _errorMessage = null;
    notifyListeners();

    final storedMedicine = medicine.copyWith(
      quantity: medicine.quantity + (_pendingDoseCounts[medicine.id] ?? 0),
    );
    try {
      await ref
          .doc(medicine.id)
          .update(storedMedicine.toMap())
          .timeout(firestoreSaveTimeout);
    } catch (error) {
      _onWriteError(error);
      return false;
    }

    if (_uid == uid) {
      _medicines = [
        for (final item in _medicines)
          if (item.id == medicine.id) storedMedicine else item,
      ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      notifyListeners();
    }
    return true;
  }

  // ----------------------------------------------------------------- Delete
  /// Deletes the medicine and all alarms that use it.
  /// The alarms go first, so a failure never leaves alarms without a medicine.
  Future<bool> deleteMedicine(Medicine medicine) async {
    final ref = _medicinesRef;
    if (ref == null) {
      _errorMessage = 'Your session has ended. Please sign in again.';
      notifyListeners();
      return false;
    }
    _errorMessage = null;
    notifyListeners();

    try {
      await _deleteAlarmsOf(medicine.id);
      await ref.doc(medicine.id).delete().timeout(firestoreSaveTimeout);
      return true;
    } catch (error) {
      _onWriteError(error);
      return false;
    }
  }

  /// Removes the alarms of this medicine, and their doses that are still
  /// pending. Doses already taken or missed stay for the history.
  Future<void> _deleteAlarmsOf(String medicineId) async {
    final uid = _uid;
    if (uid == null) return;

    final userDoc = _db.collection('users').doc(uid);

    final alarms = await userDoc
        .collection('alarms')
        .where('medicineId', isEqualTo: medicineId)
        .get()
        .timeout(firestoreSaveTimeout);
    final pending = await userDoc
        .collection('doses')
        .where('medicineId', isEqualTo: medicineId)
        .where('status', isEqualTo: 'pending')
        .get()
        .timeout(firestoreSaveTimeout);

    final refs = [
      ...alarms.docs.map((d) => d.reference),
      ...pending.docs.map((d) => d.reference),
    ];
    if (refs.isEmpty) return;

    final batch = _db.batch();
    for (final ref in refs) {
      batch.delete(ref);
    }
    await batch.commit().timeout(firestoreSaveTimeout);
  }

  void _onWriteError(Object error) {
    debugPrint('MEDICINE SAVE ERROR: $error');
    _errorMessage = describeSaveError(error);
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub.cancel();
    _medicineSub?.cancel();
    _pendingDoseSub?.cancel();
    super.dispose();
  }
}