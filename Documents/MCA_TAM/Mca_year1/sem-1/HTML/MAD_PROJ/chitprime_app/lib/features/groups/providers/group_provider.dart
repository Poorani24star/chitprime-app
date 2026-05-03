import 'package:flutter/foundation.dart';
import '../../../data/models/group_model.dart';
import '../../../data/repositories/group_repository.dart';

class GroupProvider extends ChangeNotifier {
  final GroupRepository _repo;
  List<GroupModel> _myGroups = [];
  List<GroupModel> _discoverGroups = [];
  GroupModel? _selectedGroup;
  List<MemberModel> _members = [];
  bool _isLoading = false;
  String? _error;
  String? _successMessage;

  GroupProvider(this._repo);

  List<GroupModel> get myGroups => _myGroups;
  List<GroupModel> get discoverGroups => _discoverGroups;
  GroupModel? get selectedGroup => _selectedGroup;
  List<MemberModel> get members => _members;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get successMessage => _successMessage;

  // Real-time streams
  Stream<List<GroupModel>> myGroupsStream() => _repo.myGroupsStream();
  Stream<List<GroupModel>> allGroupsStream() => _repo.allGroupsStream();
  Stream<List<GroupModel>> adminAllGroupsStream() => _repo.adminAllGroupsStream();
  Stream<List<MemberModel>> membersStream(String groupId) => _repo.membersStream(groupId);

  Future<void> loadMyGroups(String uid) async {
    _isLoading = true; _error = null; notifyListeners();
    try { _myGroups = await _repo.getMyGroups(); }
    catch (_) { _error = 'Failed to load groups'; }
    finally { _isLoading = false; notifyListeners(); }
  }

  Future<void> loadDiscoverGroups() async {
    _isLoading = true; notifyListeners();
    try {
      final all = await _repo.getDiscoverGroups();
      final myIds = _myGroups.map((g) => g.groupId).toSet();
      _discoverGroups = all.where((g) => !myIds.contains(g.groupId)).toList();
    } catch (_) { _error = 'Failed to load groups'; }
    finally { _isLoading = false; notifyListeners(); }
  }

  Future<void> loadGroupDetail(String groupId) async {
    _isLoading = true; notifyListeners();
    try {
      _selectedGroup = await _repo.getGroupById(groupId);
      _members = await _repo.getGroupMembers(groupId);
    } catch (_) { _error = 'Failed to load group details'; }
    finally { _isLoading = false; notifyListeners(); }
  }

  // ── CREATE ─────────────────────────────────────────────────────────────────

  Future<String> createGroup(Map<String, dynamic> data) async {
    _isLoading = true; _error = null; notifyListeners();
    try {
      final id = await _repo.createGroup(data);
      _successMessage = 'Group created! Code shared with all members.';
      await loadMyGroups('');
      return id;
    } catch (e) { _error = 'Failed to create group: $e'; return ''; }
    finally { _isLoading = false; notifyListeners(); }
  }

  // ── EDIT ───────────────────────────────────────────────────────────────────

  Future<bool> editGroup(String groupId, Map<String, dynamic> updates) async {
    _isLoading = true; _error = null; notifyListeners();
    try {
      await _repo.editGroup(groupId, updates);
      _successMessage = 'Group updated successfully!';
      if (_selectedGroup?.groupId == groupId) {
        _selectedGroup = await _repo.getGroupById(groupId);
      }
      _isLoading = false; notifyListeners();
      return true;
    } catch (e) { _error = 'Failed to update group'; _isLoading = false; notifyListeners(); return false; }
  }

  // ── DELETE ─────────────────────────────────────────────────────────────────

  Future<bool> deleteGroup(String groupId) async {
    _isLoading = true; _error = null; notifyListeners();
    try {
      await _repo.deleteGroup(groupId);
      _myGroups.removeWhere((g) => g.groupId == groupId);
      _successMessage = 'Group deleted. All members notified.';
      _isLoading = false; notifyListeners();
      return true;
    } catch (e) { _error = 'Failed to delete group'; _isLoading = false; notifyListeners(); return false; }
  }

  // ── JOIN BY CODE ───────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> joinGroupByCode(String code) async {
    _isLoading = true; _error = null; notifyListeners();
    try {
      final result = await _repo.joinGroupByCode(code);
      if (result['success'] == true) {
        _successMessage = result['message'];
        await loadMyGroups('');
      } else {
        _error = result['message'];
      }
      _isLoading = false; notifyListeners();
      return result;
    } catch (e) {
      _error = 'Failed to join group';
      _isLoading = false; notifyListeners();
      return {'success': false, 'message': 'Failed to join group'};
    }
  }

  // ── JOIN BY ID ─────────────────────────────────────────────────────────────

  Future<bool> joinGroup(String groupId, String userId) async {
    _isLoading = true; _error = null; notifyListeners();
    try {
      final result = await _repo.joinGroup(groupId, userId);
      if (result) await loadMyGroups(userId);
      _isLoading = false; notifyListeners();
      return result;
    } catch (_) { _error = 'Failed to join group'; _isLoading = false; notifyListeners(); return false; }
  }

  // ── REMOVE MEMBER ──────────────────────────────────────────────────────────

  Future<void> removeMember(String groupId, String memberId) async {
    try {
      await _repo.removeMember(groupId, memberId);
      _members.removeWhere((m) => m.uid == memberId);
      _successMessage = 'Member removed and notified.';
      notifyListeners();
    } catch (_) { _error = 'Failed to remove member'; notifyListeners(); }
  }

  // ── SUSPEND / ACTIVATE ─────────────────────────────────────────────────────

  Future<void> suspendGroup(String groupId) async {
    try {
      await _repo.suspendGroup(groupId);
      _successMessage = 'Group suspended. Members notified.';
      notifyListeners();
    } catch (_) { _error = 'Failed to suspend group'; notifyListeners(); }
  }

  Future<void> activateGroup(String groupId) async {
    try {
      await _repo.activateGroup(groupId);
      _successMessage = 'Group activated.';
      notifyListeners();
    } catch (_) { _error = 'Failed to activate group'; notifyListeners(); }
  }

  // ── AUCTION ────────────────────────────────────────────────────────────────

  Future<String> startAuction(String groupId) async {
    _isLoading = true; notifyListeners();
    try {
      final id = await _repo.startAuction(groupId);
      _successMessage = 'Auction started! All members notified.';
      _isLoading = false; notifyListeners();
      return id;
    } catch (_) { _error = 'Failed to start auction'; _isLoading = false; notifyListeners(); return ''; }
  }

  Future<void> stopAuction(String auctionId) async {
    _isLoading = true; notifyListeners();
    try {
      await _repo.stopAuction(auctionId);
      _successMessage = 'Auction closed. Winner notified.';
    } catch (_) { _error = 'Failed to stop auction'; }
    finally { _isLoading = false; notifyListeners(); }
  }

  // ── PAYMENT STATUS ─────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getPaymentStatus(String groupId) async {
    return _repo.getGroupPaymentStatus(groupId);
  }

  void clearMessages() { _error = null; _successMessage = null; notifyListeners(); }
  void clearError() { _error = null; notifyListeners(); }
}
