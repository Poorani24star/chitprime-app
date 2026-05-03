import 'dart:math';
import 'package:flutter/foundation.dart';
import '../services/firestore_service.dart';
import '../models/group_model.dart';

class GroupProvider extends ChangeNotifier {
  final FirestoreService _firestore = FirestoreService();

  List<GroupModel> _groups = [];
  GroupModel? _selectedGroup;
  bool _isLoading = false;
  String? _error;

  List<GroupModel> get groups => _groups;
  GroupModel? get selectedGroup => _selectedGroup;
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

  Stream<List<GroupModel>> myGroupsStream(String uid) {
    return _firestore.myGroupsStream(uid);
  }

  Stream<List<GroupModel>> adminGroupsStream(String adminUid) {
    return _firestore.adminGroupsStream(adminUid);
  }

  Future<bool> createGroup(
    String name,
    String description,
    String adminUid,
    String adminName, {
    required double entryAmount,
    required int maxMembers,
    int coverGradientIndex = 0,
    String schedule = 'monthly',
  }) async {
    try {
      setLoading(true);
      _error = null;

      final group = GroupModel(
        groupId: '',
        groupCode: _generateCode(),
        groupName: name,
        description: description,
        adminUid: adminUid,
        adminName: adminName,
        memberCount: 1,
        subGroupCount: 0,
        coverGradientIndex: coverGradientIndex,
        isActive: true,
        createdAt: DateTime.now(),
        entryAmount: entryAmount,
        maxMembers: maxMembers,
        schedule: schedule,
      );

      await _firestore.createGroup(group, adminUid);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to create group';
      notifyListeners();
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<bool> joinGroupByCode(String code, dynamic user) async {
    try {
      setLoading(true);
      _error = null;

      final group = await _firestore.getGroupByCode(code);
      if (group == null) {
        _error = 'Group not found';
        notifyListeners();
        return false;
      }
      if (!group.isActive) {
        _error = 'This group is not accepting members right now';
        notifyListeners();
        return false;
      }
      if (group.isFull) {
        _error = 'This group is already full';
        notifyListeners();
        return false;
      }

      await _firestore.joinGroup(group.groupId, user);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to join group';
      notifyListeners();
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<void> leaveGroup(String groupId, String uid) async {
    try {
      await _firestore.leaveGroup(groupId, uid);
      notifyListeners();
    } catch (e) {
      _error = 'Failed to leave group';
      notifyListeners();
    }
  }

  Future<bool> updateGroup(
      String groupId, String name, String description) async {
    try {
      setLoading(true);
      _error = null;
      await _firestore.updateGroup(groupId, {
        'groupName': name,
        'description': description,
      });
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to update group';
      notifyListeners();
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<bool> deleteGroup(String groupId) async {
    try {
      setLoading(true);
      _error = null;
      await _firestore.deleteGroup(groupId);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to delete group';
      notifyListeners();
      return false;
    } finally {
      setLoading(false);
    }
  }

  Future<bool> removeMember(String groupId, String uid) async {
    try {
      await _firestore.removeMemberFromGroup(groupId, uid);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to remove member';
      notifyListeners();
      return false;
    }
  }

  void selectGroup(GroupModel group) {
    _selectedGroup = group;
    notifyListeners();
  }

  void cacheGroups(List<GroupModel> groups) {
    _groups = groups;
    // No notifyListeners needed — this is just a cache update
  }

  String _generateCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rng = Random();
    return List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
  }
}
