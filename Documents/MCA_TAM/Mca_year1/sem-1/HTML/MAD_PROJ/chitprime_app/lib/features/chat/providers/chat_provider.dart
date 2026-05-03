import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final String type; // text | image | system
  final DateTime sentAt;
  final bool isRead;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    this.type = 'text',
    required this.sentAt,
    this.isRead = false,
  });

  factory ChatMessage.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return ChatMessage(
      id: doc.id,
      senderId: d['senderId'] ?? '',
      senderName: d['senderName'] ?? '',
      text: d['text'] ?? '',
      type: d['type'] ?? 'text',
      sentAt: (d['sentAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isRead: d['isRead'] ?? false,
    );
  }
}

class ChatProvider extends ChangeNotifier {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  final Map<String, List<ChatMessage>> _messages = {};
  bool _isSending = false;
  String? _error;

  List<ChatMessage> getMessages(String groupId) => _messages[groupId] ?? [];
  bool get isSending => _isSending;
  String? get error => _error;

  Stream<List<ChatMessage>> messagesStream(String groupId) {
    return _db
        .collection('group_chats')
        .doc(groupId)
        .collection('messages')
        .orderBy('sentAt', descending: false)
        .limit(100)
        .snapshots()
        .map((s) => s.docs.map(ChatMessage.fromDoc).toList());
  }

  Future<void> sendMessage({
    required String groupId,
    required String text,
    required String senderName,
    String type = 'text',
  }) async {
    if (text.trim().isEmpty) return;
    _isSending = true;
    _error = null;
    notifyListeners();
    try {
      final uid = _auth.currentUser?.uid ?? '';
      await _db
          .collection('group_chats')
          .doc(groupId)
          .collection('messages')
          .add({
        'senderId': uid,
        'senderName': senderName,
        'text': text.trim(),
        'type': type,
        'isRead': false,
        'sentAt': FieldValue.serverTimestamp(),
      });
      // Update last message on group doc
      await _db.collection('group_chats').doc(groupId).set({
        'lastMessage': text.trim(),
        'lastMessageAt': FieldValue.serverTimestamp(),
        'lastSenderName': senderName,
      }, SetOptions(merge: true));
    } catch (e) {
      _error = 'Failed to send message';
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  Future<void> deleteMessage(String groupId, String messageId) async {
    await _db
        .collection('group_chats')
        .doc(groupId)
        .collection('messages')
        .doc(messageId)
        .delete();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
