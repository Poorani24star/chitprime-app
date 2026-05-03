import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/group_model.dart';

class GroupRepository {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  String get _uid => _auth.currentUser?.uid ?? '';

  // ── STREAMS ────────────────────────────────────────────────────────────────

  /// All active groups — used by Discover tab (members see admin-created groups)
  Stream<List<GroupModel>> allGroupsStream() => _db
      .collection('groups')
      .where('status', isEqualTo: 'active')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(GroupModel.fromDoc).toList());

  /// Groups the current user belongs to
  Stream<List<GroupModel>> myGroupsStream() => _db
      .collection('groups')
      .where('memberUids', arrayContains: _uid)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(GroupModel.fromDoc).toList());

  /// All groups (admin view)
  Stream<List<GroupModel>> adminAllGroupsStream() => _db
      .collection('groups')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(GroupModel.fromDoc).toList());

  /// Members of a group — real-time
  Stream<List<MemberModel>> membersStream(String groupId) => _db
      .collection('groups')
      .doc(groupId)
      .collection('members')
      .snapshots()
      .map((s) => s.docs.map(MemberModel.fromDoc).toList());

  // ── FETCH ──────────────────────────────────────────────────────────────────

  Future<List<GroupModel>> getMyGroups() async {
    final s = await _db.collection('groups').where('memberUids', arrayContains: _uid).orderBy('createdAt', descending: true).get();
    return s.docs.map(GroupModel.fromDoc).toList();
  }

  Future<List<GroupModel>> getDiscoverGroups() async {
    final s = await _db.collection('groups').where('status', isEqualTo: 'active').orderBy('createdAt', descending: true).get();
    return s.docs.map(GroupModel.fromDoc).toList();
  }

  Future<GroupModel?> getGroupById(String groupId) async {
    final doc = await _db.collection('groups').doc(groupId).get();
    return doc.exists ? GroupModel.fromDoc(doc) : null;
  }

  Future<List<MemberModel>> getGroupMembers(String groupId) async {
    final s = await _db.collection('groups').doc(groupId).collection('members').get();
    return s.docs.map(MemberModel.fromDoc).toList();
  }

  // ── CREATE GROUP ───────────────────────────────────────────────────────────

  Future<String> createGroup(Map<String, dynamic> data) async {
    final userDoc = await _db.collection('users').doc(_uid).get();
    final userName = userDoc.data()?['fullName'] ?? 'Admin';
    final code = _generateCode();
    final ref = _db.collection('groups').doc();
    final now = DateTime.now();

    await ref.set({
      'groupId': ref.id,
      'groupCode': code,
      'groupName': data['groupName'] ?? 'Chit Group',
      'description': data['description'] ?? '',
      'foremanUid': _uid,
      'foremanName': userName,
      'monthlyContribution': (data['monthlyContribution'] ?? 5000).toDouble(),
      'totalMembers': data['totalMembers'] ?? 20,
      'currentMembers': 1,
      'cycleDuration': data['cycleDuration'] ?? 12,
      'currentCycle': 1,
      'startDate': Timestamp.fromDate(data['startDate'] ?? now),
      'status': 'active',
      'totalFund': ((data['monthlyContribution'] ?? 5000) * (data['totalMembers'] ?? 20)).toDouble(),
      'commissionRate': 0.03,
      'gstRate': 0.18,
      'nextAuctionDate': Timestamp.fromDate(now.add(const Duration(days: 30))),
      'auctionWindowHours': 24,
      'minCreditScore': data['minCreditScore'] ?? 0,
      'isPublic': data['isPublic'] ?? true,
      'memberUids': [_uid],
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Add admin as foreman member
    await ref.collection('members').doc(_uid).set({
      'uid': _uid, 'userName': userName, 'role': 'foreman',
      'joinDate': FieldValue.serverTimestamp(), 'paymentStatus': 'paid',
      'creditScore': 900, 'isAdmin': true, 'totalContributed': 0,
    });

    // Notify all existing users about new group
    await _notifyAllMembers(
      title: '🆕 New Group Available!',
      message: 'Admin created "${data['groupName']}" — ₹${data['monthlyContribution']}/month. Join now!',
      type: 'group',
      relatedId: ref.id,
      actionRoute: '/groups',
    );

    return ref.id;
  }

  // ── EDIT GROUP ─────────────────────────────────────────────────────────────

  Future<void> editGroup(String groupId, Map<String, dynamic> updates) async {
    final allowed = ['groupName', 'description', 'monthlyContribution', 'totalMembers', 'cycleDuration', 'minCreditScore', 'isPublic', 'auctionWindowHours'];
    final filtered = Map.fromEntries(updates.entries.where((e) => allowed.contains(e.key)));
    filtered['updatedAt'] = FieldValue.serverTimestamp();
    await _db.collection('groups').doc(groupId).update(filtered);
  }

  // ── DELETE GROUP ───────────────────────────────────────────────────────────

  Future<void> deleteGroup(String groupId) async {
    final doc = await _db.collection('groups').doc(groupId).get();
    final memberUids = List<String>.from(doc.data()?['memberUids'] ?? []);
    final groupName = doc.data()?['groupName'] ?? 'Group';

    // Notify all members
    final batch = _db.batch();
    for (final uid in memberUids) {
      if (uid == _uid) continue;
      final nRef = _db.collection('notifications').doc();
      batch.set(nRef, {
        'toUid': uid, 'fromUid': _uid, 'type': 'group',
        'title': '🚫 Group Deleted',
        'message': '"$groupName" has been deleted by admin.',
        'isRead': false, 'relatedId': groupId, 'actionRoute': '/groups',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    await _db.collection('groups').doc(groupId).delete();
  }

  // ── JOIN BY CODE ───────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> joinGroupByCode(String code) async {
    final snap = await _db.collection('groups')
        .where('groupCode', isEqualTo: code.trim().toUpperCase())
        .where('status', isEqualTo: 'active')
        .limit(1).get();

    if (snap.docs.isEmpty) return {'success': false, 'message': 'Invalid group code. Please check and try again.'};

    final groupDoc = snap.docs.first;
    final groupId = groupDoc.id;
    final data = groupDoc.data();
    final memberUids = List<String>.from(data['memberUids'] ?? []);

    if (memberUids.contains(_uid)) return {'success': false, 'message': 'You are already a member of this group.'};

    final totalMembers = (data['totalMembers'] as num?)?.toInt() ?? 20;
    final currentMembers = (data['currentMembers'] as num?)?.toInt() ?? 1;
    if (currentMembers >= totalMembers) return {'success': false, 'message': 'This group is full.'};

    final userDoc = await _db.collection('users').doc(_uid).get();
    final userName = userDoc.data()?['fullName'] ?? 'Member';
    final creditScore = (userDoc.data()?['creditScore'] as num?)?.toInt() ?? 650;
    final minScore = (data['minCreditScore'] as num?)?.toInt() ?? 0;

    if (creditScore < minScore) return {'success': false, 'message': 'Your credit score ($creditScore) is below the minimum required ($minScore).'};

    final batch = _db.batch();
    batch.update(_db.collection('groups').doc(groupId), {
      'memberUids': FieldValue.arrayUnion([_uid]),
      'currentMembers': FieldValue.increment(1),
    });
    batch.set(_db.collection('groups').doc(groupId).collection('members').doc(_uid), {
      'uid': _uid, 'userName': userName, 'role': 'member',
      'joinDate': FieldValue.serverTimestamp(), 'paymentStatus': 'pending',
      'creditScore': creditScore, 'isAdmin': false, 'totalContributed': 0,
    });
    await batch.commit();

    // Notify foreman
    final foremanUid = data['foremanUid'] ?? '';
    if (foremanUid.isNotEmpty && foremanUid != _uid) {
      await _db.collection('notifications').add({
        'toUid': foremanUid, 'fromUid': _uid, 'type': 'group',
        'title': '👥 New Member Joined!',
        'message': '$userName joined "${data['groupName']}" using group code.',
        'isRead': false, 'relatedId': groupId,
        'actionRoute': '/groups/$groupId',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    // Notify the member
    await _db.collection('notifications').add({
      'toUid': _uid, 'fromUid': 'system', 'type': 'group',
      'title': '✅ Successfully Joined!',
      'message': 'You have joined "${data['groupName']}"! Welcome to the group.',
      'isRead': false, 'relatedId': groupId,
      'actionRoute': '/groups/$groupId',
      'createdAt': FieldValue.serverTimestamp(),
    });

    return {'success': true, 'groupId': groupId, 'groupName': data['groupName'], 'message': 'Successfully joined "${data['groupName']}"!'};
  }

  // ── JOIN BY GROUP ID ───────────────────────────────────────────────────────

  Future<bool> joinGroup(String groupId, String userId) async {
    final doc = await _db.collection('groups').doc(groupId).get();
    if (!doc.exists) return false;
    final data = doc.data()!;
    final memberUids = List<String>.from(data['memberUids'] ?? []);
    if (memberUids.contains(userId)) return true;

    final userDoc = await _db.collection('users').doc(userId).get();
    final userName = userDoc.data()?['fullName'] ?? 'Member';
    final creditScore = (userDoc.data()?['creditScore'] as num?)?.toInt() ?? 650;

    final batch = _db.batch();
    batch.update(_db.collection('groups').doc(groupId), {
      'memberUids': FieldValue.arrayUnion([userId]),
      'currentMembers': FieldValue.increment(1),
    });
    batch.set(_db.collection('groups').doc(groupId).collection('members').doc(userId), {
      'uid': userId, 'userName': userName, 'role': 'member',
      'joinDate': FieldValue.serverTimestamp(), 'paymentStatus': 'pending',
      'creditScore': creditScore, 'isAdmin': false, 'totalContributed': 0,
    });
    await batch.commit();

    final foremanUid = data['foremanUid'] ?? '';
    if (foremanUid.isNotEmpty && foremanUid != userId) {
      await _db.collection('notifications').add({
        'toUid': foremanUid, 'fromUid': userId, 'type': 'group',
        'title': '👥 New Member Joined!',
        'message': '$userName joined "${data['groupName']}"',
        'isRead': false, 'relatedId': groupId,
        'actionRoute': '/groups/$groupId',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return true;
  }

  // ── REMOVE MEMBER ──────────────────────────────────────────────────────────

  Future<void> removeMember(String groupId, String memberId) async {
    final groupDoc = await _db.collection('groups').doc(groupId).get();
    final groupName = groupDoc.data()?['groupName'] ?? 'Group';
    final batch = _db.batch();
    batch.delete(_db.collection('groups').doc(groupId).collection('members').doc(memberId));
    batch.update(_db.collection('groups').doc(groupId), {
      'memberUids': FieldValue.arrayRemove([memberId]),
      'currentMembers': FieldValue.increment(-1),
    });
    await batch.commit();
    await _db.collection('notifications').add({
      'toUid': memberId, 'fromUid': _uid, 'type': 'group',
      'title': '⚠️ Removed from Group',
      'message': 'You have been removed from "$groupName" by admin.',
      'isRead': false, 'relatedId': groupId, 'actionRoute': '/groups',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ── SUSPEND / ACTIVATE GROUP ───────────────────────────────────────────────

  Future<void> suspendGroup(String groupId) async {
    await _db.collection('groups').doc(groupId).update({'status': 'suspended'});
    final doc = await _db.collection('groups').doc(groupId).get();
    final memberUids = List<String>.from(doc.data()?['memberUids'] ?? []);
    final groupName = doc.data()?['groupName'] ?? 'Group';
    final batch = _db.batch();
    for (final uid in memberUids) {
      if (uid == _uid) continue;
      final nRef = _db.collection('notifications').doc();
      batch.set(nRef, {
        'toUid': uid, 'fromUid': _uid, 'type': 'group',
        'title': '🚫 Group Suspended',
        'message': '"$groupName" has been suspended by admin.',
        'isRead': false, 'relatedId': groupId, 'actionRoute': '/groups',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<void> activateGroup(String groupId) async {
    await _db.collection('groups').doc(groupId).update({'status': 'active'});
  }

  // ── START AUCTION ──────────────────────────────────────────────────────────

  Future<String> startAuction(String groupId) async {
    final groupDoc = await _db.collection('groups').doc(groupId).get();
    final data = groupDoc.data()!;
    final groupName = data['groupName'] ?? '';
    final totalFund = (data['totalFund'] as num?)?.toDouble() ?? 0;
    final cycleNumber = (data['currentCycle'] as num?)?.toInt() ?? 1;
    final windowHours = (data['auctionWindowHours'] as num?)?.toInt() ?? 24;
    final now = DateTime.now();

    final ref = _db.collection('auctions').doc();
    await ref.set({
      'auctionId': ref.id, 'groupId': groupId, 'groupName': groupName,
      'cycleNumber': cycleNumber, 'auctionType': data['fundType'] ?? 'auction',
      'startTime': Timestamp.fromDate(now),
      'endTime': Timestamp.fromDate(now.add(Duration(hours: windowHours))),
      'totalFund': totalFund, 'winnerUid': '', 'winnerName': '',
      'winningBid': 0, 'status': 'active', 'escrowStatus': 'held',
      'lotteryParticipants': [], 'createdAt': FieldValue.serverTimestamp(),
    });

    // Notify all members
    final memberUids = List<String>.from(data['memberUids'] ?? []);
    final batch = _db.batch();
    for (final uid in memberUids) {
      final nRef = _db.collection('notifications').doc();
      batch.set(nRef, {
        'toUid': uid, 'fromUid': _uid, 'type': 'auction',
        'title': '🔨 Auction Started!',
        'message': 'Cycle $cycleNumber auction for "$groupName" is now live! Place your bids.',
        'isRead': false, 'relatedId': ref.id,
        'actionRoute': '/auction/${ref.id}',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    return ref.id;
  }

  // ── STOP AUCTION ───────────────────────────────────────────────────────────

  Future<void> stopAuction(String auctionId) async {
    final auctionDoc = await _db.collection('auctions').doc(auctionId).get();
    final data = auctionDoc.data()!;
    final winnerUid = data['winnerUid'] ?? '';
    final winnerName = data['winnerName'] ?? '';
    final winningBid = (data['winningBid'] as num?)?.toDouble() ?? 0;
    final totalFund = (data['totalFund'] as num?)?.toDouble() ?? 0;
    final groupId = data['groupId'] ?? '';
    final groupName = data['groupName'] ?? '';

    await _db.collection('auctions').doc(auctionId).update({'status': 'closed'});

    if (winnerUid.isNotEmpty) {
      final commission = totalFund * 0.03;
      final gst = commission * 0.18;
      final net = totalFund - commission - gst;
      final payoutRef = _db.collection('payouts').doc();
      await payoutRef.set({
        'payoutId': payoutRef.id, 'groupId': groupId, 'groupName': groupName,
        'winnerUid': winnerUid, 'winnerName': winnerName, 'auctionId': auctionId,
        'cycleNumber': data['cycleNumber'] ?? 1, 'grossAmount': totalFund,
        'platformCommission': commission, 'gstAmount': gst, 'netPayout': net,
        'escrowStatus': 'held', 'status': 'pending', 'confirmedByForeman': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Notify all members about winner
      final groupDoc = await _db.collection('groups').doc(groupId).get();
      final memberUids = List<String>.from(groupDoc.data()?['memberUids'] ?? []);
      final batch = _db.batch();
      for (final uid in memberUids) {
        final nRef = _db.collection('notifications').doc();
        batch.set(nRef, {
          'toUid': uid, 'fromUid': 'system', 'type': 'auction',
          'title': uid == winnerUid ? '🏆 You Won the Auction!' : '🏆 Auction Winner Announced!',
          'message': uid == winnerUid
              ? 'Congratulations! You won with ₹${winningBid.toStringAsFixed(0)}. Net payout: ₹${net.toStringAsFixed(0)}'
              : '$winnerName won the auction for "$groupName" with ₹${winningBid.toStringAsFixed(0)}',
          'isRead': false, 'relatedId': auctionId,
          'actionRoute': '/winner/$auctionId',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
  }

  // ── VIEW PAYMENT STATUS ────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getGroupPaymentStatus(String groupId) async {
    final members = await _db.collection('groups').doc(groupId).collection('members').get();
    int paid = 0, pending = 0, overdue = 0;
    for (final m in members.docs) {
      final status = m.data()['paymentStatus'] ?? 'pending';
      if (status == 'paid') paid++;
      else if (status == 'overdue') overdue++;
      else pending++;
    }
    return {'paid': paid, 'pending': pending, 'overdue': overdue, 'total': members.docs.length};
  }

  // ── HELPERS ────────────────────────────────────────────────────────────────

  Future<void> _notifyAllMembers({required String title, required String message, required String type, required String relatedId, required String actionRoute}) async {
    final users = await _db.collection('users').where('accountStatus', isEqualTo: 'active').get();
    final batch = _db.batch();
    for (final u in users.docs) {
      if (u.id == _uid) continue;
      final nRef = _db.collection('notifications').doc();
      batch.set(nRef, {
        'toUid': u.id, 'fromUid': _uid, 'type': type,
        'title': title, 'message': message,
        'isRead': false, 'relatedId': relatedId, 'actionRoute': actionRoute,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  String _generateCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rng = Random();
    return List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
  }
}
