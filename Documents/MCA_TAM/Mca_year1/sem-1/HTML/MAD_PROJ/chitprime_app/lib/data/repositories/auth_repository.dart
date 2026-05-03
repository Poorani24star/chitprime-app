import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';

class AuthRepository {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  Future<bool> sendOtp(String phone) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return true;
  }

  Future<UserModel?> verifyOtp(String phone, String otp) async {
    try {
      final email = '${phone.replaceAll(RegExp(r'[^0-9]'), '')}@chitprime.app';
      UserCredential cred;
      try {
        cred = await _auth.signInWithEmailAndPassword(email: email, password: 'chitprime_$phone');
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found' || e.code == 'invalid-credential' || e.code == 'INVALID_LOGIN_CREDENTIALS') {
          cred = await _auth.createUserWithEmailAndPassword(email: email, password: 'chitprime_$phone');
        } else {
          return null;
        }
      }
      final uid = cred.user!.uid;
      final doc = await _db.collection('users').doc(uid).get();
      if (!doc.exists) {
        final user = UserModel(
          userId: uid, phoneNumber: phone, fullName: 'User ${phone.substring(phone.length > 4 ? phone.length - 4 : 0)}',
          creditScore: 650, verificationStatus: 'pending', createdAt: DateTime.now(), updatedAt: DateTime.now(),
        );
        await _db.collection('users').doc(uid).set({...user.toJson(), 'role': 'member', 'isOnline': true, 'fcmToken': '', 'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()});
        _currentUser = user;
      } else {
        _currentUser = UserModel.fromJson({...doc.data()!, 'userId': uid});
        await _db.collection('users').doc(uid).update({'isOnline': true, 'updatedAt': FieldValue.serverTimestamp()});
      }
      return _currentUser;
    } catch (_) {
      return null;
    }
  }

  Future<bool> adminLogin(String email, String password) async {
    try {
      UserCredential cred;
      try {
        cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found' || e.code == 'invalid-credential' || e.code == 'INVALID_LOGIN_CREDENTIALS') {
          cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
          await _db.collection('users').doc(cred.user!.uid).set({'userId': cred.user!.uid, 'email': email, 'phoneNumber': '', 'fullName': 'Admin User', 'role': 'admin', 'creditScore': 900, 'kycStatus': 'verified', 'accountStatus': 'active', 'isOnline': true, 'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()});
          return true;
        }
        return false;
      }
      final uid = cred.user!.uid;
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        final role = doc.data()?['role'] ?? 'member';
        if (role != 'admin' && role != 'super_admin') return false;
        await _db.collection('users').doc(uid).update({'isOnline': true, 'updatedAt': FieldValue.serverTimestamp()});
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<UserModel> register(Map<String, dynamic> data) async {
    final phone = data['phone'] ?? '';
    final email = '${phone.replaceAll(RegExp(r'[^0-9]'), '')}@chitprime.app';
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: 'chitprime_$phone');
    final uid = cred.user!.uid;
    final user = UserModel(
      userId: uid, phoneNumber: phone, fullName: data['fullName'] ?? '',
      email: data['email'], aadhaarNumber: data['aadhaar'], panNumber: data['pan'],
      bankAccount: data['bankAccount'], ifscCode: data['ifsc'], bankName: data['bankName'],
      creditScore: 500, verificationStatus: 'pending', createdAt: DateTime.now(), updatedAt: DateTime.now(),
    );
    await _db.collection('users').doc(uid).set({...user.toJson(), 'role': 'member', 'isOnline': true, 'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()});
    _currentUser = user;
    return user;
  }

  Future<void> logout() async {
    final uid = _auth.currentUser?.uid;
    if (uid != null) {
      await _db.collection('users').doc(uid).update({'isOnline': false, 'updatedAt': FieldValue.serverTimestamp()});
    }
    await _auth.signOut();
    _currentUser = null;
  }

  Future<UserModel> updateProfile(UserModel user) async {
    await _db.collection('users').doc(user.userId).update({...user.toJson(), 'updatedAt': FieldValue.serverTimestamp()});
    _currentUser = user;
    return user;
  }
}
