import 'package:flutter/foundation.dart';
import '../../../data/models/group_model.dart';
import '../../../data/repositories/group_repository.dart';

class GroupManagementProvider extends ChangeNotifier {
  final _repo = GroupRepository();
  List<GroupModel> _groups = [];
  bool _isLoading = false;
  String? _error;
  String? _successMessage;
  String _filter = 'all';

  List<GroupModel> get groups => _groups;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get successMessage => _successMessage;
  String get filter => _filter;

  List<GroupModel> get filteredGroups {
    if (_filter == 'all') return _groups;
    return _groups.where((g) => g.status == _filter).toList();
  }

  void setFilter(String f) { _filter = f; notifyListeners(); }

  Stream<List<GroupModel>> allGroupsStream() => _repo.adminAllGroupsStream();

  Future<void> loadGroups() async {
    _isLoading = true; notifyListeners();
    try {
      final snap = await _repo.getDiscoverGroups();
      _groups = snap;
    } catch (_) { _error = 'Failed to load groups'; }
    finally { _isLoading = false; notifyListeners(); }
  }

  void updateFromStream(List<GroupModel> groups) {
    _groups = groups;
    notifyListeners();
  }

  Future<String> createGroup(Map<String, dynamic> data) async {
    _isLoading = true; _error = null; notifyListeners();
    try {
      final id = await _repo.createGroup(data);
      _successMessage = 'Group created! Code sent to all members.';
      await loadGroups();
      return id;
    } catch (e) { _error = 'Failed to create group'; return ''; }
    finally { _isLoading = false; notifyListeners(); }
  }

  Future<bool> editGroup(String groupId, Map<String, dynamic> updates) async {
    try {
      await _repo.editGroup(groupId, updates);
      _successMessage = 'Group updated successfully!';
      await loadGroups();
      notifyListeners();
      return true;
    } catch (_) { _error = 'Failed to update group'; notifyListeners(); return false; }
  }

  Future<bool> deleteGroup(String groupId) async {
    try {
      await _repo.deleteGroup(groupId);
      _groups.removeWhere((g) => g.groupId == groupId);
      _successMessage = 'Group deleted. Members notified.';
      notifyListeners();
      return true;
    } catch (_) { _error = 'Failed to delete group'; notifyListeners(); return false; }
  }

  Future<void> suspendGroup(String groupId) async {
    try {
      await _repo.suspendGroup(groupId);
      _successMessage = 'Group suspended. Members notified.';
      await loadGroups();
      notifyListeners();
    } catch (_) { _error = 'Failed to suspend group'; notifyListeners(); }
  }

  Future<void> reactivateGroup(String groupId) async {
    try {
      await _repo.activateGroup(groupId);
      _successMessage = 'Group reactivated.';
      await loadGroups();
      notifyListeners();
    } catch (_) { _error = 'Failed to activate group'; notifyListeners(); }
  }

  Future<String> startAuction(String groupId) async {
    try {
      final id = await _repo.startAuction(groupId);
      _successMessage = 'Auction started! All members notified.';
      notifyListeners();
      return id;
    } catch (_) { _error = 'Failed to start auction'; notifyListeners(); return ''; }
  }

  Future<void> stopAuction(String auctionId) async {
    try {
      await _repo.stopAuction(auctionId);
      _successMessage = 'Auction closed. Winner announced.';
      notifyListeners();
    } catch (_) { _error = 'Failed to stop auction'; notifyListeners(); }
  }

  Future<Map<String, dynamic>> getPaymentStatus(String groupId) async {
    return _repo.getGroupPaymentStatus(groupId);
  }

  void clearMessages() { _error = null; _successMessage = null; notifyListeners(); }
}
