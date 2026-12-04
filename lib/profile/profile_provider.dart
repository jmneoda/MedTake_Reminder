import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/safe_notifier.dart';
import '../core/utils/save_helper.dart';

/// The logged-in user's profile: name and photo.
/// Data lives in Firestore at users/{uid}.
/// The photo is a small picture saved as text (field: photoBase64).
class ProfileProvider extends ChangeNotifier with SafeNotifier {
  ProfileProvider() {
    _authSub = _auth.userChanges().listen(_onUserChanged);
  }

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  late final StreamSubscription<User?> _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _docSub;

  String? _uid;
  String _fullName = '';
  String _birthdate = '';
  String _gender = '';
  String _mobileNumber = '';
  String _address = '';
  Uint8List? _photoBytes;
  String? _errorMessage;
  bool _isSaving = false;
  bool _isSyncing = false;

  String get fullName => _fullName;
  String get email => _auth.currentUser?.email ?? '';
  String get birthdate => _birthdate;
  String get gender => _gender;
  String get mobileNumber => _mobileNumber;
  String get address => _address;
  Uint8List? get photoBytes => _photoBytes;
  String? get errorMessage => _errorMessage;
  bool get isSaving => _isSaving;
  bool get isSyncing => _isSyncing;

  /// Name from the account. If there is none, use the part of the email
  /// before the @ so the Full Name field is never empty.
  String _nameFromUser(User? user) {
    final name = (user?.displayName ?? '').trim();
    if (name.isNotEmpty) return name;

    final email = user?.email ?? '';
    return email.contains('@') ? email.split('@').first : '';
  }

  void _onUserChanged(User? user) {
    if (user?.uid == _uid) return; // same user, nothing to reload

    _docSub?.cancel();
    _uid = user?.uid;
    _fullName = _nameFromUser(user);
    _birthdate = '';
    _gender = '';
    _mobileNumber = '';
    _address = '';
    _photoBytes = null;
    _errorMessage = null;
    _isSaving = false;
    _isSyncing = false;
    notifyListeners();

    if (user == null) return;

    _restoreLocalProfile(user.uid);

    _docSub = _db.collection('users').doc(user.uid).snapshots().listen((
      snapshot,
    ) {
      if (user.uid != _uid) return;
      final data = snapshot.data();
      if (data == null) return;

      final name = (data['fullName'] as String?)?.trim() ?? '';
      if (name.isNotEmpty) _fullName = name;
      _birthdate = (data['birthdate'] as String?)?.trim() ?? '';
      _gender = (data['gender'] as String?)?.trim() ?? '';
      _mobileNumber = (data['mobileNumber'] as String?)?.trim() ?? '';
      _address = (data['address'] as String?)?.trim() ?? '';

      final photo = data['photoBase64'] as String?;
      if (photo == null || photo.isEmpty) {
        _photoBytes = null;
      } else {
        try {
          _photoBytes = base64Decode(photo);
        } catch (_) {
          debugPrint('PROFILE PHOTO DECODE ERROR');
        }
      }

      unawaited(
        _saveLocalProfile(
          user.uid,
          fullName: _fullName,
          photoBytes: _photoBytes,
        ),
      );

      notifyListeners();
    }, onError: (Object error) => debugPrint('PROFILE LOAD ERROR: $error'));
  }

  Future<void> _restoreLocalProfile(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    if (uid != _uid) return;

    final name = prefs.getString('profile_${uid}_name')?.trim();
    final photo = prefs.getString('profile_${uid}_photo');

    if (name != null && name.isNotEmpty) _fullName = name;
    if (photo != null && photo.isNotEmpty) {
      try {
        _photoBytes = base64Decode(photo);
      } catch (_) {
        _photoBytes = null;
      }
    } else {
      _photoBytes = null;
    }
    notifyListeners();
  }

  Future<void> _saveLocalProfile(
    String uid, {
    required String fullName,
    required Uint8List? photoBytes,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_${uid}_name', fullName);

    if (photoBytes == null) {
      await prefs.remove('profile_${uid}_photo');
    } else {
      await prefs.setString('profile_${uid}_photo', base64Encode(photoBytes));
    }
  }

  /// Saves locally first, then waits for Firebase to confirm the profile write.
  Future<bool> saveProfile({
    required String fullName,
    required String mobileNumber,
    required String address,
    Uint8List? newPhoto,
    bool removePhoto = false,
  }) async {
    final user = _auth.currentUser;
    if (user == null || _isSaving) return false;

    final name = fullName.trim();
    if (name.isEmpty) {
      _errorMessage = 'Please enter your full name.';
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _isSyncing = false;
    _errorMessage = null;
    _fullName = name;
    _mobileNumber = mobileNumber.trim();
    _address = address.trim();
    if (removePhoto) {
      _photoBytes = null;
    } else if (newPhoto != null) {
      _photoBytes = newPhoto;
    }
    notifyListeners();

    try {
      await _saveLocalProfile(
        user.uid,
        fullName: name,
        photoBytes: _photoBytes,
      );
    } catch (e) {
      debugPrint('PROFILE LOCAL SAVE ERROR: $e');
      _isSaving = false;
      _errorMessage = 'Could not save your profile on this device.';
      notifyListeners();
      return false;
    }

    final data = <String, dynamic>{
      'fullName': name,
      'mobileNumber': _mobileNumber,
      'address': _address,
    };
    if (removePhoto) {
      data['photoBase64'] = '';
    } else if (newPhoto != null) {
      data['photoBase64'] = base64Encode(newPhoto);
    }

    _isSyncing = true;
    notifyListeners();
    return _syncProfile(user, name, data);
  }

  Future<bool> _syncProfile(
    User user,
    String name,
    Map<String, dynamic> data,
  ) async {
    try {
      await _db
          .collection('users')
          .doc(user.uid)
          .set(data, SetOptions(merge: true))
          .timeout(firestoreSaveTimeout);

      try {
        if (user.displayName != name) {
          await user.updateDisplayName(name);
        }
      } catch (e) {
        debugPrint('PROFILE NAME UPDATE ERROR: $e');
      }
      if (user.uid == _uid) {
        _isSaving = false;
        _isSyncing = false;
        _errorMessage = null;
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('PROFILE SAVE ERROR: $e');
      if (user.uid == _uid) {
        _isSaving = false;
        _isSyncing = false;
        _errorMessage =
            'Could not save your profile to your account: '
            '${describeSaveReason(e)}';
        notifyListeners();
      }
      return false;
    }
  }

  @override
  void dispose() {
    _authSub.cancel();
    _docSub?.cancel();
    super.dispose();
  }
}
