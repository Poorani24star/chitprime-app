import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String notificationId;
  final String userId;
  final String type;
  final String title;
  final String message;
  final bool isRead;
  final String actionRoute;
  final String relatedId;
  final DateTime createdAt;

  const NotificationModel({
    required this.notificationId,
    required this.userId,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    this.actionRoute = '',
    this.relatedId = '',
    required this.createdAt,
  });

  factory NotificationModel.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      notificationId: doc.id,
      userId: j['toUid'] ?? j['userId'] ?? '',
      type: j['type'] ?? 'system',
      title: j['title'] ?? '',
      message: j['message'] ?? '',
      isRead: j['isRead'] ?? false,
      actionRoute: j['actionRoute'] ?? j['action_url'] ?? '',
      relatedId: j['relatedId'] ?? '',
      createdAt: (j['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  factory NotificationModel.fromJson(Map<String, dynamic> j) => NotificationModel(
        notificationId: j['notification_id'] ?? j['notificationId'] ?? '',
        userId: j['user_id'] ?? j['toUid'] ?? '',
        type: j['type'] ?? 'system',
        title: j['title'] ?? '',
        message: j['message'] ?? '',
        isRead: j['is_read'] ?? j['isRead'] ?? false,
        actionRoute: j['actionRoute'] ?? j['action_url'] ?? '',
        relatedId: j['relatedId'] ?? '',
        createdAt: j['createdAt'] is Timestamp ? (j['createdAt'] as Timestamp).toDate() : DateTime.tryParse(j['created_at'] ?? '') ?? DateTime.now(),
      );

  NotificationModel copyWith({bool? isRead}) => NotificationModel(
        notificationId: notificationId, userId: userId, type: type,
        title: title, message: message, isRead: isRead ?? this.isRead,
        actionRoute: actionRoute, relatedId: relatedId, createdAt: createdAt,
      );
}

class FraudAlertModel {
  final String alertId;
  final String userId;
  final String userName;
  final String alertType;
  final String severity;
  final String description;
  final String evidence;
  final String status;
  final double aiConfidence;
  final DateTime detectedAt;
  final DateTime? resolvedAt;

  const FraudAlertModel({
    required this.alertId, required this.userId, required this.userName,
    required this.alertType, required this.severity, required this.description,
    required this.evidence, required this.status, required this.aiConfidence,
    required this.detectedAt, this.resolvedAt,
  });

  factory FraudAlertModel.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    return FraudAlertModel(
      alertId: doc.id,
      userId: j['userId'] ?? '',
      userName: j['userName'] ?? '',
      alertType: j['alertType'] ?? j['alert_type'] ?? '',
      severity: j['severity'] ?? 'low',
      description: j['description'] ?? '',
      evidence: j['evidence']?.toString() ?? '',
      status: j['status'] ?? 'open',
      aiConfidence: (j['aiConfidence'] ?? j['risk_score'] ?? 0).toDouble(),
      detectedAt: (j['detectedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      resolvedAt: (j['resolvedAt'] as Timestamp?)?.toDate(),
    );
  }

  factory FraudAlertModel.fromJson(Map<String, dynamic> j) => FraudAlertModel(
        alertId: j['alert_id'] ?? '', userId: j['user_id'] ?? '', userName: j['user_name'] ?? '',
        alertType: j['alert_type'] ?? '', severity: j['severity'] ?? 'low',
        description: j['description'] ?? '', evidence: j['evidence'] ?? '',
        status: j['status'] ?? 'open', aiConfidence: (j['risk_score'] ?? 0).toDouble(),
        detectedAt: DateTime.tryParse(j['detected_at'] ?? '') ?? DateTime.now(),
        resolvedAt: j['resolved_at'] != null ? DateTime.tryParse(j['resolved_at']) : null,
      );
}

class MessageModel {
  final String messageId;
  final String senderId;
  final String senderName;
  final String text;
  final String type;
  final bool isRead;
  final DateTime sentAt;

  const MessageModel({required this.messageId, required this.senderId, required this.senderName, required this.text, this.type = 'text', this.isRead = false, required this.sentAt});

  factory MessageModel.fromDoc(DocumentSnapshot doc) {
    final j = doc.data() as Map<String, dynamic>;
    return MessageModel(
      messageId: doc.id,
      senderId: j['senderId'] ?? '',
      senderName: j['senderName'] ?? '',
      text: j['text'] ?? '',
      type: j['type'] ?? 'text',
      isRead: j['isRead'] ?? false,
      sentAt: (j['sentAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
