import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String userId;
  final String phoneNumber;
  final String fullName;
  final String? email;
  final String? aadhaarNumber;
  final String? panNumber;
  final String? bankAccount;
  final String? ifscCode;
  final String? bankName;
  final int creditScore;
  final String verificationStatus;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserModel({
    required this.userId,
    required this.phoneNumber,
    required this.fullName,
    this.email,
    this.aadhaarNumber,
    this.panNumber,
    this.bankAccount,
    this.ifscCode,
    this.bankName,
    this.creditScore = 650,
    this.verificationStatus = 'pending',
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> j) {
    DateTime parseDate(dynamic v) {
      if (v == null) return DateTime.now();
      if (v is Timestamp) return v.toDate();
      if (v is String) return DateTime.tryParse(v) ?? DateTime.now();
      return DateTime.now();
    }

    return UserModel(
      userId: j['userId'] ?? j['user_id'] ?? '',
      phoneNumber: j['phoneNumber'] ?? j['phone_number'] ?? '',
      fullName: j['fullName'] ?? j['full_name'] ?? '',
      email: j['email'],
      aadhaarNumber: j['aadhaarLast4'] ?? j['aadhaarNumber'] ?? j['aadhaar_number'],
      panNumber: j['panMasked'] ?? j['panNumber'] ?? j['pan_number'],
      bankAccount: j['bankMasked'] ?? j['bankAccount'] ?? j['bank_account'],
      ifscCode: j['ifsc'] ?? j['ifscCode'] ?? j['ifsc_code'],
      bankName: j['bankName'] ?? j['bank_name'],
      creditScore: (j['creditScore'] ?? j['credit_score'] as num?)?.toInt() ?? 650,
      verificationStatus: j['kycStatus'] ?? j['verificationStatus'] ?? j['verification_status'] ?? 'pending',
      isActive: j['isActive'] ?? j['is_active'] ?? true,
      createdAt: parseDate(j['createdAt'] ?? j['created_at']),
      updatedAt: parseDate(j['updatedAt'] ?? j['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'userId': userId,
        'phoneNumber': phoneNumber,
        'fullName': fullName,
        'email': email,
        'aadhaarLast4': aadhaarNumber,
        'panMasked': panNumber,
        'bankMasked': bankAccount,
        'ifsc': ifscCode,
        'bankName': bankName,
        'creditScore': creditScore,
        'kycStatus': verificationStatus,
        'isActive': isActive,
      };

  bool get isAdmin => false;

  UserModel copyWith({
    String? fullName, String? email, String? aadhaarNumber, String? panNumber,
    String? bankAccount, String? ifscCode, String? bankName, int? creditScore,
    String? verificationStatus, bool? isActive,
  }) => UserModel(
        userId: userId, phoneNumber: phoneNumber,
        fullName: fullName ?? this.fullName, email: email ?? this.email,
        aadhaarNumber: aadhaarNumber ?? this.aadhaarNumber, panNumber: panNumber ?? this.panNumber,
        bankAccount: bankAccount ?? this.bankAccount, ifscCode: ifscCode ?? this.ifscCode,
        bankName: bankName ?? this.bankName, creditScore: creditScore ?? this.creditScore,
        verificationStatus: verificationStatus ?? this.verificationStatus,
        isActive: isActive ?? this.isActive, createdAt: createdAt, updatedAt: DateTime.now(),
      );
}
