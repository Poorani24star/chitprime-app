import 'package:cloud_firestore/cloud_firestore.dart';

class SubGroupModel {
  final String subGroupId;
  final String parentGroupId;
  final String subGroupCode;
  final String subGroupName;
  final String description;
  final String adminUid;
  final String adminName;
  final String fundType; // auction | lottery | on_request | festival
  final double monthlyContribution;
  final int totalMembers;
  final int currentMembers;
  final int cycleDuration;
  final int currentCycle;
  final double commissionRate;
  final double gstRate;
  final String status; // active | paused | completed
  final DateTime? nextEventDate;
  final int auctionWindowHours;
  final List<String> memberUids;
  final DateTime createdAt;

  const SubGroupModel({
    required this.subGroupId,
    required this.parentGroupId,
    required this.subGroupCode,
    required this.subGroupName,
    this.description = '',
    required this.adminUid,
    this.adminName = '',
    this.fundType = 'auction',
    required this.monthlyContribution,
    required this.totalMembers,
    this.currentMembers = 1,
    this.cycleDuration = 12,
    this.currentCycle = 1,
    this.commissionRate = 0.03,
    this.gstRate = 0.18,
    this.status = 'active',
    this.nextEventDate,
    this.auctionWindowHours = 24,
    this.memberUids = const [],
    required this.createdAt,
  });

  factory SubGroupModel.fromJson(Map<String, dynamic> j) => SubGroupModel(
        subGroupId: j['subGroupId'] ?? '',
        parentGroupId: j['parentGroupId'] ?? '',
        subGroupCode: j['subGroupCode'] ?? '',
        subGroupName: j['subGroupName'] ?? '',
        description: j['description'] ?? '',
        adminUid: j['adminUid'] ?? '',
        adminName: j['adminName'] ?? '',
        fundType: j['fundType'] ?? 'auction',
        monthlyContribution:
            (j['monthlyContribution'] as num?)?.toDouble() ?? 0,
        totalMembers: (j['totalMembers'] as num?)?.toInt() ?? 10,
        currentMembers: (j['currentMembers'] as num?)?.toInt() ?? 1,
        cycleDuration: (j['cycleDuration'] as num?)?.toInt() ?? 12,
        currentCycle: (j['currentCycle'] as num?)?.toInt() ?? 1,
        commissionRate: (j['commissionRate'] as num?)?.toDouble() ?? 0.03,
        gstRate: (j['gstRate'] as num?)?.toDouble() ?? 0.18,
        status: j['status'] ?? 'active',
        nextEventDate: (j['nextEventDate'] as Timestamp?)?.toDate(),
        auctionWindowHours: (j['auctionWindowHours'] as num?)?.toInt() ?? 24,
        memberUids: List<String>.from(j['memberUids'] ?? []),
        createdAt: (j['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );

  factory SubGroupModel.fromDoc(DocumentSnapshot doc) {
    final data = Map<String, dynamic>.from(doc.data() as Map);
    data['subGroupId'] = doc.id;
    return SubGroupModel.fromJson(data);
  }

  Map<String, dynamic> toJson() => {
        'subGroupId': subGroupId,
        'parentGroupId': parentGroupId,
        'subGroupCode': subGroupCode,
        'subGroupName': subGroupName,
        'description': description,
        'adminUid': adminUid,
        'adminName': adminName,
        'fundType': fundType,
        'monthlyContribution': monthlyContribution,
        'totalMembers': totalMembers,
        'currentMembers': currentMembers,
        'cycleDuration': cycleDuration,
        'currentCycle': currentCycle,
        'commissionRate': commissionRate,
        'gstRate': gstRate,
        'status': status,
        'nextEventDate':
            nextEventDate != null ? Timestamp.fromDate(nextEventDate!) : null,
        'auctionWindowHours': auctionWindowHours,
        'memberUids': memberUids,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  SubGroupModel copyWith({
    String? subGroupName,
    String? description,
    String? status,
    int? currentMembers,
    int? currentCycle,
    List<String>? memberUids,
    DateTime? nextEventDate,
  }) =>
      SubGroupModel(
        subGroupId: subGroupId,
        parentGroupId: parentGroupId,
        subGroupCode: subGroupCode,
        subGroupName: subGroupName ?? this.subGroupName,
        description: description ?? this.description,
        adminUid: adminUid,
        adminName: adminName,
        fundType: fundType,
        monthlyContribution: monthlyContribution,
        totalMembers: totalMembers,
        currentMembers: currentMembers ?? this.currentMembers,
        cycleDuration: cycleDuration,
        currentCycle: currentCycle ?? this.currentCycle,
        commissionRate: commissionRate,
        gstRate: gstRate,
        status: status ?? this.status,
        nextEventDate: nextEventDate ?? this.nextEventDate,
        auctionWindowHours: auctionWindowHours,
        memberUids: memberUids ?? this.memberUids,
        createdAt: createdAt,
      );

  double get totalPool => monthlyContribution * totalMembers;
  double get commission => totalPool * commissionRate;
  double get gstOnCommission => commission * gstRate;
  double get netPayout => totalPool - commission - gstOnCommission;
  double get progressPercent =>
      cycleDuration > 0 ? (currentCycle / cycleDuration).clamp(0.0, 1.0) : 0;
  bool get isFull => currentMembers >= totalMembers;
  bool get isActive => status == 'active';

  String get fundTypeLabel {
    switch (fundType) {
      case 'auction':
        return '🔨 Auction';
      case 'lottery':
        return '🎲 Lottery';
      case 'on_request':
        return '📋 On-Request';
      case 'festival':
        return '🎉 Festival';
      default:
        return fundType;
    }
  }
}

class SubGroupMemberModel {
  final String uid;
  final String name;
  final String role;
  final String paymentStatus; // paid | pending | overdue
  final bool isPrizedSubscriber;
  final int creditScore;
  final double totalContributed;
  final DateTime joinedAt;

  const SubGroupMemberModel({
    required this.uid,
    required this.name,
    this.role = 'member',
    this.paymentStatus = 'pending',
    this.isPrizedSubscriber = false,
    this.creditScore = 650,
    this.totalContributed = 0,
    required this.joinedAt,
  });

  factory SubGroupMemberModel.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    return SubGroupMemberModel(
      uid: doc.id,
      name: j['name'] ?? '',
      role: j['role'] ?? 'member',
      paymentStatus: j['paymentStatus'] ?? 'pending',
      isPrizedSubscriber: j['isPrizedSubscriber'] ?? false,
      creditScore: (j['creditScore'] as num?)?.toInt() ?? 650,
      totalContributed: (j['totalContributed'] as num?)?.toDouble() ?? 0,
      joinedAt: (j['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'name': name,
        'role': role,
        'paymentStatus': paymentStatus,
        'isPrizedSubscriber': isPrizedSubscriber,
        'creditScore': creditScore,
        'totalContributed': totalContributed,
        'joinedAt': Timestamp.fromDate(joinedAt),
      };
}
