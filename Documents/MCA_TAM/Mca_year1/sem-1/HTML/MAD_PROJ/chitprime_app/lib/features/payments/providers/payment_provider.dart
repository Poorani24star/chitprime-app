import 'package:flutter/foundation.dart';
import '../../../data/models/payment_model.dart';
import '../../../data/repositories/payment_repository.dart';

class PaymentProvider extends ChangeNotifier {
  final PaymentRepository _repo;
  List<ContributionModel> _contributions = [];
  bool _isProcessing = false;
  String? _error;

  PaymentProvider(this._repo);

  List<ContributionModel> get contributions => _contributions;
  bool get isProcessing => _isProcessing;
  String? get error => _error;

  Future<void> loadContributions(String uid) async {
    try {
      _contributions = await _repo.getUserContributions(uid);
      notifyListeners();
    } catch (_) {}
  }

  Future<ContributionModel?> processPayment({
    required String groupId,
    required String userId,
    required double amount,
    required String paymentMethod,
  }) async {
    _isProcessing = true;
    _error = null;
    notifyListeners();
    try {
      // Simulate processing delay
      await Future.delayed(const Duration(milliseconds: 1500));
      final result = await _repo.processPayment(
        groupId: groupId,
        userId: userId,
        amount: amount,
        paymentMethod: paymentMethod,
      );
      await loadContributions(userId);
      _isProcessing = false;
      notifyListeners();
      return result;
    } catch (e) {
      _error = 'Payment failed. Please try again.';
      _isProcessing = false;
      notifyListeners();
      return null;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
