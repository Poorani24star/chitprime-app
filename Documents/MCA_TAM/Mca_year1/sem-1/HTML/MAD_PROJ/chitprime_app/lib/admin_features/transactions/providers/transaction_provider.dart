import 'package:flutter/foundation.dart';
import '../../../data/models/payment_model.dart';
import '../../../data/repositories/payment_repository.dart';

class TransactionProvider extends ChangeNotifier {
  final PaymentRepository _repo;
  List<ContributionModel> _transactions = [];
  bool isLoading = false;
  String _filterType = 'all';
  String _filterStatus = 'all';

  TransactionProvider(this._repo);

  List<ContributionModel> get filteredTransactions {
    return _transactions.where((t) {
      final matchesType = _filterType == 'all' || t.paymentMethod == _filterType;
      final matchesStatus = _filterStatus == 'all' || t.status == _filterStatus;
      return matchesType && matchesStatus;
    }).toList();
  }

  List<ContributionModel> get allTransactions => _transactions;

  void setTypeFilter(String type) { _filterType = type; notifyListeners(); }
  void setStatusFilter(String status) { _filterStatus = status; notifyListeners(); }

  Future<void> loadTransactions() async {
    isLoading = true;
    notifyListeners();
    try {
      _transactions = await _repo.getAllTransactions();
    } catch (_) {}
    isLoading = false;
    notifyListeners();
  }

  void updateFromStream(List<ContributionModel> txns) {
    _transactions = txns;
    notifyListeners();
  }
}
