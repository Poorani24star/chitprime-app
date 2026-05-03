import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import 'firestore_service.dart';
import '../config/app_constants.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _firestore = FirestoreService();

  Future<UserModel?> signUpWithEmail(
    String email,
    String password,
    String name,
    String phone,
    String role,
    String avatarColor,
  ) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = cred.user?.uid;
      if (uid == null) throw FirebaseAuthException(code: 'no-uid');

      // Extract initials from name
      final parts = name.split(' ');
      final initials = (parts.isNotEmpty
              ? parts.take(2).map((p) => p.isNotEmpty ? p[0] : '').join()
              : name.substring(0, 2))
          .toUpperCase();

      final user = UserModel(
        uid: uid,
        name: name,
        email: email,
        phone: phone,
        role: role,
        avatarColor: avatarColor,
        avatarInitials: initials,
        creditScore: AppConstants.creditScoreDefault,
        fcmToken: '',
        isOnline: true,
        lastSeen: DateTime.now(),
        joinedAt: DateTime.now(),
        totalGroupsJoined: 0,
      );

      await _firestore.createUser(user);
      return user;
    } on FirebaseAuthException {
      rethrow;
    }
  }

  Future<UserModel?> signInWithEmail(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = cred.user?.uid;
      if (uid == null) throw FirebaseAuthException(code: 'no-uid');

      return await _firestore.getUser(uid);
    } on FirebaseAuthException {
      rethrow;
    }
  }

  Future<UserModel?> signInAsTestAdmin() async {
    try {
      UserCredential cred;
      try {
        cred = await _auth.signInWithEmailAndPassword(
          email: AppConstants.testAdminEmail,
          password: AppConstants.testAdminPassword,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
          cred = await _auth.createUserWithEmailAndPassword(
            email: AppConstants.testAdminEmail,
            password: AppConstants.testAdminPassword,
          );
        } else {
          rethrow;
        }
      }

      final uid = cred.user!.uid;
      var user = await _firestore.getUser(uid);
      if (user == null) {
        user = UserModel(
          uid: uid,
          name: 'Test Admin',
          email: AppConstants.testAdminEmail,
          phone: '+919999999999',
          role: 'admin',
          avatarColor: '#F59E0B',
          avatarInitials: 'TA',
          creditScore: 950,
          fcmToken: '',
          isOnline: true,
          lastSeen: DateTime.now(),
          joinedAt: DateTime.now(),
          totalGroupsJoined: 0,
        );
        await _firestore.createUser(user);
      }
      return user;
    } catch (e) {
      rethrow;
    }
  }

  Future<UserModel?> signInAsTestMember() async {
    try {
      UserCredential cred;
      try {
        cred = await _auth.signInWithEmailAndPassword(
          email: AppConstants.testMemberEmail,
          password: AppConstants.testMemberPassword,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
          cred = await _auth.createUserWithEmailAndPassword(
            email: AppConstants.testMemberEmail,
            password: AppConstants.testMemberPassword,
          );
        } else {
          rethrow;
        }
      }

      final uid = cred.user!.uid;
      var user = await _firestore.getUser(uid);
      if (user == null) {
        user = UserModel(
          uid: uid,
          name: 'Test Member',
          email: AppConstants.testMemberEmail,
          phone: '+919999999998',
          role: 'member',
          avatarColor: '#3B82F6',
          avatarInitials: 'TM',
          creditScore: 750,
          fcmToken: '',
          isOnline: true,
          lastSeen: DateTime.now(),
          joinedAt: DateTime.now(),
          totalGroupsJoined: 0,
        );
        await _firestore.createUser(user);
      }
      return user;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> signOut() => _auth.signOut();

  Future<void> sendPasswordResetEmail(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  String? getCurrentUid() => _auth.currentUser?.uid;

  bool isSignedIn() => _auth.currentUser != null;
}
