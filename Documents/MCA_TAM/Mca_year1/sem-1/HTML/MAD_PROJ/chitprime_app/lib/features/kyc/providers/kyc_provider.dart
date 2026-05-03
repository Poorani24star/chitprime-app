import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class KycProvider extends ChangeNotifier {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  bool _isLoading = false;
  bool _isSubmitted = false;
  String _kycStatus = 'pending';
  String? _error;

  bool get isLoading => _isLoading;
  bool get isSubmitted => _isSubmitted;
  String get kycStatus => _kycStatus;
  String? get error => _error;

  Future<void> loadKycStatus() async {
    final uid = _auth.currentUser?.uid ?? '';
    if (uid.isEmpty) return;
    try {
      final doc = await _db.collection('users').doc(uid).get();
      _kycStatus = doc.data()?['kycStatus'] ?? 'pending';
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> submitKyc({
    required String aadhaarNumber,
    required String panNumber,
    required String bankAccount,
    required String ifscCode,
    required String bankName,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final uid = _auth.currentUser?.uid ?? '';
      await _db.collection('users').doc(uid).update({
        'aadhaarLast4': aadhaarNumber.length >= 4 ? aadhaarNumber.substring(aadhaarNumber.length - 4) : aadhaarNumber,
        'panMasked': panNumber.length >= 4 ? '${panNumber.substring(0, 2)}****${panNumber.substring(panNumber.length - 2)}' : panNumber,
        'bankMasked': bankAccount.length >= 4 ? 'XXXX${bankAccount.substring(bankAccount.length - 4)}' : bankAccount,
        'ifsc': ifscCode,
        'bankName': bankName,
        'kycStatus': 'under_review',
        'kycSubmittedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      // Also store full KYC doc (encrypted in real app)
      await _db.collection('kyc_submissions').doc(uid).set({
        'uid': uid,
        'aadhaarNumber': aadhaarNumber,
        'panNumber': panNumber,
        'bankAccount': bankAccount,
        'ifscCode': ifscCode,
        'bankName': bankName,
        'status': 'under_review',
        'submittedAt': FieldValue.serverTimestamp(),
      });
      _kycStatus = 'under_review';
      _isSubmitted = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'KYC submission failed. Please try again.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void clearError() { _error = null; notifyListeners(); }
}
