import 'package:cloud_firestore/cloud_firestore.dart';

class SubGroupModel {
  final String subGroupId;
  final String parentGroupId;
  final String subGroupCode;
  final String subGroupName;
  final String description;
  final String adminUid;
  final String fundType;
  final double monthlyContribution;
  final int totalMembers;
  final int currentMembers;
  final int cycleDuration;
  final int currentCycle;
  final double commissionRate;
  final double gstRate;
  final String status;
  final DateTime nextEventDate;
  final int auctionWindowHours;
  final DateTime createdAt;
  final List<String> memberUids;

  SubGroupModel({
    required this.subGroupId,
    required this.parentGroupId,
    required this.subGroupCode,
    required this.subGroupName,
    required this.description,
    required this.adminUid,
    required this.fundType,
    required this.monthlyContribution,
    required this.totalMembers,
    required this.currentMembers,
    required this.cycleDuration,
    required this.currentCycle,
    required this.commissionRate,
    required this.gstRate,
    required this.status,
    required this.nextEventDate,
    required this.auctionWindowHours,
    required this.createdAt,
    this.memberUids = const [],
  });

  factory SubGroupModel.fromJson(Map<String, dynamic> json) {
    return SubGroupModel(
      subGroupId: json['subGroupId'] ?? '',
      parentGroupId: json['parentGroupId'] ?? '',
      subGroupCode: json['subGroupCode'] ?? '',
      subGroupName: json['subGroupName'] ?? '',
      description: json['description'] ?? '',
      adminUid: json['adminUid'] ?? '',
      fundType: json['fundType'] ?? 'auction',
      monthlyContribution: (json['monthlyContribution'] ?? 0).toDouble(),
      totalMembers: json['totalMembers'] ?? 0,
      currentMembers: json['currentMembers'] ?? 0,
      cycleDuration: json['cycleDuration'] ?? 12,
      currentCycle: json['currentCycle'] ?? 1,
      commissionRate: (json['commissionRate'] ?? 0.03).toDouble(),
      gstRate: (json['gstRate'] ?? 0.18).toDouble(),
      status: json['status'] ?? 'active',
      nextEventDate:
          (json['nextEventDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      auctionWindowHours: json['auctionWindowHours'] ?? 24,
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      memberUids: List<String>.from(json['memberUids'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'subGroupId': subGroupId,
      'parentGroupId': parentGroupId,
      'subGroupCode': subGroupCode,
      'subGroupName': subGroupName,
      'description': description,
      'adminUid': adminUid,
      'fundType': fundType,
      'monthlyContribution': monthlyContribution,
      'totalMembers': totalMembers,
      'currentMembers': currentMembers,
      'cycleDuration': cycleDuration,
      'currentCycle': currentCycle,
      'commissionRate': commissionRate,
      'gstRate': gstRate,
      'status': status,
      'nextEventDate': Timestamp.fromDate(nextEventDate),
      'auctionWindowHours': auctionWindowHours,
      'createdAt': Timestamp.fromDate(createdAt),
      'memberUids': memberUids,
    };
  }

  SubGroupModel copyWith({
    String? subGroupId,
    String? parentGroupId,
    String? subGroupCode,
    String? subGroupName,
    String? description,
    String? adminUid,
    String? fundType,
    double? monthlyContribution,
    int? totalMembers,
    int? currentMembers,
    int? cycleDuration,
    int? currentCycle,
    double? commissionRate,
    double? gstRate,
    String? status,
    DateTime? nextEventDate,
    int? auctionWindowHours,
    DateTime? createdAt,
  }) {
    return SubGroupModel(
      subGroupId: subGroupId ?? this.subGroupId,
      parentGroupId: parentGroupId ?? this.parentGroupId,
      subGroupCode: subGroupCode ?? this.subGroupCode,
      subGroupName: subGroupName ?? this.subGroupName,
      description: description ?? this.description,
      adminUid: adminUid ?? this.adminUid,
      fundType: fundType ?? this.fundType,
      monthlyContribution: monthlyContribution ?? this.monthlyContribution,
      totalMembers: totalMembers ?? this.totalMembers,
      currentMembers: currentMembers ?? this.currentMembers,
      cycleDuration: cycleDuration ?? this.cycleDuration,
      currentCycle: currentCycle ?? this.currentCycle,
      commissionRate: commissionRate ?? this.commissionRate,
      gstRate: gstRate ?? this.gstRate,
      status: status ?? this.status,
      nextEventDate: nextEventDate ?? this.nextEventDate,
      auctionWindowHours: auctionWindowHours ?? this.auctionWindowHours,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
