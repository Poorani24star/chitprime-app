import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/sub_group_model.dart';
import '../models/sub_group_data_models.dart';
import '../../core/utils/app_utils.dart';

class SubGroupService {
  static final _db = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static String get _uid => _auth.currentUser?.uid ?? '';

  // ── SUB-GROUPS ─────────────────────────────────────────────────────────────

  static Stream<List<SubGroupModel>> subGroupsStream(String parentGroupId) {
    return _db
        .collection('sub_groups')
        .where('parentGroupId', isEqualTo: parentGroupId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((s) => s.docs.map(SubGroupModel.fromDoc).toList());
  }

  static Stream<SubGroupModel?> subGroupStream(String subGroupId) {
    return _db
        .collection('sub_groups')
        .doc(subGroupId)
        .snapshots()
        .map((d) => d.exists ? SubGroupModel.fromDoc(d) : null);
  }

  static Stream<List<SubGroupMemberModel>> subGroupMembersStream(
      String subGroupId) {
    return _db
        .collection('sub_groups')
        .doc(subGroupId)
        .collection('members')
        .snapshots()
        .map((s) => s.docs.map(SubGroupMemberModel.fromDoc).toList());
  }

  static Future<String> createSubGroup({
    required String parentGroupId,
    required String name,
    required String description,
    required String fundType,
    required double monthlyContribution,
    required int totalMembers,
    required int cycleDuration,
    required int auctionWindowHours,
    required DateTime startDate,
  }) async {
    final userDoc = await _db.collection('users').doc(_uid).get();
    final adminName = userDoc.data()?['name'] ?? 'Admin';
    final ref = _db.collection('sub_groups').doc();
    final code = _generateCode();

    await ref.set({
      'subGroupId': ref.id,
      'parentGroupId': parentGroupId,
      'subGroupCode': code,
      'subGroupName': name,
      'description': description,
      'adminUid': _uid,
      'adminName': adminName,
      'fundType': fundType,
      'monthlyContribution': monthlyContribution,
      'totalMembers': totalMembers,
      'currentMembers': 1,
      'cycleDuration': cycleDuration,
      'currentCycle': 1,
      'commissionRate': 0.03,
      'gstRate': 0.18,
      'status': 'active',
      'nextEventDate': Timestamp.fromDate(startDate),
      'auctionWindowHours': auctionWindowHours,
      'memberUids': [_uid],
      'createdAt': FieldValue.serverTimestamp(),
    });

    await ref.collection('members').doc(_uid).set({
      'uid': _uid,
      'name': adminName,
      'role': 'admin',
      'paymentStatus': 'paid',
      'isPrizedSubscriber': false,
      'creditScore': 650,
      'totalContributed': 0,
      'joinedAt': FieldValue.serverTimestamp(),
    });

    // Increment parent group sub-group count
    await _db.collection('groups').doc(parentGroupId).update({
      'subGroupCount': FieldValue.increment(1),
    });

    return ref.id;
  }

  static Future<bool> joinSubGroup(
      String subGroupId, String uid, String name, String avatarColor) async {
    final doc = await _db.collection('sub_groups').doc(subGroupId).get();
    if (!doc.exists) return false;
    final sg = SubGroupModel.fromDoc(doc);
    if (sg.memberUids.contains(uid)) return true;
    if (sg.isFull) return false;

    final batch = _db.batch();
    batch.set(
      _db
          .collection('sub_groups')
          .doc(subGroupId)
          .collection('members')
          .doc(uid),
      {
        'uid': uid,
        'name': name,
        'role': 'member',
        'paymentStatus': 'pending',
        'isPrizedSubscriber': false,
        'creditScore': 650,
        'totalContributed': 0,
        'joinedAt': FieldValue.serverTimestamp(),
      },
    );
    batch.update(_db.collection('sub_groups').doc(subGroupId), {
      'memberUids': FieldValue.arrayUnion([uid]),
      'currentMembers': FieldValue.increment(1),
    });
    await batch.commit();
    return true;
  }

  static Future<void> updateSubGroupStatus(
      String subGroupId, String status) async {
    await _db
        .collection('sub_groups')
        .doc(subGroupId)
        .update({'status': status});
  }

  // ── CHAT ───────────────────────────────────────────────────────────────────

  static Stream<List<ChatMessage>> chatStream(String subGroupId) {
    return _db
        .collection('sub_group_chat')
        .doc(subGroupId)
        .collection('messages')
        .orderBy('sentAt', descending: false)
        .limit(100)
        .snapshots()
        .map((s) => s.docs.map(ChatMessage.fromDoc).toList());
  }

  static Future<void> sendChatMessage({
    required String subGroupId,
    required String text,
    required String senderName,
    required String avatarColor,
    String type = 'text',
    String imageUrl = '',
  }) async {
    final ref = _db
        .collection('sub_group_chat')
        .doc(subGroupId)
        .collection('messages')
        .doc();
    await ref.set({
      'messageId': ref.id,
      'senderId': _uid,
      'senderName': senderName,
      'senderAvatarColor': avatarColor,
      'text': text,
      'imageUrl': imageUrl,
      'type': type,
      'readByUids': [_uid],
      'sentAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> deleteChatMessage(
      String subGroupId, String messageId) async {
    await _db
        .collection('sub_group_chat')
        .doc(subGroupId)
        .collection('messages')
        .doc(messageId)
        .delete();
  }

  static Future<void> setTyping(
      String subGroupId, String uid, bool isTyping) async {
    final ref = _db
        .collection('sub_group_chat')
        .doc(subGroupId)
        .collection('typing')
        .doc(uid);
    if (isTyping) {
      await ref.set({'uid': uid, 'updatedAt': FieldValue.serverTimestamp()});
    } else {
      await ref.delete();
    }
  }

  static Stream<List<String>> typingStream(String subGroupId, String myUid) {
    return _db
        .collection('sub_group_chat')
        .doc(subGroupId)
        .collection('typing')
        .snapshots()
        .map((s) =>
            s.docs.where((d) => d.id != myUid).map((d) => d.id).toList());
  }

  // ── POLLS ──────────────────────────────────────────────────────────────────

  static Stream<List<PollModel>> pollsStream(String subGroupId) {
    return _db
        .collection('sub_group_polls')
        .doc(subGroupId)
        .collection('polls')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(PollModel.fromDoc).toList());
  }

  static Future<void> createPoll({
    required String subGroupId,
    required String question,
    required List<String> options,
    required DateTime endsAt,
    required String creatorName,
  }) async {
    final ref = _db
        .collection('sub_group_polls')
        .doc(subGroupId)
        .collection('polls')
        .doc();
    final opts = options
        .asMap()
        .entries
        .map((e) => {
              'optionId': 'opt_${e.key}',
              'text': e.value,
              'voteCount': 0,
              'voterIds': [],
            })
        .toList();

    await ref.set({
      'pollId': ref.id,
      'question': question,
      'createdBy': _uid,
      'createdByName': creatorName,
      'isActive': true,
      'totalVotes': 0,
      'endsAt': Timestamp.fromDate(endsAt),
      'options': opts,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _addActivity(
        subGroupId, '📊 New Poll', '"$question" — vote now!', 'poll', ref.id);
  }

  static Future<void> votePoll({
    required String subGroupId,
    required String pollId,
    required String optionId,
    required String uid,
  }) async {
    final ref = _db
        .collection('sub_group_polls')
        .doc(subGroupId)
        .collection('polls')
        .doc(pollId);
    final doc = await ref.get();
    if (!doc.exists) return;
    final poll = PollModel.fromDoc(doc);
    if (poll.hasVoted(uid)) return;

    final opts = poll.options.map((o) {
      if (o.optionId == optionId) {
        return {
          'optionId': o.optionId,
          'text': o.text,
          'voteCount': o.voteCount + 1,
          'voterIds': [...o.voterIds, uid],
        };
      }
      return o.toJson();
    }).toList();

    await ref.update({
      'options': opts,
      'totalVotes': FieldValue.increment(1),
    });
  }

  static Future<void> closePoll(String subGroupId, String pollId) async {
    await _db
        .collection('sub_group_polls')
        .doc(subGroupId)
        .collection('polls')
        .doc(pollId)
        .update({'isActive': false});
  }

  // ── FUND REQUESTS ──────────────────────────────────────────────────────────

  static Stream<List<FundRequestModel>> fundRequestsStream(String subGroupId) {
    return _db
        .collection('sub_group_fund_requests')
        .doc(subGroupId)
        .collection('requests')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(FundRequestModel.fromDoc).toList());
  }

  static Future<void> createFundRequest({
    required String subGroupId,
    required String title,
    required String description,
    required double targetAmount,
    required DateTime deadline,
    required String creatorName,
  }) async {
    final ref = _db
        .collection('sub_group_fund_requests')
        .doc(subGroupId)
        .collection('requests')
        .doc();
    await ref.set({
      'requestId': ref.id,
      'title': title,
      'description': description,
      'targetAmount': targetAmount,
      'collectedAmount': 0,
      'createdBy': _uid,
      'createdByName': creatorName,
      'approvalCount': 0,
      'rejectionCount': 0,
      'approverUids': [],
      'rejectorUids': [],
      'status': 'pending',
      'deadline': Timestamp.fromDate(deadline),
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _addActivity(subGroupId, '💰 Fund Request',
        '"$title" needs your approval', 'fund', ref.id);
  }

  static Future<void> voteFundRequest({
    required String subGroupId,
    required String requestId,
    required bool approve,
    required int totalMembers,
  }) async {
    final ref = _db
        .collection('sub_group_fund_requests')
        .doc(subGroupId)
        .collection('requests')
        .doc(requestId);
    final doc = await ref.get();
    if (!doc.exists) return;
    final req = FundRequestModel.fromDoc(doc);
    if (req.hasVoted(_uid)) return;

    final threshold = (totalMembers / 2).ceil();

    if (approve) {
      final newCount = req.approvalCount + 1;
      await ref.update({
        'approvalCount': FieldValue.increment(1),
        'approverUids': FieldValue.arrayUnion([_uid]),
        if (newCount >= threshold) 'status': 'approved',
      });
      if (newCount >= threshold) {
        await _addActivity(subGroupId, '✅ Fund Request Approved',
            '"${req.title}" has been approved!', 'fund', requestId);
      }
    } else {
      final newCount = req.rejectionCount + 1;
      await ref.update({
        'rejectionCount': FieldValue.increment(1),
        'rejectorUids': FieldValue.arrayUnion([_uid]),
        if (newCount >= threshold) 'status': 'rejected',
      });
    }
  }

  static Future<void> contribute({
    required String subGroupId,
    required String requestId,
    required double amount,
    required String method,
    required String userName,
  }) async {
    final txnId = AppUtils.generateTxnId();
    final contribRef = _db
        .collection('sub_group_fund_requests')
        .doc(subGroupId)
        .collection('requests')
        .doc(requestId)
        .collection('contributions')
        .doc(txnId);

    final requestRef = _db
        .collection('sub_group_fund_requests')
        .doc(subGroupId)
        .collection('requests')
        .doc(requestId);

    final batch = _db.batch();
    batch.set(contribRef, {
      'contributionId': txnId,
      'requestId': requestId,
      'userId': _uid,
      'userName': userName,
      'amount': amount,
      'paymentMethod': method,
      'transactionId': txnId,
      'paidAt': FieldValue.serverTimestamp(),
    });
    batch.update(requestRef, {'collectedAmount': FieldValue.increment(amount)});
    await batch.commit();

    // Check if completed
    final doc = await requestRef.get();
    final req = FundRequestModel.fromDoc(doc);
    if (req.collectedAmount >= req.targetAmount && req.status == 'approved') {
      await requestRef.update({'status': 'completed'});
      await _addActivity(subGroupId, '🎉 Fund Completed!',
          '"${req.title}" fully funded!', 'fund_complete', requestId);
    }
  }

  static Stream<List<SubGroupContribution>> contributionsStream(
      String subGroupId, String requestId) {
    return _db
        .collection('sub_group_fund_requests')
        .doc(subGroupId)
        .collection('requests')
        .doc(requestId)
        .collection('contributions')
        .orderBy('paidAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(SubGroupContribution.fromDoc).toList());
  }

  // ── AUCTIONS ───────────────────────────────────────────────────────────────

  static Stream<List<SubGroupAuction>> auctionsStream(String subGroupId) {
    return _db
        .collection('sub_group_auctions')
        .doc(subGroupId)
        .collection('auctions')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(SubGroupAuction.fromDoc).toList());
  }

  static Stream<List<BidModel>> bidsStream(
      String subGroupId, String auctionId) {
    return _db
        .collection('sub_group_auctions')
        .doc(subGroupId)
        .collection('auctions')
        .doc(auctionId)
        .collection('bids')
        .orderBy('bidTime', descending: true)
        .snapshots()
        .map((s) => s.docs.map(BidModel.fromDoc).toList());
  }

  static Future<String> createAuction({
    required String subGroupId,
    required String itemName,
    required String description,
    required double startingBid,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    final ref = _db
        .collection('sub_group_auctions')
        .doc(subGroupId)
        .collection('auctions')
        .doc();
    await ref.set({
      'auctionId': ref.id,
      'itemName': itemName,
      'description': description,
      'imageUrl': '',
      'startingBid': startingBid,
      'currentHighestBid': 0,
      'currentHighestBidderUid': '',
      'currentHighestBidderName': '',
      'totalBids': 0,
      'status': DateTime.now().isBefore(startTime) ? 'upcoming' : 'active',
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'winnerUid': '',
      'winnerName': '',
      'netPayout': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _addActivity(subGroupId, '🔨 Auction Started',
        '"$itemName" — place your bids!', 'auction', ref.id);
    return ref.id;
  }

  static Future<bool> placeBid({
    required String subGroupId,
    required String auctionId,
    required double amount,
    required String bidderName,
    required String avatarColor,
  }) async {
    final auctionRef = _db
        .collection('sub_group_auctions')
        .doc(subGroupId)
        .collection('auctions')
        .doc(auctionId);
    final doc = await auctionRef.get();
    if (!doc.exists) return false;
    final auction = SubGroupAuction.fromDoc(doc);
    if (!auction.isLive) return false;
    if (amount <= auction.effectiveHighest) return false;

    final bidRef = auctionRef.collection('bids').doc();
    final batch = _db.batch();

    // Mark previous winning bid as not winning
    if (auction.currentHighestBidderUid.isNotEmpty) {
      final prevBids = await auctionRef
          .collection('bids')
          .where('isWinning', isEqualTo: true)
          .get();
      for (final b in prevBids.docs) {
        batch.update(b.reference, {'isWinning': false});
      }
    }

    batch.set(bidRef, {
      'bidId': bidRef.id,
      'auctionId': auctionId,
      'bidderId': _uid,
      'bidderName': bidderName,
      'bidderAvatarColor': avatarColor,
      'bidAmount': amount,
      'isWinning': true,
      'bidTime': FieldValue.serverTimestamp(),
    });

    batch.update(auctionRef, {
      'currentHighestBid': amount,
      'currentHighestBidderUid': _uid,
      'currentHighestBidderName': bidderName,
      'totalBids': FieldValue.increment(1),
    });

    await batch.commit();
    return true;
  }

  static Future<void> closeAuction(String subGroupId, String auctionId,
      double commissionRate, double gstRate) async {
    final auctionRef = _db
        .collection('sub_group_auctions')
        .doc(subGroupId)
        .collection('auctions')
        .doc(auctionId);
    final doc = await auctionRef.get();
    if (!doc.exists) return;
    final auction = SubGroupAuction.fromDoc(doc);

    final gross = auction.currentHighestBid > 0
        ? auction.currentHighestBid
        : auction.startingBid;
    final commission = gross * commissionRate;
    final gst = commission * gstRate;
    final net = gross - commission - gst;

    await auctionRef.update({
      'status': 'closed',
      'winnerUid': auction.currentHighestBidderUid,
      'winnerName': auction.currentHighestBidderName,
      'netPayout': net,
    });

    if (auction.currentHighestBidderName.isNotEmpty) {
      await _addActivity(
        subGroupId,
        '🏆 Auction Winner!',
        '${auction.currentHighestBidderName} won "${auction.itemName}" with a bid of ₹${gross.toStringAsFixed(0)}',
        'auction_winner',
        auctionId,
      );
    }
  }

  // ── LOTTERIES ──────────────────────────────────────────────────────────────

  static Stream<List<LotteryModel>> lotteriesStream(String subGroupId) {
    return _db
        .collection('sub_group_lotteries')
        .doc(subGroupId)
        .collection('lotteries')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(LotteryModel.fromDoc).toList());
  }

  static Future<void> createLottery({
    required String subGroupId,
    required String title,
    required String prizeDescription,
    required double prizeAmount,
    required DateTime drawTime,
    required String creatorName,
  }) async {
    final ref = _db
        .collection('sub_group_lotteries')
        .doc(subGroupId)
        .collection('lotteries')
        .doc();
    await ref.set({
      'lotteryId': ref.id,
      'title': title,
      'prizeDescription': prizeDescription,
      'prizeAmount': prizeAmount,
      'participantUids': [],
      'participantNames': [],
      'participantAvatarColors': [],
      'winnerUid': '',
      'winnerName': '',
      'status': 'open',
      'drawTime': Timestamp.fromDate(drawTime),
      'createdBy': _uid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _addActivity(subGroupId, '🎲 Lottery Created', '"$title" — join now!',
        'lottery', ref.id);
  }

  static Future<void> joinLottery({
    required String subGroupId,
    required String lotteryId,
    required String name,
    required String avatarColor,
  }) async {
    await _db
        .collection('sub_group_lotteries')
        .doc(subGroupId)
        .collection('lotteries')
        .doc(lotteryId)
        .update({
      'participantUids': FieldValue.arrayUnion([_uid]),
      'participantNames': FieldValue.arrayUnion([name]),
      'participantAvatarColors': FieldValue.arrayUnion([avatarColor]),
    });
  }

  static Future<void> drawLotteryWinner(
      String subGroupId, String lotteryId) async {
    final ref = _db
        .collection('sub_group_lotteries')
        .doc(subGroupId)
        .collection('lotteries')
        .doc(lotteryId);
    await ref.update({'status': 'drawing'});

    await Future.delayed(const Duration(seconds: 2));

    final doc = await ref.get();
    final lottery = LotteryModel.fromDoc(doc);
    if (lottery.participantUids.isEmpty) return;

    final idx = Random().nextInt(lottery.participantUids.length);
    final winnerUid = lottery.participantUids[idx];
    final winnerName = lottery.participantNames.length > idx
        ? lottery.participantNames[idx]
        : 'Winner';

    await ref.update({
      'winnerUid': winnerUid,
      'winnerName': winnerName,
      'status': 'completed',
    });

    await _addActivity(
      subGroupId,
      '🎉 Lottery Winner!',
      '$winnerName won "${lottery.title}"! Prize: ₹${lottery.prizeAmount.toStringAsFixed(0)}',
      'lottery_winner',
      lotteryId,
    );
  }

  // ── ANNOUNCEMENTS / ACTIVITY ───────────────────────────────────────────────

  static Stream<List<AnnouncementModel>> announcementsStream(
      String subGroupId) {
    return _db
        .collection('sub_group_activity')
        .doc(subGroupId)
        .collection('events')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((s) => s.docs.map(AnnouncementModel.fromDoc).toList());
  }

  static Future<void> postAnnouncement({
    required String subGroupId,
    required String title,
    required String body,
    required String creatorName,
    bool isPinned = false,
  }) async {
    final ref = _db
        .collection('sub_group_activity')
        .doc(subGroupId)
        .collection('events')
        .doc();
    await ref.set({
      'announcementId': ref.id,
      'title': title,
      'body': body,
      'type': 'announcement',
      'createdBy': _uid,
      'createdByName': creatorName,
      'isPinned': isPinned,
      'relatedId': '',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> togglePin(
      String subGroupId, String announcementId, bool isPinned) async {
    await _db
        .collection('sub_group_activity')
        .doc(subGroupId)
        .collection('events')
        .doc(announcementId)
        .update({'isPinned': isPinned});
  }

  static Future<void> _addActivity(
    String subGroupId,
    String title,
    String body,
    String type,
    String relatedId,
  ) async {
    final ref = _db
        .collection('sub_group_activity')
        .doc(subGroupId)
        .collection('events')
        .doc();
    await ref.set({
      'announcementId': ref.id,
      'title': title,
      'body': body,
      'type': type,
      'createdBy': 'system',
      'createdByName': 'System',
      'isPinned': false,
      'relatedId': relatedId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static String _generateCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rng = Random();
    return List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
  }
}
