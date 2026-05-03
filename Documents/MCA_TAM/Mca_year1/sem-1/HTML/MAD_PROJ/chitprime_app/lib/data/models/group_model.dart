import 'package:cloud_firestore/cloud_firestore.dart';

class GroupModel {
  final String groupId;
  final String groupCode;
  final String groupName;
  final String foremanUid;
  final String foremanName;
  final double monthlyContribution;
  final int totalMembers;
  final int currentMembers;
  final int cycleDuration;
  final int currentCycle;
  final DateTime startDate;
  final String status;
  final double totalFund;
  final double commissionRate;
  final double gstRate;
  final DateTime? nextAuctionDate;
  final int auctionWindowHours;
  final int minCreditScore;
  final String description;
  final bool isPublic;
  final List<String> memberUids;
  final DateTime createdAt;

  const GroupModel({
    required this.groupId,
    required this.groupCode,
    required this.groupName,
    required this.foremanUid,
    this.foremanName = '',
    required this.monthlyContribution,
    required this.totalMembers,
    this.currentMembers = 1,
    this.cycleDuration = 12,
    this.currentCycle = 1,
    required this.startDate,
    this.status = 'active',
    this.commissionRate = 0.03,
    this.gstRate = 0.18,
    this.nextAuctionDate,
    this.auctionWindowHours = 24,
    this.minCreditScore = 0,
    this.description = '',
    this.isPublic = true,
    this.memberUids = const [],
    required this.createdAt,
  }) : totalFund = monthlyContribution * totalMembers;

  factory GroupModel.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    DateTime d(dynamic v) {
      if (v == null) return DateTime.now();
      if (v is Timestamp) return v.toDate();
      if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
      return DateTime.now();
    }
    return GroupModel(
      groupId: j['groupId'] ?? doc.id,
      groupCode: j['groupCode'] ?? '',
      groupName: j['groupName'] ?? '',
      foremanUid: j['foremanUid'] ?? '',
      foremanName: j['foremanName'] ?? '',
      monthlyContribution: (j['monthlyContribution'] as num?)?.toDouble() ?? 0,
      totalMembers: (j['totalMembers'] as num?)?.toInt() ?? 10,
      currentMembers: (j['currentMembers'] as num?)?.toInt() ?? 1,
      cycleDuration: (j['cycleDuration'] as num?)?.toInt() ?? 12,
      currentCycle: (j['currentCycle'] as num?)?.toInt() ?? 1,
      startDate: d(j['startDate']),
      status: j['status'] ?? 'active',
      commissionRate: (j['commissionRate'] as num?)?.toDouble() ?? 0.03,
      gstRate: (j['gstRate'] as num?)?.toDouble() ?? 0.18,
      nextAuctionDate: j['nextAuctionDate'] != null ? d(j['nextAuctionDate']) : null,
      auctionWindowHours: (j['auctionWindowHours'] as num?)?.toInt() ?? 24,
      minCreditScore: (j['minCreditScore'] as num?)?.toInt() ?? 0,
      description: j['description'] ?? '',
      isPublic: j['isPublic'] ?? true,
      memberUids: List<String>.from(j['memberUids'] ?? []),
      createdAt: d(j['createdAt']),
    );
  }

  double get progressPercent => cycleDuration > 0 ? (currentCycle / cycleDuration).clamp(0.0, 1.0) : 0;
  bool get isFull => currentMembers >= totalMembers;
  bool get isActive => status == 'active' || status == 'cycle_in_progress';
}

class MemberModel {
  final String uid;
  final String userName;
  final String role;
  final DateTime joinDate;
  final String paymentStatus;
  final bool isPrizedSubscriber;
  final int creditScore;
  final double totalContributed;
  final bool isAdmin;

  const MemberModel({
    required this.uid,
    required this.userName,
    this.role = 'member',
    required this.joinDate,
    this.paymentStatus = 'pending',
    this.isPrizedSubscriber = false,
    this.creditScore = 650,
    this.totalContributed = 0,
    this.isAdmin = false,
  });

  factory MemberModel.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    return MemberModel(
      uid: doc.id,
      userName: j['userName'] ?? j['name'] ?? '',
      role: j['role'] ?? 'member',
      joinDate: (j['joinDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      paymentStatus: j['paymentStatus'] ?? 'pending',
      isPrizedSubscriber: j['isPrizedSubscriber'] ?? false,
      creditScore: (j['creditScore'] as num?)?.toInt() ?? 650,
      totalContributed: (j['totalContributed'] as num?)?.toDouble() ?? 0,
      isAdmin: j['isAdmin'] ?? false,
    );
  }
}
