import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  final String messageId;
  final String senderId;
  final String senderName;
  final String senderAvatarColor;
  final String text;
  final String imageUrl;
  final String type; // text | image | announcement | system
  final List<String> readByUids;
  final DateTime sentAt;

  const ChatMessage({
    required this.messageId,
    required this.senderId,
    required this.senderName,
    this.senderAvatarColor = '#1E3A8A',
    this.text = '',
    this.imageUrl = '',
    this.type = 'text',
    this.readByUids = const [],
    required this.sentAt,
  });

  factory ChatMessage.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    return ChatMessage(
      messageId: doc.id,
      senderId: j['senderId'] ?? '',
      senderName: j['senderName'] ?? '',
      senderAvatarColor: j['senderAvatarColor'] ?? '#1E3A8A',
      text: j['text'] ?? '',
      imageUrl: j['imageUrl'] ?? '',
      type: j['type'] ?? 'text',
      readByUids: List<String>.from(j['readByUids'] ?? []),
      sentAt: (j['sentAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'messageId': messageId,
        'senderId': senderId,
        'senderName': senderName,
        'senderAvatarColor': senderAvatarColor,
        'text': text,
        'imageUrl': imageUrl,
        'type': type,
        'readByUids': readByUids,
        'sentAt': FieldValue.serverTimestamp(),
      };
}

class PollModel {
  final String pollId;
  final String question;
  final String createdBy;
  final String createdByName;
  final bool isActive;
  final int totalVotes;
  final DateTime endsAt;
  final DateTime createdAt;
  final List<PollOption> options;

  const PollModel({
    required this.pollId,
    required this.question,
    required this.createdBy,
    required this.createdByName,
    this.isActive = true,
    this.totalVotes = 0,
    required this.endsAt,
    required this.createdAt,
    this.options = const [],
  });

  factory PollModel.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    final opts = (j['options'] as List<dynamic>? ?? [])
        .map((o) => PollOption.fromJson(o as Map<String, dynamic>))
        .toList();
    return PollModel(
      pollId: doc.id,
      question: j['question'] ?? '',
      createdBy: j['createdBy'] ?? '',
      createdByName: j['createdByName'] ?? '',
      isActive: j['isActive'] ?? true,
      totalVotes: (j['totalVotes'] as num?)?.toInt() ?? 0,
      endsAt: (j['endsAt'] as Timestamp?)?.toDate() ??
          DateTime.now().add(const Duration(days: 1)),
      createdAt: (j['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      options: opts,
    );
  }

  bool hasVoted(String uid) => options.any((o) => o.voterIds.contains(uid));
  String? votedOptionId(String uid) {
    for (final o in options) {
      if (o.voterIds.contains(uid)) return o.optionId;
    }
    return null;
  }
}

class PollOption {
  final String optionId;
  final String text;
  final int voteCount;
  final List<String> voterIds;

  const PollOption({
    required this.optionId,
    required this.text,
    this.voteCount = 0,
    this.voterIds = const [],
  });

  factory PollOption.fromJson(Map<String, dynamic> j) => PollOption(
        optionId: j['optionId'] ?? '',
        text: j['text'] ?? '',
        voteCount: (j['voteCount'] as num?)?.toInt() ?? 0,
        voterIds: List<String>.from(j['voterIds'] ?? []),
      );

  Map<String, dynamic> toJson() => {
        'optionId': optionId,
        'text': text,
        'voteCount': voteCount,
        'voterIds': voterIds,
      };
}

class FundRequestModel {
  final String requestId;
  final String title;
  final String description;
  final double targetAmount;
  final double collectedAmount;
  final String createdBy;
  final String createdByName;
  final int approvalCount;
  final int rejectionCount;
  final List<String> approverUids;
  final List<String> rejectorUids;
  final String status; // pending | approved | completed | rejected
  final DateTime deadline;
  final DateTime createdAt;

  const FundRequestModel({
    required this.requestId,
    required this.title,
    this.description = '',
    required this.targetAmount,
    this.collectedAmount = 0,
    required this.createdBy,
    required this.createdByName,
    this.approvalCount = 0,
    this.rejectionCount = 0,
    this.approverUids = const [],
    this.rejectorUids = const [],
    this.status = 'pending',
    required this.deadline,
    required this.createdAt,
  });

  factory FundRequestModel.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    return FundRequestModel(
      requestId: doc.id,
      title: j['title'] ?? '',
      description: j['description'] ?? '',
      targetAmount: (j['targetAmount'] as num?)?.toDouble() ?? 0,
      collectedAmount: (j['collectedAmount'] as num?)?.toDouble() ?? 0,
      createdBy: j['createdBy'] ?? '',
      createdByName: j['createdByName'] ?? '',
      approvalCount: (j['approvalCount'] as num?)?.toInt() ?? 0,
      rejectionCount: (j['rejectionCount'] as num?)?.toInt() ?? 0,
      approverUids: List<String>.from(j['approverUids'] ?? []),
      rejectorUids: List<String>.from(j['rejectorUids'] ?? []),
      status: j['status'] ?? 'pending',
      deadline: (j['deadline'] as Timestamp?)?.toDate() ??
          DateTime.now().add(const Duration(days: 7)),
      createdAt: (j['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  double get progressPercent =>
      targetAmount > 0 ? (collectedAmount / targetAmount).clamp(0.0, 1.0) : 0;
  bool hasVoted(String uid) =>
      approverUids.contains(uid) || rejectorUids.contains(uid);
  bool hasApproved(String uid) => approverUids.contains(uid);
}

class SubGroupContribution {
  final String contributionId;
  final String requestId;
  final String userId;
  final String userName;
  final double amount;
  final String paymentMethod;
  final String transactionId;
  final DateTime paidAt;

  const SubGroupContribution({
    required this.contributionId,
    required this.requestId,
    required this.userId,
    required this.userName,
    required this.amount,
    this.paymentMethod = 'UPI',
    this.transactionId = '',
    required this.paidAt,
  });

  factory SubGroupContribution.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    return SubGroupContribution(
      contributionId: doc.id,
      requestId: j['requestId'] ?? '',
      userId: j['userId'] ?? '',
      userName: j['userName'] ?? '',
      amount: (j['amount'] as num?)?.toDouble() ?? 0,
      paymentMethod: j['paymentMethod'] ?? 'UPI',
      transactionId: j['transactionId'] ?? '',
      paidAt: (j['paidAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class SubGroupAuction {
  final String auctionId;
  final String itemName;
  final String description;
  final String imageUrl;
  final double startingBid;
  final double currentHighestBid;
  final String currentHighestBidderUid;
  final String currentHighestBidderName;
  final int totalBids;
  final String status; // upcoming | active | closed | settled
  final DateTime startTime;
  final DateTime endTime;
  final String winnerUid;
  final String winnerName;
  final double netPayout;
  final DateTime createdAt;

  const SubGroupAuction({
    required this.auctionId,
    required this.itemName,
    this.description = '',
    this.imageUrl = '',
    required this.startingBid,
    this.currentHighestBid = 0,
    this.currentHighestBidderUid = '',
    this.currentHighestBidderName = '',
    this.totalBids = 0,
    this.status = 'upcoming',
    required this.startTime,
    required this.endTime,
    this.winnerUid = '',
    this.winnerName = '',
    this.netPayout = 0,
    required this.createdAt,
  });

  factory SubGroupAuction.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    return SubGroupAuction(
      auctionId: doc.id,
      itemName: j['itemName'] ?? '',
      description: j['description'] ?? '',
      imageUrl: j['imageUrl'] ?? '',
      startingBid: (j['startingBid'] as num?)?.toDouble() ?? 0,
      currentHighestBid: (j['currentHighestBid'] as num?)?.toDouble() ?? 0,
      currentHighestBidderUid: j['currentHighestBidderUid'] ?? '',
      currentHighestBidderName: j['currentHighestBidderName'] ?? '',
      totalBids: (j['totalBids'] as num?)?.toInt() ?? 0,
      status: j['status'] ?? 'upcoming',
      startTime: (j['startTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endTime: (j['endTime'] as Timestamp?)?.toDate() ??
          DateTime.now().add(const Duration(hours: 24)),
      winnerUid: j['winnerUid'] ?? '',
      winnerName: j['winnerName'] ?? '',
      netPayout: (j['netPayout'] as num?)?.toDouble() ?? 0,
      createdAt: (j['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  bool get isLive => status == 'active' && DateTime.now().isBefore(endTime);
  Duration get timeRemaining => endTime.isAfter(DateTime.now())
      ? endTime.difference(DateTime.now())
      : Duration.zero;
  double get effectiveHighest =>
      currentHighestBid > 0 ? currentHighestBid : startingBid;
}

class BidModel {
  final String bidId;
  final String auctionId;
  final String bidderId;
  final String bidderName;
  final String bidderAvatarColor;
  final double bidAmount;
  final bool isWinning;
  final DateTime bidTime;

  const BidModel({
    required this.bidId,
    required this.auctionId,
    required this.bidderId,
    required this.bidderName,
    this.bidderAvatarColor = '#1E3A8A',
    required this.bidAmount,
    this.isWinning = false,
    required this.bidTime,
  });

  factory BidModel.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    return BidModel(
      bidId: doc.id,
      auctionId: j['auctionId'] ?? '',
      bidderId: j['bidderId'] ?? '',
      bidderName: j['bidderName'] ?? '',
      bidderAvatarColor: j['bidderAvatarColor'] ?? '#1E3A8A',
      bidAmount: (j['bidAmount'] as num?)?.toDouble() ?? 0,
      isWinning: j['isWinning'] ?? false,
      bidTime: (j['bidTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  String get anonymisedName {
    if (bidderName.isEmpty) return '***';
    final parts = bidderName.split(' ');
    final first = parts.first;
    final last = parts.length > 1 ? parts.last : '';
    final firstChar = first.isNotEmpty ? first[0] : '';
    final lastChar = last.isNotEmpty ? last[last.length - 1] : '';
    return '$firstChar***$lastChar';
  }
}

class LotteryModel {
  final String lotteryId;
  final String title;
  final String prizeDescription;
  final double prizeAmount;
  final List<String> participantUids;
  final List<String> participantNames;
  final List<String> participantAvatarColors;
  final String winnerUid;
  final String winnerName;
  final String status; // open | drawing | completed
  final DateTime drawTime;
  final String createdBy;
  final DateTime createdAt;

  const LotteryModel({
    required this.lotteryId,
    required this.title,
    this.prizeDescription = '',
    this.prizeAmount = 0,
    this.participantUids = const [],
    this.participantNames = const [],
    this.participantAvatarColors = const [],
    this.winnerUid = '',
    this.winnerName = '',
    this.status = 'open',
    required this.drawTime,
    required this.createdBy,
    required this.createdAt,
  });

  factory LotteryModel.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    return LotteryModel(
      lotteryId: doc.id,
      title: j['title'] ?? '',
      prizeDescription: j['prizeDescription'] ?? '',
      prizeAmount: (j['prizeAmount'] as num?)?.toDouble() ?? 0,
      participantUids: List<String>.from(j['participantUids'] ?? []),
      participantNames: List<String>.from(j['participantNames'] ?? []),
      participantAvatarColors:
          List<String>.from(j['participantAvatarColors'] ?? []),
      winnerUid: j['winnerUid'] ?? '',
      winnerName: j['winnerName'] ?? '',
      status: j['status'] ?? 'open',
      drawTime: (j['drawTime'] as Timestamp?)?.toDate() ??
          DateTime.now().add(const Duration(days: 7)),
      createdBy: j['createdBy'] ?? '',
      createdAt: (j['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  bool isParticipating(String uid) => participantUids.contains(uid);
}

class AnnouncementModel {
  final String announcementId;
  final String title;
  final String body;
  final String
      type; // announcement | fund_complete | auction_winner | lottery_winner | system
  final String createdBy;
  final String createdByName;
  final bool isPinned;
  final String relatedId;
  final DateTime createdAt;

  const AnnouncementModel({
    required this.announcementId,
    required this.title,
    required this.body,
    this.type = 'announcement',
    required this.createdBy,
    required this.createdByName,
    this.isPinned = false,
    this.relatedId = '',
    required this.createdAt,
  });

  factory AnnouncementModel.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    return AnnouncementModel(
      announcementId: doc.id,
      title: j['title'] ?? '',
      body: j['body'] ?? '',
      type: j['type'] ?? 'announcement',
      createdBy: j['createdBy'] ?? '',
      createdByName: j['createdByName'] ?? '',
      isPinned: j['isPinned'] ?? false,
      relatedId: j['relatedId'] ?? '',
      createdAt: (j['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
