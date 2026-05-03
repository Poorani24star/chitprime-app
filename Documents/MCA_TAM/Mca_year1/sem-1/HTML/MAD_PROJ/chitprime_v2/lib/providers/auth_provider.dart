import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/user_model.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirestoreService _firestore = FirestoreService();

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _error;

  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isAdmin => _currentUser?.role == 'admin';
  String? get error => _error;

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<bool> loginWithEmail(String email, String password) async {
    try {
      setLoading(true);
      _error = null;

      final user = await _authService.signInWithEmail(email, password);
      if (user == null) {
        _error = 'Failed to load user data';
        notifyListeners();
        return false;
      }

      _currentUser = user;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('uid', user.uid);
      notifyListeners();
      return true;
    } on Exception catch (e) {
      _error = _parseError(e.toString());
      notifyListeners();
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<bool> loginAsTestAdmin() async {
    try {
      setLoading(true);
      _error = null;

      final user = await _authService.signInAsTestAdmin();
      _currentUser = user;
      if (user != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('uid', user.uid);
      }
      notifyListeners();
      return true;
    } on Exception catch (e) {
      _error = _parseError(e.toString());
      notifyListeners();
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<bool> loginAsTestMember() async {
    try {
      setLoading(true);
      _error = null;

      final user = await _authService.signInAsTestMember();
      _currentUser = user;
      if (user != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('uid', user.uid);
      }
      notifyListeners();
      return true;
    } on Exception catch (e) {
      _error = _parseError(e.toString());
      notifyListeners();
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<bool> register(String name, String phone, String email,
      String password, String role, String avatarColor) async {
    try {
      setLoading(true);
      _error = null;

      final user = await _authService.signUpWithEmail(
        email,
        password,
        name,
        phone,
        role,
        avatarColor,
      );

      if (user == null) {
        _error = 'Failed to create account';
        notifyListeners();
        return false;
      }

      _currentUser = user;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('uid', user.uid);
      notifyListeners();
      return true;
    } on Exception catch (e) {
      _error = _parseError(e.toString());
      notifyListeners();
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<void> loadCurrentUser(String uid) async {
    try {
      setLoading(true);
      final user = await _firestore.getUser(uid);
      _currentUser = user;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load user';
      notifyListeners();
    } finally {
      setLoading(false);
    }
  }

  Future<void> logout() async {
    try {
      setLoading(true);
      await _authService.signOut();
      _currentUser = null;
      notifyListeners();
    } catch (e) {
      _error = 'Logout failed';
      notifyListeners();
    } finally {
      setLoading(false);
    }
  }

  String _parseError(String error) {
    if (error.contains('user-not-found')) {
      return 'No account found with these credentials';
    } else if (error.contains('wrong-password')) {
      return 'Incorrect password';
    } else if (error.contains('email-already-in-use')) {
      return 'An account with this email already exists';
    } else if (error.contains('weak-password')) {
      return 'Password must be at least 6 characters';
    } else if (error.contains('invalid-email')) {
      return 'Please enter a valid email';
    } else if (error.contains('network')) {
      return 'Network error. Please check your connection';
    }
    return 'An error occurred. Please try again';
  }
}
