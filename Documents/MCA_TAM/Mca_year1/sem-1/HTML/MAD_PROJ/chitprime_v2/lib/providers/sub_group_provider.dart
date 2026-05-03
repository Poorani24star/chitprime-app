import 'dart:math';
import 'package:flutter/foundation.dart';
import '../services/firestore_service.dart';
import '../models/sub_group_model.dart';

class SubGroupProvider extends ChangeNotifier {
  final FirestoreService _firestore = FirestoreService();

  SubGroupModel? _selectedSubGroup;
  bool _isLoading = false;
  String? _error;

  SubGroupModel? get selectedSubGroup => _selectedSubGroup;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Stream<List<SubGroupModel>> subGroupsStream(String parentGroupId) {
    return _firestore.subGroupsStream(parentGroupId);
  }

  Future<bool> createSubGroup({
    required String parentGroupId,
    required String name,
    required String description,
    required String fundType,
    required double monthlyContribution,
    required int totalMembers,
    required int cycleDuration,
    required int auctionWindowHours,
    required DateTime startDate,
    required String adminUid,
  }) async {
    try {
      setLoading(true);
      _error = null;

      final subGroup = SubGroupModel(
        subGroupId: '',
        parentGroupId: parentGroupId,
        subGroupCode: _generateCode(),
        subGroupName: name,
        description: description,
        adminUid: adminUid,
        fundType: fundType,
        monthlyContribution: monthlyContribution,
        totalMembers: totalMembers,
        currentMembers: 1,
        cycleDuration: cycleDuration,
        currentCycle: 1,
        commissionRate: 0.03,
        gstRate: 0.18,
        status: 'active',
        nextEventDate: startDate,
        auctionWindowHours: auctionWindowHours,
        createdAt: DateTime.now(),
      );

      await _firestore.createSubGroup(subGroup);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to create sub-group';
      notifyListeners();
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<bool> joinSubGroup(String subGroupId, dynamic user) async {
    try {
      setLoading(true);
      _error = null;

      await _firestore.joinSubGroup(subGroupId, user);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to join sub-group';
      notifyListeners();
      return false;
    } finally {
      setLoading(false);
    }
  }

  void selectSubGroup(SubGroupModel subGroup) {
    _selectedSubGroup = subGroup;
    notifyListeners();
  }

  String _generateCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rng = Random();
    return List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
  }
}
