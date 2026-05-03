import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/group_model.dart';
import '../models/sub_group_model.dart';
import '../models/message_poll_fund_models.dart';
import '../models/auction_lottery_models.dart'; // includes EscrowModel

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Collection references
  static const String users = 'users';
  static const String groups = 'groups';
  static const String groupMembers = 'group_members';
  static const String subGroups = 'sub_groups';
  static const String subGroupMembers = 'sub_group_members';
  static const String messages = 'messages';
  static const String polls = 'polls';
  static const String fundRequests = 'fund_requests';
  static const String contributions = 'contributions';
  static const String auctions = 'auctions';
  static const String bids = 'bids';
  static const String lotteries = 'lotteries';
  static const String announcements = 'announcements';
  static const String notifications = 'notifications';

  // ────────── USERS ──────────
  Future<void> createUser(UserModel user) =>
      _db.collection(users).doc(user.uid).set(user.toJson());

  Future<UserModel?> getUser(String uid) async {
    final doc = await _db.collection(users).doc(uid).get();
    return doc.exists ? UserModel.fromJson(doc.data()!) : null;
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) =>
      _db.collection(users).doc(uid).update({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Stream<UserModel?> userStream(String uid) {
    return _db
        .collection(users)
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? UserModel.fromJson(doc.data()!) : null);
  }

  // ────────── GROUPS ──────────
  Future<String> createGroup(GroupModel group, String adminUid) async {
    final ref = _db.collection(groups).doc();
    final g = group.copyWith(groupId: ref.id);
    await ref.set(g.toJson());
    await _db
        .collection(groupMembers)
        .doc(ref.id)
        .collection('members')
        .doc(adminUid)
        .set({
      'uid': adminUid,
      'name': group.adminName,
      'role': 'admin',
      'status': 'active',
      'joinedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<GroupModel?> getGroupByCode(String code) async {
    final q = await _db
        .collection(groups)
        .where('groupCode', isEqualTo: code.toUpperCase())
        .limit(1)
        .get();
    return q.docs.isEmpty ? null : GroupModel.fromJson(q.docs.first.data());
  }

  Future<GroupModel?> getGroup(String groupId) async {
    final doc = await _db.collection(groups).doc(groupId).get();
    return doc.exists ? GroupModel.fromJson(doc.data()!) : null;
  }

  Future<bool> joinGroup(String groupId, UserModel user) async {
    final group = await getGroup(groupId);
    if (group == null) throw Exception('Group not found');
    if (!group.isActive) throw Exception('Group is inactive');
    if (group.isFull) throw Exception('Group is full');

    final memberRef = _db
        .collection(groupMembers)
        .doc(groupId)
        .collection('members')
        .doc(user.uid);
    final existing = await memberRef.get();
    if (existing.exists && existing.data()?['status'] == 'active') {
      return true;
    }

    await memberRef.set({
      'uid': user.uid,
      'name': user.name,
      'email': user.email,
      'role': 'member',
      'status': 'active',
      'avatarColor': user.avatarColor,
      'creditScore': user.creditScore,
      'joinedAt': FieldValue.serverTimestamp(),
    });
    await _db
        .collection(groups)
        .doc(groupId)
        .update({'memberCount': FieldValue.increment(1)});
    return true;
  }

  Stream<List<GroupModel>> myGroupsStream(String uid) {
    return _db
        .collectionGroup('members')
        .where('uid', isEqualTo: uid)
        .where('status', isEqualTo: 'active')
        .snapshots()
        .asyncMap((snap) async {
      List<GroupModel> groups = [];
      for (var doc in snap.docs) {
        final groupId = doc.reference.parent.parent?.id;
        if (groupId != null) {
          final group = await getGroup(groupId);
          if (group != null) groups.add(group);
        }
      }
      return groups;
    });
  }

  Future<void> leaveGroup(String groupId, String uid) async {
    await _db
        .collection(groupMembers)
        .doc(groupId)
        .collection('members')
        .doc(uid)
        .update({'status': 'removed'});
    await _db
        .collection(groups)
        .doc(groupId)
        .update({'memberCount': FieldValue.increment(-1)});
  }

  // ────────── SUB-GROUPS ──────────
  Future<String> createSubGroup(SubGroupModel subGroup) async {
    final ref = _db.collection(subGroups).doc();
    final sg = subGroup.copyWith(subGroupId: ref.id);
    await ref.set(sg.toJson());
    await _db
        .collection(groups)
        .doc(subGroup.parentGroupId)
        .update({'subGroupCount': FieldValue.increment(1)});
    return ref.id;
  }

  Future<SubGroupModel?> getSubGroup(String subGroupId) async {
    final doc = await _db.collection(subGroups).doc(subGroupId).get();
    return doc.exists ? SubGroupModel.fromJson(doc.data()!) : null;
  }

  Stream<List<SubGroupModel>> subGroupsStream(String parentGroupId) {
    return _db
        .collection(subGroups)
        .where('parentGroupId', isEqualTo: parentGroupId)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => SubGroupModel.fromJson(doc.data()))
            .toList());
  }

  Future<bool> joinSubGroup(String subGroupId, UserModel user) async {
    await _db
        .collection(subGroupMembers)
        .doc(subGroupId)
        .collection('members')
        .doc(user.uid)
        .set({
      'uid': user.uid,
      'name': user.name,
      'role': 'member',
      'paymentStatus': 'pending',
      'isPrizedSubscriber': false,
      'creditScore': user.creditScore,
      'totalContributed': 0,
      'joinedAt': FieldValue.serverTimestamp(),
    });
    await _db
        .collection(subGroups)
        .doc(subGroupId)
        .update({'currentMembers': FieldValue.increment(1)});
    return true;
  }

  // ────────── MESSAGES ──────────
  Future<String> sendMessage(String contextId, MessageModel message) async {
    final ref =
        _db.collection(messages).doc(contextId).collection('chat').doc();
    await ref.set({...message.toJson(), 'messageId': ref.id});
    return ref.id;
  }

  Stream<List<MessageModel>> messagesStream(String contextId) {
    return _db
        .collection(messages)
        .doc(contextId)
        .collection('chat')
        .orderBy('sentAt', descending: false)
        .limit(100)
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => MessageModel.fromJson(doc.data())).toList());
  }

  Future<void> deleteMessage(String contextId, String messageId) => _db
      .collection(messages)
      .doc(contextId)
      .collection('chat')
      .doc(messageId)
      .delete();

  // ────────── POLLS ──────────
  Future<String> createPoll(String subGroupId, PollModel poll) async {
    final ref = _db.collection(polls).doc(subGroupId).collection('polls').doc();
    await ref.set({...poll.toJson(), 'pollId': ref.id});
    return ref.id;
  }

  Stream<List<PollModel>> pollsStream(String subGroupId) {
    return _db
        .collection(polls)
        .doc(subGroupId)
        .collection('polls')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => PollModel.fromJson(doc.data())).toList());
  }

  Future<void> votePoll(
      String subGroupId, String pollId, String optionId, String uid) async {
    final ref =
        _db.collection(polls).doc(subGroupId).collection('polls').doc(pollId);
    final doc = await ref.get();
    if (!doc.exists) return;
    final data = doc.data()!;
    final options = List<Map<String, dynamic>>.from(
      (data['options'] as List).map((o) => Map<String, dynamic>.from(o as Map)),
    );
    final updated = options.map((o) {
      if (o['optionId'] == optionId) {
        final voters = List<String>.from(o['voterIds'] ?? []);
        if (!voters.contains(uid)) {
          voters.add(uid);
          return {
            ...o,
            'voterIds': voters,
            'voteCount': (o['voteCount'] ?? 0) + 1
          };
        }
      }
      return o;
    }).toList();
    await ref.update({
      'options': updated,
      'totalVotes': FieldValue.increment(1),
    });
  }

  // ────────── FUND REQUESTS ──────────
  Future<String> createFundRequest(
      String subGroupId, FundRequestModel request) async {
    final ref = _db
        .collection(fundRequests)
        .doc(subGroupId)
        .collection('requests')
        .doc();
    await ref.set({...request.toJson(), 'requestId': ref.id});
    return ref.id;
  }

  Stream<List<FundRequestModel>> fundRequestsStream(String subGroupId) {
    return _db
        .collection(fundRequests)
        .doc(subGroupId)
        .collection('requests')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => FundRequestModel.fromJson(doc.data()))
            .toList());
  }

  Future<void> contributeFund(
      String requestId, ContributionModel contribution) async {
    final ref = _db
        .collection(contributions)
        .doc(requestId)
        .collection('contributions')
        .doc();
    await ref.set({...contribution.toJson(), 'contributionId': ref.id});
  }

  // ────────── AUCTIONS ──────────
  Future<String> createAuction(String subGroupId, AuctionModel auction) async {
    final ref =
        _db.collection(auctions).doc(subGroupId).collection('auctions').doc();
    await ref.set({...auction.toJson(), 'auctionId': ref.id});
    return ref.id;
  }

  Stream<List<AuctionModel>> auctionsStream(String subGroupId) {
    return _db
        .collection(auctions)
        .doc(subGroupId)
        .collection('auctions')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => AuctionModel.fromJson(doc.data())).toList());
  }

  Future<void> placeBid(String auctionId, BidModel bid) async {
    final ref = _db.collection(bids).doc(auctionId).collection('bids').doc();
    await ref.set({...bid.toJson(), 'bidId': ref.id});
  }

  Stream<List<BidModel>> bidsStream(String auctionId) {
    return _db
        .collection(bids)
        .doc(auctionId)
        .collection('bids')
        .orderBy('bidTime', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => BidModel.fromJson(doc.data())).toList());
  }

  // ────────── LOTTERIES ──────────
  Future<String> createLottery(String subGroupId, LotteryModel lottery) async {
    final ref =
        _db.collection(lotteries).doc(subGroupId).collection('lotteries').doc();
    await ref.set({...lottery.toJson(), 'lotteryId': ref.id});
    return ref.id;
  }

  Stream<List<LotteryModel>> lotteriesStream(String subGroupId) {
    return _db
        .collection(lotteries)
        .doc(subGroupId)
        .collection('lotteries')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => LotteryModel.fromJson(doc.data())).toList());
  }

  Future<void> joinLottery(String subGroupId, String lotteryId, String uid,
      String name, String color) async {
    await _db
        .collection(lotteries)
        .doc(subGroupId)
        .collection('lotteries')
        .doc(lotteryId)
        .update({
      'participantUids': FieldValue.arrayUnion([uid]),
      'participantNames': FieldValue.arrayUnion([name]),
      'participantAvatarColors': FieldValue.arrayUnion([color]),
    });
  }

  // ────────── ANNOUNCEMENTS ──────────
  Future<String> createAnnouncement(
      String contextId, AnnouncementModel announcement) async {
    final ref = _db
        .collection(announcements)
        .doc(contextId)
        .collection('announcements')
        .doc();
    await ref.set({...announcement.toJson(), 'announcementId': ref.id});
    return ref.id;
  }

  Stream<List<AnnouncementModel>> announcementsStream(String contextId) {
    return _db
        .collection(announcements)
        .doc(contextId)
        .collection('announcements')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => AnnouncementModel.fromJson(doc.data()))
            .toList());
  }

  // ────────── NOTIFICATIONS ──────────
  Stream<List<NotificationModel>> notificationsStream(String uid) {
    return _db
        .collection(notifications)
        .doc(uid)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => NotificationModel.fromJson(doc.data()))
            .toList());
  }

  Future<void> sendNotification(
      String uid, NotificationModel notification) async {
    final ref = _db
        .collection(notifications)
        .doc(uid)
        .collection('notifications')
        .doc();
    await ref.set({...notification.toJson(), 'notificationId': ref.id});
  }

  // ────────── DASHBOARD STATS ──────────
  Stream<Map<String, dynamic>> adminDashboardStream(String adminUid) {
    return _db
        .collection(groups)
        .where('adminUid', isEqualTo: adminUid)
        .snapshots()
        .asyncMap((groupSnap) async {
      final myGroups =
          groupSnap.docs.map((d) => GroupModel.fromJson(d.data())).toList();
      int totalMembers = 0;
      int activeAuctions = 0;
      int completedAuctions = 0;
      int activeLotteries = 0;
      for (final g in myGroups) {
        totalMembers += g.memberCount;
        final aSnap = await _db
            .collection(auctions)
            .doc(g.groupId)
            .collection('auctions')
            .get();
        for (final a in aSnap.docs) {
          final status = a.data()['status'] ?? '';
          if (status == 'active') activeAuctions++;
          if (status == 'closed' || status == 'settled') completedAuctions++;
        }
        final lSnap = await _db
            .collection(lotteries)
            .doc(g.groupId)
            .collection('lotteries')
            .get();
        for (final l in lSnap.docs) {
          if ((l.data()['status'] ?? '') == 'open') activeLotteries++;
        }
      }
      return {
        'totalGroups': myGroups.length,
        'totalMembers': totalMembers,
        'activeAuctions': activeAuctions,
        'completedAuctions': completedAuctions,
        'activeLotteries': activeLotteries,
        'groups': myGroups,
      };
    });
  }

  Stream<Map<String, dynamic>> memberDashboardStream(String uid) {
    return _db
        .collectionGroup('members')
        .where('uid', isEqualTo: uid)
        .where('status', isEqualTo: 'active')
        .snapshots()
        .asyncMap((snap) async {
      final List<GroupModel> joinedGroups = [];
      int pendingPayments = 0;
      int activeAuctions = 0;
      int activeLotteries = 0;
      for (final doc in snap.docs) {
        final groupId = doc.reference.parent.parent?.id;
        if (groupId == null) continue;
        final g = await getGroup(groupId);
        if (g == null) continue;
        joinedGroups.add(g);
        final payStatus = doc.data()['paymentStatus'] ?? 'pending';
        if (payStatus == 'pending' || payStatus == 'overdue') pendingPayments++;
        final aSnap = await _db
            .collection(auctions)
            .doc(groupId)
            .collection('auctions')
            .where('status', isEqualTo: 'active')
            .limit(1)
            .get();
        if (aSnap.docs.isNotEmpty) activeAuctions++;
        final lSnap = await _db
            .collection(lotteries)
            .doc(groupId)
            .collection('lotteries')
            .where('status', isEqualTo: 'open')
            .limit(1)
            .get();
        if (lSnap.docs.isNotEmpty) activeLotteries++;
      }
      return {
        'joinedGroups': joinedGroups,
        'totalGroups': joinedGroups.length,
        'pendingPayments': pendingPayments,
        'activeAuctions': activeAuctions,
        'activeLotteries': activeLotteries,
      };
    });
  }

  Stream<List<Map<String, dynamic>>> recentActivityStream(String groupId) {
    return _db
        .collection(announcements)
        .doc(groupId)
        .collection('announcements')
        .orderBy('createdAt', descending: true)
        .limit(10)
        .snapshots()
        .map((s) => s.docs.map((d) => d.data()).toList());
  }

  // ────────── GROUP CRUD ──────────
  Future<void> updateGroup(String groupId, Map<String, dynamic> data) =>
      _db.collection(groups).doc(groupId).update({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  Future<void> deleteGroup(String groupId) async {
    final batch = _db.batch();
    // Remove all members
    final membersSnap = await _db
        .collection(groupMembers)
        .doc(groupId)
        .collection('members')
        .get();
    for (final m in membersSnap.docs) {
      batch.delete(m.reference);
    }
    batch.delete(_db.collection(groupMembers).doc(groupId));
    batch.delete(_db.collection(groups).doc(groupId));
    await batch.commit();
  }

  Future<void> removeMemberFromGroup(String groupId, String uid) async {
    await _db
        .collection(groupMembers)
        .doc(groupId)
        .collection('members')
        .doc(uid)
        .update({'status': 'removed'});
    await _db
        .collection(groups)
        .doc(groupId)
        .update({'memberCount': FieldValue.increment(-1)});
  }

  Future<void> approveMember(String groupId, String uid) => _db
      .collection(groupMembers)
      .doc(groupId)
      .collection('members')
      .doc(uid)
      .update({'status': 'active'});

  Stream<List<Map<String, dynamic>>> allGroupMembersStream(String groupId) {
    return _db
        .collection(groupMembers)
        .doc(groupId)
        .collection('members')
        .snapshots()
        .map((s) => s.docs.map((d) => d.data()).toList());
  }

  // ────────── AUCTION ADMIN ──────────
  Future<void> updateAuctionStatus(
          String subGroupId, String auctionId, String status) =>
      _db
          .collection(auctions)
          .doc(subGroupId)
          .collection('auctions')
          .doc(auctionId)
          .update({'status': status});

  Stream<List<AuctionModel>> activeAuctionsStream(String subGroupId) {
    return _db
        .collection(auctions)
        .doc(subGroupId)
        .collection('auctions')
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map(
            (s) => s.docs.map((d) => AuctionModel.fromJson(d.data())).toList());
  }

  // ────────── PAYMENT STATUS ──────────
  Future<void> updatePaymentStatus(
          String subGroupId, String uid, String status) =>
      _db
          .collection(subGroupMembers)
          .doc(subGroupId)
          .collection('members')
          .doc(uid)
          .update({'paymentStatus': status});

  Stream<List<Map<String, dynamic>>> paymentStatusStream(String subGroupId) {
    return _db
        .collection(subGroupMembers)
        .doc(subGroupId)
        .collection('members')
        .snapshots()
        .map((s) => s.docs.map((d) => d.data()).toList());
  }

  // ────────── NOTIFICATIONS BATCH ──────────
  Future<void> sendNotificationToGroup(
      String groupId, String title, String body, String type) async {
    final membersSnap = await _db
        .collection(groupMembers)
        .doc(groupId)
        .collection('members')
        .where('status', isEqualTo: 'active')
        .get();
    final batch = _db.batch();
    for (final m in membersSnap.docs) {
      final uid = m.data()['uid'] as String? ?? '';
      if (uid.isEmpty) continue;
      final ref = _db
          .collection(notifications)
          .doc(uid)
          .collection('notifications')
          .doc();
      batch.set(ref, {
        'notificationId': ref.id,
        'title': title,
        'body': body,
        'type': type,
        'isRead': false,
        'actionRoute': '',
        'relatedId': groupId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Stream<int> unreadNotificationCount(String uid) {
    return _db
        .collection(notifications)
        .doc(uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((s) => s.docs.length);
  }

  Future<void> markAllNotificationsRead(String uid) async {
    final snap = await _db
        .collection(notifications)
        .doc(uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .get();
    final batch = _db.batch();
    for (final d in snap.docs) {
      batch.update(d.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> markNotificationRead(String uid, String notifId) => _db
      .collection(notifications)
      .doc(uid)
      .collection('notifications')
      .doc(notifId)
      .update({'isRead': true});

  // ────────── ESCROW ──────────
  static const String escrow = 'escrow';

  Future<String> createEscrow(EscrowModel e) async {
    final ref = _db.collection(escrow).doc();
    final model = EscrowModel(
      escrowId: ref.id,
      groupId: e.groupId,
      groupName: e.groupName,
      memberUid: e.memberUid,
      memberName: e.memberName,
      amount: e.amount,
      status: 'held',
      relatedAuctionId: e.relatedAuctionId,
      relatedLotteryId: e.relatedLotteryId,
      createdAt: DateTime.now(),
    );
    await ref.set({...model.toJson(), 'escrowId': ref.id});
    return ref.id;
  }

  Stream<List<EscrowModel>> escrowStreamForGroup(String groupId) {
    return _db
        .collection(escrow)
        .where('groupId', isEqualTo: groupId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => EscrowModel.fromJson(d.data())).toList());
  }

  Stream<List<EscrowModel>> escrowStreamForMember(String uid) {
    return _db
        .collection(escrow)
        .where('memberUid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => EscrowModel.fromJson(d.data())).toList());
  }

  Future<void> releaseEscrow(String escrowId, String winnerUid) async {
    await _db.collection(escrow).doc(escrowId).update({
      'status': 'released',
      'releasedAt': FieldValue.serverTimestamp(),
      'releasedToUid': winnerUid,
    });
  }

  Future<void> refundEscrow(String escrowId) async {
    await _db.collection(escrow).doc(escrowId).update({
      'status': 'refunded',
      'releasedAt': FieldValue.serverTimestamp(),
    });
  }

  // Release all held escrow for a group to the winner
  Future<void> releaseGroupEscrowToWinner(
      String groupId, String winnerUid) async {
    final snap = await _db
        .collection(escrow)
        .where('groupId', isEqualTo: groupId)
        .where('status', isEqualTo: 'held')
        .get();
    final batch = _db.batch();
    for (final d in snap.docs) {
      batch.update(d.reference, {
        'status': 'released',
        'releasedAt': FieldValue.serverTimestamp(),
        'releasedToUid': winnerUid,
      });
    }
    await batch.commit();
  }

  // Total held escrow amount for a group
  Future<double> totalHeldEscrow(String groupId) async {
    final snap = await _db
        .collection(escrow)
        .where('groupId', isEqualTo: groupId)
        .where('status', isEqualTo: 'held')
        .get();
    return snap.docs.fold<double>(0.0,
        (total, d) => total + ((d.data()['amount'] ?? 0) as num).toDouble());
  }

  // Admin groups stream (all groups created by admin)
  Stream<List<GroupModel>> adminGroupsStream(String adminUid) {
    return _db
        .collection(groups)
        .where('adminUid', isEqualTo: adminUid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => GroupModel.fromJson(d.data())).toList());
  }

  Stream<List<Map<String, dynamic>>> groupMembersStream(String groupId) {
    return _db
        .collection(groupMembers)
        .doc(groupId)
        .collection('members')
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.data()).toList());
  }
}
