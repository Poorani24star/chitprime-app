import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../data/models/user_model.dart';

class UserManagementProvider extends ChangeNotifier {
  final _db = FirebaseFirestore.instance;
  List<UserModel> _users = [];
  bool _isLoading = false;
  String? _error;
  String? _successMessage;
  String _search = '';
  String _filter = 'all';

  List<UserModel> get users => _users;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get successMessage => _successMessage;

  List<UserModel> get filteredUsers {
    return _users.where((u) {
      final name = u.fullName.toLowerCase();
      final phone = u.phoneNumber;
      final email = u.email?.toLowerCase() ?? '';
      final matchSearch = _search.isEmpty ||
          name.contains(_search.toLowerCase()) ||
          phone.contains(_search) ||
          email.contains(_search.toLowerCase());
      final matchFilter = _filter == 'all' ||
          (_filter == 'active' && u.isActive) ||
          (_filter == 'inactive' && !u.isActive) ||
          (_filter == 'verified' && u.verificationStatus == 'verified') ||
          (_filter == 'pending' && u.verificationStatus != 'verified');
      return matchSearch && matchFilter;
    }).toList();
  }

  void setSearch(String s) { _search = s; notifyListeners(); }
  void setFilter(String f) { _filter = f; notifyListeners(); }

  Stream<List<UserModel>> allUsersStream() => _db
      .collection('users')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) {
            final data = Map<String, dynamic>.from(d.data());
            data['userId'] = d.id;
            return UserModel.fromJson(data);
          }).toList());

  Future<void> loadUsers() async {
    _isLoading = true; notifyListeners();
    try {
      final snap = await _db.collection('users').orderBy('createdAt', descending: true).get();
      _users = snap.docs.map((d) {
        final data = Map<String, dynamic>.from(d.data());
        data['userId'] = d.id;
        return UserModel.fromJson(data);
      }).toList();
    } catch (_) { _error = 'Failed to load users'; }
    finally { _isLoading = false; notifyListeners(); }
  }

  void updateFromStream(List<UserModel> users) {
    _users = users;
    notifyListeners();
  }

  Future<void> suspendUser(String uid) async {
    try {
      await _db.collection('users').doc(uid).update({'accountStatus': 'suspended', 'isActive': false, 'updatedAt': FieldValue.serverTimestamp()});
      await _db.collection('notifications').add({
        'toUid': uid, 'fromUid': 'admin', 'type': 'system',
        'title': '🚫 Account Suspended',
        'message': 'Your account has been suspended. Contact support for assistance.',
        'isRead': false, 'relatedId': '', 'actionRoute': '/profile',
        'createdAt': FieldValue.serverTimestamp(),
      });
      _successMessage = 'User suspended and notified.';
      await loadUsers();
    } catch (_) { _error = 'Failed to suspend user'; }
    notifyListeners();
  }

  Future<void> activateUser(String uid) async {
    try {
      await _db.collection('users').doc(uid).update({'accountStatus': 'active', 'isActive': true, 'updatedAt': FieldValue.serverTimestamp()});
      await _db.collection('notifications').add({
        'toUid': uid, 'fromUid': 'admin', 'type': 'system',
        'title': '✅ Account Activated',
        'message': 'Your account has been reactivated. Welcome back!',
        'isRead': false, 'relatedId': '', 'actionRoute': '/profile',
        'createdAt': FieldValue.serverTimestamp(),
      });
      _successMessage = 'User activated and notified.';
      await loadUsers();
    } catch (_) { _error = 'Failed to activate user'; }
    notifyListeners();
  }

  Future<void> toggleUserStatus(String uid, bool isActive) async {
    if (isActive) await suspendUser(uid); else await activateUser(uid);
  }

  Future<void> verifyKyc(String uid) async {
    try {
      await _db.collection('users').doc(uid).update({'kycStatus': 'verified', 'verificationStatus': 'verified', 'updatedAt': FieldValue.serverTimestamp()});
      await _db.collection('notifications').add({
        'toUid': uid, 'fromUid': 'admin', 'type': 'system',
        'title': '✅ KYC Verified!',
        'message': 'Your KYC documents have been verified. You now have full access to CHITPRIME.',
        'isRead': false, 'relatedId': '', 'actionRoute': '/profile',
        'createdAt': FieldValue.serverTimestamp(),
      });
      _successMessage = 'KYC verified. User notified.';
      await loadUsers();
    } catch (_) { _error = 'Failed to verify KYC'; }
    notifyListeners();
  }

  Future<void> verifyUser(String uid) => verifyKyc(uid);

  void clearMessages() { _error = null; _successMessage = null; notifyListeners(); }
}
