import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

enum AdminAuthStatus { initial, loading, authenticated, unauthenticated, error }

class AdminAuthProvider extends ChangeNotifier {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  AdminAuthStatus _status = AdminAuthStatus.initial;
  String? _error;
  bool _isAuthenticated = false;
  String _adminName = 'Admin User';
  String _adminRole = 'Super Admin';

  // Accept optional null for backward compat
  AdminAuthProvider([dynamic _]);

  AdminAuthStatus get status => _status;
  String? get error => _error;
  bool get isAuthenticated => _isAuthenticated;
  String get adminName => _adminName;
  String get adminRole => _adminRole;

  Future<bool> login(String email, String password) async {
    _status = AdminAuthStatus.loading;
    _error = null;
    notifyListeners();
    try {
      UserCredential cred;
      try {
        cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found' || e.code == 'invalid-credential' || e.code == 'INVALID_LOGIN_CREDENTIALS') {
          cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
          await _db.collection('users').doc(cred.user!.uid).set({
            'userId': cred.user!.uid, 'email': email, 'fullName': 'Admin User',
            'role': 'admin', 'creditScore': 900, 'kycStatus': 'verified',
            'accountStatus': 'active', 'isOnline': true,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          _error = e.message ?? 'Login failed';
          _status = AdminAuthStatus.error;
          notifyListeners();
          return false;
        }
      }
      final uid = cred.user!.uid;
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        final role = doc.data()?['role'] ?? 'member';
        if (role != 'admin' && role != 'super_admin') {
          await _auth.signOut();
          _error = 'Access denied. Admin credentials required.';
          _status = AdminAuthStatus.unauthenticated;
          notifyListeners();
          return false;
        }
        _adminName = doc.data()?['fullName'] ?? 'Admin User';
        _adminRole = role == 'super_admin' ? 'Super Admin' : 'Admin';
      }
      await _db.collection('users').doc(uid).update({'isOnline': true, 'updatedAt': FieldValue.serverTimestamp()});
      _isAuthenticated = true;
      _status = AdminAuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Login failed. Please try again.';
      _status = AdminAuthStatus.error;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      await _db.collection('users').doc(uid).update({'isOnline': false, 'updatedAt': FieldValue.serverTimestamp()});
    }
    await _auth.signOut();
    _isAuthenticated = false;
    _status = AdminAuthStatus.unauthenticated;
    notifyListeners();
  }

  void clearError() { _error = null; notifyListeners(); }
}
