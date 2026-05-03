import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  final String messageId;
  final String senderId;
  final String senderName;
  final String senderAvatarColor;
  final String text;
  final String imageUrl;
  final String type;
  final bool isRead;
  final List<String> readByUids;
  final DateTime sentAt;

  MessageModel({
    required this.messageId,
    required this.senderId,
    required this.senderName,
    required this.senderAvatarColor,
    required this.text,
    required this.imageUrl,
    required this.type,
    required this.isRead,
    required this.readByUids,
    required this.sentAt,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      messageId: json['messageId'] ?? '',
      senderId: json['senderId'] ?? '',
      senderName: json['senderName'] ?? '',
      senderAvatarColor: json['senderAvatarColor'] ?? '#3B82F6',
      text: json['text'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      type: json['type'] ?? 'text',
      isRead: json['isRead'] ?? false,
      readByUids: List<String>.from(json['readByUids'] ?? []),
      sentAt: (json['sentAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'messageId': messageId,
      'senderId': senderId,
      'senderName': senderName,
      'senderAvatarColor': senderAvatarColor,
      'text': text,
      'imageUrl': imageUrl,
      'type': type,
      'isRead': isRead,
      'readByUids': readByUids,
      'sentAt': Timestamp.fromDate(sentAt),
    };
  }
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
  final List<PollOptionModel> options;

  PollModel({
    required this.pollId,
    required this.question,
    required this.createdBy,
    required this.createdByName,
    required this.isActive,
    required this.totalVotes,
    required this.endsAt,
    required this.createdAt,
    required this.options,
  });

  factory PollModel.fromJson(Map<String, dynamic> json) {
    return PollModel(
      pollId: json['pollId'] ?? '',
      question: json['question'] ?? '',
      createdBy: json['createdBy'] ?? '',
      createdByName: json['createdByName'] ?? '',
      isActive: json['isActive'] ?? true,
      totalVotes: json['totalVotes'] ?? 0,
      endsAt: (json['endsAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      options: List<PollOptionModel>.from(
        (json['options'] as List?)?.map((x) => PollOptionModel.fromJson(x)) ??
            [],
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pollId': pollId,
      'question': question,
      'createdBy': createdBy,
      'createdByName': createdByName,
      'isActive': isActive,
      'totalVotes': totalVotes,
      'endsAt': Timestamp.fromDate(endsAt),
      'createdAt': Timestamp.fromDate(createdAt),
      'options': options.map((x) => x.toJson()).toList(),
    };
  }
}

class PollOptionModel {
  final String optionId;
  final String text;
  final int voteCount;
  final List<String> voterIds;

  PollOptionModel({
    required this.optionId,
    required this.text,
    required this.voteCount,
    required this.voterIds,
  });

  factory PollOptionModel.fromJson(Map<String, dynamic> json) {
    return PollOptionModel(
      optionId: json['optionId'] ?? '',
      text: json['text'] ?? '',
      voteCount: json['voteCount'] ?? 0,
      voterIds: List<String>.from(json['voterIds'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'optionId': optionId,
      'text': text,
      'voteCount': voteCount,
      'voterIds': voterIds,
    };
  }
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
  final String status;
  final DateTime deadline;
  final DateTime createdAt;

  FundRequestModel({
    required this.requestId,
    required this.title,
    required this.description,
    required this.targetAmount,
    required this.collectedAmount,
    required this.createdBy,
    required this.createdByName,
    required this.approvalCount,
    required this.rejectionCount,
    required this.approverUids,
    required this.rejectorUids,
    required this.status,
    required this.deadline,
    required this.createdAt,
  });

  factory FundRequestModel.fromJson(Map<String, dynamic> json) {
    return FundRequestModel(
      requestId: json['requestId'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      targetAmount: (json['targetAmount'] ?? 0).toDouble(),
      collectedAmount: (json['collectedAmount'] ?? 0).toDouble(),
      createdBy: json['createdBy'] ?? '',
      createdByName: json['createdByName'] ?? '',
      approvalCount: json['approvalCount'] ?? 0,
      rejectionCount: json['rejectionCount'] ?? 0,
      approverUids: List<String>.from(json['approverUids'] ?? []),
      rejectorUids: List<String>.from(json['rejectorUids'] ?? []),
      status: json['status'] ?? 'pending',
      deadline: (json['deadline'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'requestId': requestId,
      'title': title,
      'description': description,
      'targetAmount': targetAmount,
      'collectedAmount': collectedAmount,
      'createdBy': createdBy,
      'createdByName': createdByName,
      'approvalCount': approvalCount,
      'rejectionCount': rejectionCount,
      'approverUids': approverUids,
      'rejectorUids': rejectorUids,
      'status': status,
      'deadline': Timestamp.fromDate(deadline),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

class ContributionModel {
  final String contributionId;
  final String requestId;
  final String userId;
  final String userName;
  final double amount;
  final String paymentMethod;
  final String transactionId;
  final DateTime paidAt;

  ContributionModel({
    required this.contributionId,
    required this.requestId,
    required this.userId,
    required this.userName,
    required this.amount,
    required this.paymentMethod,
    required this.transactionId,
    required this.paidAt,
  });

  factory ContributionModel.fromJson(Map<String, dynamic> json) {
    return ContributionModel(
      contributionId: json['contributionId'] ?? '',
      requestId: json['requestId'] ?? '',
      userId: json['userId'] ?? '',
      userName: json['userName'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      paymentMethod: json['paymentMethod'] ?? 'upi',
      transactionId: json['transactionId'] ?? '',
      paidAt: (json['paidAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'contributionId': contributionId,
      'requestId': requestId,
      'userId': userId,
      'userName': userName,
      'amount': amount,
      'paymentMethod': paymentMethod,
      'transactionId': transactionId,
      'paidAt': Timestamp.fromDate(paidAt),
    };
  }
}
