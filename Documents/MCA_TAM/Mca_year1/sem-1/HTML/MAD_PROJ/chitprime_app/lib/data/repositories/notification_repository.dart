import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/notification_model.dart';

class NotificationRepository {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String get _uid => _auth.currentUser?.uid ?? '';

  Stream<List<NotificationModel>> notificationsStream(String uid) {
    return _db
        .collection('notifications')
        .where('toUid', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((s) => s.docs.map(NotificationModel.fromDoc).toList());
  }

  Future<List<NotificationModel>> getNotifications(String uid) async {
    final snap = await _db.collection('notifications').where('toUid', isEqualTo: uid).orderBy('createdAt', descending: true).limit(50).get();
    return snap.docs.map(NotificationModel.fromDoc).toList();
  }

  Future<void> markAsRead(String notifId) async {
    await _db.collection('notifications').doc(notifId).update({'isRead': true});
  }

  Future<void> markAllAsRead(String uid) async {
    final snap = await _db.collection('notifications').where('toUid', isEqualTo: uid).where('isRead', isEqualTo: false).get();
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> sendNotification({required String toUid, required String title, required String message, String type = 'system', String relatedId = '', String actionRoute = ''}) async {
    await _db.collection('notifications').add({'toUid': toUid, 'fromUid': _uid.isEmpty ? 'system' : _uid, 'type': type, 'title': title, 'message': message, 'isRead': false, 'relatedId': relatedId, 'actionRoute': actionRoute, 'createdAt': FieldValue.serverTimestamp()});
  }
}
