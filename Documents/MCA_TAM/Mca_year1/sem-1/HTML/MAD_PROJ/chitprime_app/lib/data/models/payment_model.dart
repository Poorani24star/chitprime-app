import 'package:cloud_firestore/cloud_firestore.dart';

class ContributionModel {
  final String contributionId;
  final String groupId;
  final String groupName;
  final String userId;
  final String userName;
  final double amount;
  final int cycleNumber;
  final DateTime? paymentDate;
  final String paymentMethod;
  final String transactionId;
  final String status;
  final DateTime dueDate;

  const ContributionModel({
    required this.contributionId, required this.groupId, required this.groupName,
    required this.userId, this.userName = '', required this.amount,
    required this.cycleNumber, this.paymentDate, required this.paymentMethod,
    required this.transactionId, required this.status, required this.dueDate,
  });

  factory ContributionModel.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    DateTime? d(dynamic v) { if (v == null) return null; if (v is Timestamp) return v.toDate(); if (v is String) return DateTime.tryParse(v); return null; }
    DateTime dr(dynamic v) { if (v == null) return DateTime.now(); if (v is Timestamp) return v.toDate(); if (v is String) return DateTime.tryParse(v) ?? DateTime.now(); return DateTime.now(); }
    return ContributionModel(
      contributionId: doc.id,
      groupId: j['groupId'] ?? j['group_id'] ?? '',
      groupName: j['groupName'] ?? j['group_name'] ?? '',
      userId: j['userId'] ?? j['user_id'] ?? '',
      userName: j['userName'] ?? j['user_name'] ?? '',
      amount: (j['amount'] as num?)?.toDouble() ?? 0,
      cycleNumber: (j['cycleNumber'] ?? j['cycle_number'] as num?)?.toInt() ?? 1,
      paymentDate: d(j['paymentDate'] ?? j['payment_date']),
      paymentMethod: j['paymentMethod'] ?? j['payment_method'] ?? '',
      transactionId: j['transactionId'] ?? j['transaction_id'] ?? '',
      status: j['status'] ?? 'pending',
      dueDate: dr(j['dueDate'] ?? j['due_date']),
    );
  }

  factory ContributionModel.fromJson(Map<String, dynamic> j) {
    DateTime? d(dynamic v) { if (v == null) return null; if (v is Timestamp) return v.toDate(); if (v is String) return DateTime.tryParse(v); return null; }
    DateTime dr(dynamic v) { if (v == null) return DateTime.now(); if (v is Timestamp) return v.toDate(); if (v is String) return DateTime.tryParse(v) ?? DateTime.now(); return DateTime.now(); }
    return ContributionModel(
      contributionId: j['contribution_id'] ?? j['contributionId'] ?? '',
      groupId: j['group_id'] ?? j['groupId'] ?? '',
      groupName: j['group_name'] ?? j['groupName'] ?? '',
      userId: j['user_id'] ?? j['userId'] ?? '',
      userName: j['user_name'] ?? j['userName'] ?? '',
      amount: (j['amount'] as num?)?.toDouble() ?? 0,
      cycleNumber: (j['cycle_number'] ?? j['cycleNumber'] as num?)?.toInt() ?? 1,
      paymentDate: d(j['payment_date'] ?? j['paymentDate']),
      paymentMethod: j['payment_method'] ?? j['paymentMethod'] ?? '',
      transactionId: j['transaction_id'] ?? j['transactionId'] ?? '',
      status: j['status'] ?? 'pending',
      dueDate: dr(j['due_date'] ?? j['dueDate']),
    );
  }
}

class PayoutModel {
  final String payoutId;
  final String groupId;
  final String groupName;
  final String userId;
  final String userName;
  final int cycleNumber;
  final double grossAmount;
  final double platformFee;
  final double gstAmount;
  final double netPayout;
  final String transactionId;
  final DateTime payoutDate;
  final String status;

  const PayoutModel({
    required this.payoutId, required this.groupId, required this.groupName,
    required this.userId, required this.userName, required this.cycleNumber,
    required this.grossAmount, required this.platformFee, required this.gstAmount,
    required this.netPayout, required this.transactionId, required this.payoutDate,
    required this.status,
  });

  factory PayoutModel.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    DateTime d(dynamic v) { if (v == null) return DateTime.now(); if (v is Timestamp) return v.toDate(); if (v is String) return DateTime.tryParse(v) ?? DateTime.now(); return DateTime.now(); }
    return PayoutModel(
      payoutId: doc.id,
      groupId: j['groupId'] ?? '', groupName: j['groupName'] ?? '',
      userId: j['winnerUid'] ?? j['userId'] ?? '',
      userName: j['winnerName'] ?? j['userName'] ?? '',
      cycleNumber: (j['cycleNumber'] as num?)?.toInt() ?? 1,
      grossAmount: (j['grossAmount'] as num?)?.toDouble() ?? 0,
      platformFee: (j['platformCommission'] ?? j['platformFee'] as num?)?.toDouble() ?? 0,
      gstAmount: (j['gstAmount'] as num?)?.toDouble() ?? 0,
      netPayout: (j['netPayout'] as num?)?.toDouble() ?? 0,
      transactionId: j['transactionId'] ?? j['payoutId'] ?? doc.id,
      payoutDate: d(j['payoutDate'] ?? j['createdAt']),
      status: j['status'] ?? 'pending',
    );
  }

  factory PayoutModel.fromJson(Map<String, dynamic> j) => PayoutModel(
        payoutId: j['payout_id'] ?? '', groupId: j['group_id'] ?? '',
        groupName: j['group_name'] ?? '', userId: j['user_id'] ?? '',
        userName: j['user_name'] ?? '', cycleNumber: j['cycle_number'] ?? 1,
        grossAmount: (j['gross_amount'] ?? 0).toDouble(),
        platformFee: (j['platform_fee'] ?? 0).toDouble(),
        gstAmount: (j['gst_amount'] ?? 0).toDouble(),
        netPayout: (j['net_payout'] ?? 0).toDouble(),
        transactionId: j['transaction_id'] ?? '',
        payoutDate: DateTime.tryParse(j['payout_date'] ?? '') ?? DateTime.now(),
        status: j['status'] ?? 'pending',
      );
}
