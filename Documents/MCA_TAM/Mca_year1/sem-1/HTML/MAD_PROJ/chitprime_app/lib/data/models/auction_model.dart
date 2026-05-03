import 'package:cloud_firestore/cloud_firestore.dart';

class AuctionModel {
  final String auctionId;
  final String groupId;
  final String groupName;
  final int cycleNumber;
  final String auctionType;
  final DateTime startTime;
  final DateTime endTime;
  final double totalFund;
  final String winnerUid;
  final String winnerName;
  final double winningBid;
  final String status;
  final String escrowStatus;
  final List<String> lotteryParticipants;
  final DateTime createdAt;

  const AuctionModel({
    required this.auctionId, required this.groupId, required this.groupName,
    required this.cycleNumber, required this.auctionType, required this.startTime,
    required this.endTime, required this.totalFund, this.winnerUid = '',
    this.winnerName = '', this.winningBid = 0, this.status = 'active',
    this.escrowStatus = 'held', this.lotteryParticipants = const [],
    required this.createdAt,
  });

  factory AuctionModel.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    DateTime d(dynamic v) { if (v == null) return DateTime.now(); if (v is Timestamp) return v.toDate(); if (v is String) return DateTime.tryParse(v) ?? DateTime.now(); return DateTime.now(); }
    return AuctionModel(
      auctionId: doc.id,
      groupId: j['groupId'] ?? '',
      groupName: j['groupName'] ?? '',
      cycleNumber: (j['cycleNumber'] as num?)?.toInt() ?? 1,
      auctionType: j['auctionType'] ?? 'auction',
      startTime: d(j['startTime']),
      endTime: d(j['endTime']),
      totalFund: (j['totalFund'] as num?)?.toDouble() ?? 0,
      winnerUid: j['winnerUid'] ?? '',
      winnerName: j['winnerName'] ?? '',
      winningBid: (j['winningBid'] as num?)?.toDouble() ?? 0,
      status: j['status'] ?? 'active',
      escrowStatus: j['escrowStatus'] ?? 'held',
      lotteryParticipants: List<String>.from(j['lotteryParticipants'] ?? []),
      createdAt: d(j['createdAt']),
    );
  }

  bool get isLive => status == 'active' && DateTime.now().isBefore(endTime);
  bool get isOpen => status == 'active';
  double get highestBid => winningBid > 0 ? winningBid : totalFund * 0.5;
  List<dynamic> get bids => [];

  Duration get timeRemaining {
    final diff = endTime.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }
}

class BidModel {
  final String bidId;
  final String auctionId;
  final String userId;
  final String userName;
  final double bidAmount;
  final DateTime bidTime;
  final bool isWinning;

  const BidModel({
    required this.bidId, required this.auctionId, required this.userId,
    required this.userName, required this.bidAmount, required this.bidTime,
    this.isWinning = false,
  });

  factory BidModel.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    return BidModel(
      bidId: doc.id,
      auctionId: j['auctionId'] ?? '',
      userId: j['userId'] ?? '',
      userName: j['userName'] ?? '',
      bidAmount: (j['bidAmount'] as num?)?.toDouble() ?? 0,
      bidTime: (j['bidTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isWinning: j['isWinning'] ?? false,
    );
  }

  factory BidModel.fromMap(String key, Map<dynamic, dynamic> m) => BidModel(
        bidId: key,
        auctionId: m['auctionId']?.toString() ?? '',
        userId: m['userId']?.toString() ?? '',
        userName: m['userName']?.toString() ?? '',
        bidAmount: (m['bidAmount'] as num?)?.toDouble() ?? 0,
        bidTime: m['bidTime'] != null ? DateTime.fromMillisecondsSinceEpoch(m['bidTime'] as int) : DateTime.now(),
        isWinning: m['isWinning'] as bool? ?? false,
      );
}
