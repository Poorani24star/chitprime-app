import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String role; // 'admin' | 'member'
  final String avatarColor;
  final String avatarInitials;
  final int creditScore;
  final String fcmToken;
  final bool isOnline;
  final DateTime lastSeen;
  final DateTime joinedAt;
  final int totalGroupsJoined;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    required this.avatarColor,
    required this.avatarInitials,
    required this.creditScore,
    required this.fcmToken,
    required this.isOnline,
    required this.lastSeen,
    required this.joinedAt,
    required this.totalGroupsJoined,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: json['uid'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      role: json['role'] ?? 'member',
      avatarColor: json['avatarColor'] ?? '#3B82F6',
      avatarInitials: json['avatarInitials'] ?? '',
      creditScore: json['creditScore'] ?? 650,
      fcmToken: json['fcmToken'] ?? '',
      isOnline: json['isOnline'] ?? false,
      lastSeen: (json['lastSeen'] as Timestamp?)?.toDate() ?? DateTime.now(),
      joinedAt: (json['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      totalGroupsJoined: json['totalGroupsJoined'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'avatarColor': avatarColor,
      'avatarInitials': avatarInitials,
      'creditScore': creditScore,
      'fcmToken': fcmToken,
      'isOnline': isOnline,
      'lastSeen': Timestamp.fromDate(lastSeen),
      'joinedAt': Timestamp.fromDate(joinedAt),
      'totalGroupsJoined': totalGroupsJoined,
    };
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? phone,
    String? role,
    String? avatarColor,
    String? avatarInitials,
    int? creditScore,
    String? fcmToken,
    bool? isOnline,
    DateTime? lastSeen,
    DateTime? joinedAt,
    int? totalGroupsJoined,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      avatarColor: avatarColor ?? this.avatarColor,
      avatarInitials: avatarInitials ?? this.avatarInitials,
      creditScore: creditScore ?? this.creditScore,
      fcmToken: fcmToken ?? this.fcmToken,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      joinedAt: joinedAt ?? this.joinedAt,
      totalGroupsJoined: totalGroupsJoined ?? this.totalGroupsJoined,
    );
  }
}
