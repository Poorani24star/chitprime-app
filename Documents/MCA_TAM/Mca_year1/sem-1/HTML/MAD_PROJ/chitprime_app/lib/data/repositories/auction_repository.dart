import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/auction_model.dart';

class AuctionRepository {
  final _db = FirebaseFirestore.instance;

  Stream<List<AuctionModel>> groupAuctionsStream(String groupId) => _db
      .collection('auctions').where('groupId', isEqualTo: groupId)
      .orderBy('createdAt', descending: true)
      .snapshots().map((s) => s.docs.map(AuctionModel.fromDoc).toList());

  Stream<AuctionModel?> auctionStream(String auctionId) => _db
      .collection('auctions').doc(auctionId).snapshots()
      .map((d) => d.exists ? AuctionModel.fromDoc(d) : null);

  Stream<List<AuctionModel>> activeAuctionsStream() => _db
      .collection('auctions').where('status', isEqualTo: 'active')
      .snapshots().map((s) => s.docs.map(AuctionModel.fromDoc).toList());

  Future<List<AuctionModel>> getGroupAuctions(String groupId) async {
    final s = await _db.collection('auctions').where('groupId', isEqualTo: groupId).orderBy('createdAt', descending: true).get();
    return s.docs.map(AuctionModel.fromDoc).toList();
  }

  Future<AuctionModel?> getActiveAuction(String groupId) async {
    final s = await _db.collection('auctions').where('groupId', isEqualTo: groupId).where('status', isEqualTo: 'active').limit(1).get();
    return s.docs.isEmpty ? null : AuctionModel.fromDoc(s.docs.first);
  }

  Future<String> openAuction(String groupId) async {
    final groupDoc = await _db.collection('groups').doc(groupId).get();
    final groupName = groupDoc.data()?['groupName'] ?? '';
    final totalFund = (groupDoc.data()?['totalFund'] as num?)?.toDouble() ?? 0;
    final cycleNumber = (groupDoc.data()?['currentCycle'] as num?)?.toInt() ?? 1;
    final windowHours = (groupDoc.data()?['auctionWindowHours'] as num?)?.toInt() ?? 24;
    final now = DateTime.now();
    final ref = _db.collection('auctions').doc();
    await ref.set({'auctionId': ref.id, 'groupId': groupId, 'groupName': groupName, 'cycleNumber': cycleNumber, 'auctionType': groupDoc.data()?['fundType'] ?? 'auction', 'startTime': Timestamp.fromDate(now), 'endTime': Timestamp.fromDate(now.add(Duration(hours: windowHours))), 'totalFund': totalFund, 'winnerUid': '', 'winnerName': '', 'winningBid': 0, 'status': 'active', 'escrowStatus': 'held', 'lotteryParticipants': [], 'bids': [], 'createdAt': FieldValue.serverTimestamp()});
    // Notify all members
    final members = await _db.collection('groups').doc(groupId).collection('members').get();
    final batch = _db.batch();
    for (final m in members.docs) {
      final nRef = _db.collection('notifications').doc();
      batch.set(nRef, {'toUid': m.id, 'fromUid': 'system', 'type': 'auction', 'title': '🔨 Auction Started!', 'message': 'Cycle $cycleNumber auction for $groupName is now live!', 'isRead': false, 'relatedId': ref.id, 'actionRoute': '/auction/${ref.id}', 'createdAt': FieldValue.serverTimestamp()});
    }
    await batch.commit();
    return ref.id;
  }

  Future<bool> placeBid({required String auctionId, required String userId, required String userName, required double amount}) async {
    final auctionDoc = await _db.collection('auctions').doc(auctionId).get();
    if (!auctionDoc.exists) return false;
    final currentHighest = (auctionDoc.data()?['winningBid'] as num?)?.toDouble() ?? 0;
    if (amount <= currentHighest) return false;
    final bidId = 'bid_${DateTime.now().millisecondsSinceEpoch}';
    final batch = _db.batch();
    batch.set(_db.collection('auctions').doc(auctionId).collection('bids').doc(bidId), {'bidId': bidId, 'auctionId': auctionId, 'userId': userId, 'userName': userName, 'bidAmount': amount, 'bidTime': FieldValue.serverTimestamp(), 'isWinning': true});
    batch.update(_db.collection('auctions').doc(auctionId), {'winningBid': amount, 'winnerUid': userId, 'winnerName': userName});
    await batch.commit();
    // Notify previous highest bidder
    final prevUid = auctionDoc.data()?['winnerUid'] ?? '';
    if (prevUid.isNotEmpty && prevUid != userId) {
      await _db.collection('notifications').add({'toUid': prevUid, 'fromUid': 'system', 'type': 'auction', 'title': '⚠️ You\'ve been outbid!', 'message': 'New bid: ₹${amount.toStringAsFixed(0)}', 'isRead': false, 'relatedId': auctionId, 'actionRoute': '/auction/$auctionId', 'createdAt': FieldValue.serverTimestamp()});
    }
    return true;
  }

  Future<String> closeAuctionAndSelectWinner(String auctionId) async {
    final auctionDoc = await _db.collection('auctions').doc(auctionId).get();
    final d = auctionDoc.data()!;
    final winnerUid = d['winnerUid'] ?? '';
    final winnerName = d['winnerName'] ?? '';
    final winningBid = (d['winningBid'] as num?)?.toDouble() ?? 0;
    final totalFund = (d['totalFund'] as num?)?.toDouble() ?? 0;
    final groupId = d['groupId'] ?? '';
    final commission = totalFund * 0.03;
    final gst = commission * 0.18;
    final net = totalFund - commission - gst;
    await _db.collection('auctions').doc(auctionId).update({'status': 'closed', 'winnerUid': winnerUid, 'winnerName': winnerName, 'winningBid': winningBid});
    final payoutRef = _db.collection('payouts').doc();
    await payoutRef.set({'payoutId': payoutRef.id, 'groupId': groupId, 'groupName': d['groupName'] ?? '', 'winnerUid': winnerUid, 'winnerName': winnerName, 'auctionId': auctionId, 'cycleNumber': d['cycleNumber'] ?? 1, 'grossAmount': totalFund, 'platformCommission': commission, 'gstAmount': gst, 'netPayout': net, 'escrowStatus': 'held', 'status': 'pending', 'confirmedByForeman': false, 'createdAt': FieldValue.serverTimestamp()});
    // Notify all members
    final members = await _db.collection('groups').doc(groupId).collection('members').get();
    final batch = _db.batch();
    for (final m in members.docs) {
      final nRef = _db.collection('notifications').doc();
      batch.set(nRef, {'toUid': m.id, 'fromUid': 'system', 'type': 'auction', 'title': '🏆 Winner Announced!', 'message': '$winnerName won Cycle ${d['cycleNumber']} for ${d['groupName']}!', 'isRead': false, 'relatedId': auctionId, 'actionRoute': '/winner/$auctionId', 'createdAt': FieldValue.serverTimestamp()});
    }
    await batch.commit();
    return payoutRef.id;
  }
}
