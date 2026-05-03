import 'package:cloud_firestore/cloud_firestore.dart';

class GroupModel {
  final String groupId;
  final String groupCode;
  final String groupName;
  final String description;
  final String adminUid;
  final String adminName;
  final int memberCount;
  final int subGroupCount;
  final int coverGradientIndex;
  final bool isActive;
  final DateTime createdAt;
  final double entryAmount; // NEW
  final int maxMembers; // NEW
  final String schedule; // NEW: 'weekly' | 'monthly' | 'custom'

  GroupModel({
    required this.groupId,
    required this.groupCode,
    required this.groupName,
    required this.description,
    required this.adminUid,
    required this.adminName,
    required this.memberCount,
    required this.subGroupCount,
    required this.coverGradientIndex,
    required this.isActive,
    required this.createdAt,
    this.entryAmount = 0,
    this.maxMembers = 20,
    this.schedule = 'monthly',
  });

  factory GroupModel.fromJson(Map<String, dynamic> json) {
    return GroupModel(
      groupId: json['groupId'] ?? '',
      groupCode: json['groupCode'] ?? '',
      groupName: json['groupName'] ?? '',
      description: json['description'] ?? '',
      adminUid: json['adminUid'] ?? '',
      adminName: json['adminName'] ?? '',
      memberCount: json['memberCount'] ?? 0,
      subGroupCount: json['subGroupCount'] ?? 0,
      coverGradientIndex: json['coverGradientIndex'] ?? 0,
      isActive: json['isActive'] ?? true,
      createdAt: (json['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      entryAmount: (json['entryAmount'] ?? 0).toDouble(),
      maxMembers: json['maxMembers'] ?? 20,
      schedule: json['schedule'] ?? 'monthly',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'groupId': groupId,
      'groupCode': groupCode,
      'groupName': groupName,
      'description': description,
      'adminUid': adminUid,
      'adminName': adminName,
      'memberCount': memberCount,
      'subGroupCount': subGroupCount,
      'coverGradientIndex': coverGradientIndex,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'entryAmount': entryAmount,
      'maxMembers': maxMembers,
      'schedule': schedule,
    };
  }

  GroupModel copyWith({
    String? groupId,
    String? groupCode,
    String? groupName,
    String? description,
    String? adminUid,
    String? adminName,
    int? memberCount,
    int? subGroupCount,
    int? coverGradientIndex,
    bool? isActive,
    DateTime? createdAt,
    double? entryAmount,
    int? maxMembers,
    String? schedule,
  }) {
    return GroupModel(
      groupId: groupId ?? this.groupId,
      groupCode: groupCode ?? this.groupCode,
      groupName: groupName ?? this.groupName,
      description: description ?? this.description,
      adminUid: adminUid ?? this.adminUid,
      adminName: adminName ?? this.adminName,
      memberCount: memberCount ?? this.memberCount,
      subGroupCount: subGroupCount ?? this.subGroupCount,
      coverGradientIndex: coverGradientIndex ?? this.coverGradientIndex,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      entryAmount: entryAmount ?? this.entryAmount,
      maxMembers: maxMembers ?? this.maxMembers,
      schedule: schedule ?? this.schedule,
    );
  }

  bool get isFull => memberCount >= maxMembers;
}
