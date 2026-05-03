import 'package:cloud_firestore/cloud_firestore.dart';

class AuctionModel {
  final String auctionId;
  final String itemName;
  final String description;
  final String imageUrl;
  final double startingBid;
  final double currentHighestBid;
  final String currentHighestBidderUid;
  final String currentHighestBidderName;
  final int totalBids;
  final String status;
  final DateTime startTime;
  final DateTime endTime;
  final String winnerUid;
  final String winnerName;
  final double netPayout;
  final DateTime createdAt;

  AuctionModel({
    required this.auctionId,
    required this.itemName,
    required this.description,
    required this.imageUrl,
    required this.startingBid,
    required this.currentHighestBid,
    required this.currentHighestBidderUid,
    required this.currentHighestBidderName,
    required this.totalBids,
    required this.status,
    required this.startTime,
    required this.endTime,
    required this.winnerUid,
    required this.winnerName,
    required this.netPayout,
    required this.createdAt,
  });

  factory AuctionModel.fromJson(Map<String, dynamic> json) {
    return AuctionModel(
      auctionId: json['auctionId'] ?? '',
      itemName: json['itemName'] ?? '',
      description: json['description'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      startingBid: (json['startingBid'] ?? 0).toDouble(),
      currentHighestBid: (json['currentHighestBid'] ?? 0).toDouble(),
      currentHighestBidderUid: json['currentHighestBidderUid'] ?? '',
      currentHighestBidderName: json['currentHighestBidderName'] ?? '',
      totalBids: json['totalBids'] ?? 0,
      status: json['status'] ?? 'upcoming',
      startTime: (json['startTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endTime: (json['endTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      winnerUid: json['winnerUid'] ?? '',
      winnerName: json['winnerName'] ?? '',
      netPayout: (json['netPayout'] ?? 0).toDouble(),
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'auctionId': auctionId,
      'itemName': itemName,
      'description': description,
      'imageUrl': imageUrl,
      'startingBid': startingBid,
      'currentHighestBid': currentHighestBid,
      'currentHighestBidderUid': currentHighestBidderUid,
      'currentHighestBidderName': currentHighestBidderName,
      'totalBids': totalBids,
      'status': status,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'winnerUid': winnerUid,
      'winnerName': winnerName,
      'netPayout': netPayout,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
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

  BidModel({
    required this.bidId,
    required this.auctionId,
    required this.bidderId,
    required this.bidderName,
    required this.bidderAvatarColor,
    required this.bidAmount,
    required this.isWinning,
    required this.bidTime,
  });

  factory BidModel.fromJson(Map<String, dynamic> json) {
    return BidModel(
      bidId: json['bidId'] ?? '',
      auctionId: json['auctionId'] ?? '',
      bidderId: json['bidderId'] ?? '',
      bidderName: json['bidderName'] ?? '',
      bidderAvatarColor: json['bidderAvatarColor'] ?? '#3B82F6',
      bidAmount: (json['bidAmount'] ?? 0).toDouble(),
      isWinning: json['isWinning'] ?? false,
      bidTime: (json['bidTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bidId': bidId,
      'auctionId': auctionId,
      'bidderId': bidderId,
      'bidderName': bidderName,
      'bidderAvatarColor': bidderAvatarColor,
      'bidAmount': bidAmount,
      'isWinning': isWinning,
      'bidTime': Timestamp.fromDate(bidTime),
    };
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
  final String status;
  final DateTime drawTime;
  final String createdBy;
  final DateTime createdAt;

  LotteryModel({
    required this.lotteryId,
    required this.title,
    required this.prizeDescription,
    required this.prizeAmount,
    required this.participantUids,
    required this.participantNames,
    required this.participantAvatarColors,
    required this.winnerUid,
    required this.winnerName,
    required this.status,
    required this.drawTime,
    required this.createdBy,
    required this.createdAt,
  });

  factory LotteryModel.fromJson(Map<String, dynamic> json) {
    return LotteryModel(
      lotteryId: json['lotteryId'] ?? '',
      title: json['title'] ?? '',
      prizeDescription: json['prizeDescription'] ?? '',
      prizeAmount: (json['prizeAmount'] ?? 0).toDouble(),
      participantUids: List<String>.from(json['participantUids'] ?? []),
      participantNames: List<String>.from(json['participantNames'] ?? []),
      participantAvatarColors:
          List<String>.from(json['participantAvatarColors'] ?? []),
      winnerUid: json['winnerUid'] ?? '',
      winnerName: json['winnerName'] ?? '',
      status: json['status'] ?? 'open',
      drawTime: (json['drawTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: json['createdBy'] ?? '',
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'lotteryId': lotteryId,
      'title': title,
      'prizeDescription': prizeDescription,
      'prizeAmount': prizeAmount,
      'participantUids': participantUids,
      'participantNames': participantNames,
      'participantAvatarColors': participantAvatarColors,
      'winnerUid': winnerUid,
      'winnerName': winnerName,
      'status': status,
      'drawTime': Timestamp.fromDate(drawTime),
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

class AnnouncementModel {
  final String announcementId;
  final String title;
  final String body;
  final String type;
  final String createdBy;
  final String createdByName;
  final bool isPinned;
  final String relatedId;
  final DateTime createdAt;

  AnnouncementModel({
    required this.announcementId,
    required this.title,
    required this.body,
    required this.type,
    required this.createdBy,
    required this.createdByName,
    required this.isPinned,
    required this.relatedId,
    required this.createdAt,
  });

  factory AnnouncementModel.fromJson(Map<String, dynamic> json) {
    return AnnouncementModel(
      announcementId: json['announcementId'] ?? '',
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      type: json['type'] ?? 'announcement',
      createdBy: json['createdBy'] ?? '',
      createdByName: json['createdByName'] ?? '',
      isPinned: json['isPinned'] ?? false,
      relatedId: json['relatedId'] ?? '',
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'announcementId': announcementId,
      'title': title,
      'body': body,
      'type': type,
      'createdBy': createdBy,
      'createdByName': createdByName,
      'isPinned': isPinned,
      'relatedId': relatedId,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

class NotificationModel {
  final String notificationId;
  final String title;
  final String body;
  final String type;
  final bool isRead;
  final String actionRoute;
  final String relatedId;
  final DateTime createdAt;

  NotificationModel({
    required this.notificationId,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.actionRoute,
    required this.relatedId,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      notificationId: json['notificationId'] ?? '',
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      type: json['type'] ?? '',
      isRead: json['isRead'] ?? false,
      actionRoute: json['actionRoute'] ?? '',
      relatedId: json['relatedId'] ?? '',
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'notificationId': notificationId,
      'title': title,
      'body': body,
      'type': type,
      'isRead': isRead,
      'actionRoute': actionRoute,
      'relatedId': relatedId,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

// ─── ESCROW MODEL ───────────────────────────────────────────────────────────
class EscrowModel {
  final String escrowId;
  final String groupId;
  final String groupName;
  final String memberUid;
  final String memberName;
  final double amount;
  // held | released | refunded
  final String status;
  final String relatedAuctionId;
  final String relatedLotteryId;
  final DateTime createdAt;
  final DateTime? releasedAt;

  EscrowModel({
    required this.escrowId,
    required this.groupId,
    required this.groupName,
    required this.memberUid,
    required this.memberName,
    required this.amount,
    required this.status,
    this.relatedAuctionId = '',
    this.relatedLotteryId = '',
    required this.createdAt,
    this.releasedAt,
  });

  factory EscrowModel.fromJson(Map<String, dynamic> json) {
    return EscrowModel(
      escrowId: json['escrowId'] ?? '',
      groupId: json['groupId'] ?? '',
      groupName: json['groupName'] ?? '',
      memberUid: json['memberUid'] ?? '',
      memberName: json['memberName'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      status: json['status'] ?? 'held',
      relatedAuctionId: json['relatedAuctionId'] ?? '',
      relatedLotteryId: json['relatedLotteryId'] ?? '',
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      releasedAt: (json['releasedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'escrowId': escrowId,
      'groupId': groupId,
      'groupName': groupName,
      'memberUid': memberUid,
      'memberName': memberName,
      'amount': amount,
      'status': status,
      'relatedAuctionId': relatedAuctionId,
      'relatedLotteryId': relatedLotteryId,
      'createdAt': Timestamp.fromDate(createdAt),
      'releasedAt': releasedAt != null ? Timestamp.fromDate(releasedAt!) : null,
    };
  }

  bool get isHeld => status == 'held';
  bool get isReleased => status == 'released';
}
