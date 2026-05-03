import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/payment_model.dart';

class PaymentRepository {
  final _db = FirebaseFirestore.instance;

  Stream<List<ContributionModel>> userContributionsStream(String uid) => _db
      .collection('contributions').where('userId', isEqualTo: uid)
      .orderBy('paymentDate', descending: true)
      .snapshots().map((s) => s.docs.map(ContributionModel.fromDoc).toList());

  Future<List<ContributionModel>> getUserContributions(String uid) async {
    final s = await _db.collection('contributions').where('userId', isEqualTo: uid).orderBy('paymentDate', descending: true).get();
    return s.docs.map(ContributionModel.fromDoc).toList();
  }

  Future<List<ContributionModel>> getGroupContributions(String groupId) async {
    final s = await _db.collection('contributions').where('groupId', isEqualTo: groupId).orderBy('paymentDate', descending: true).get();
    return s.docs.map(ContributionModel.fromDoc).toList();
  }

  Future<List<ContributionModel>> getAllTransactions() async {
    final s = await _db.collection('contributions').orderBy('paymentDate', descending: true).limit(200).get();
    return s.docs.map(ContributionModel.fromDoc).toList();
  }

  Future<List<PayoutModel>> getGroupPayouts(String groupId) async {
    final s = await _db.collection('payouts').where('groupId', isEqualTo: groupId).orderBy('createdAt', descending: true).get();
    return s.docs.map(PayoutModel.fromDoc).toList();
  }

  Future<ContributionModel?> processPayment({required String groupId, required String userId, required double amount, required String paymentMethod}) async {
    final txnId = 'TXN${DateTime.now().millisecondsSinceEpoch}';
    final userDoc = await _db.collection('users').doc(userId).get();
    final userName = userDoc.data()?['fullName'] ?? 'Member';
    final groupDoc = await _db.collection('groups').doc(groupId).get();
    final groupName = groupDoc.data()?['groupName'] ?? 'Group';
    final cycleNumber = (groupDoc.data()?['currentCycle'] as num?)?.toInt() ?? 1;
    final batch = _db.batch();
    final ref = _db.collection('contributions').doc(txnId);
    batch.set(ref, {'contributionId': txnId, 'groupId': groupId, 'userId': userId, 'userName': userName, 'groupName': groupName, 'amount': amount, 'cycleNumber': cycleNumber, 'paymentMethod': paymentMethod, 'transactionId': txnId, 'status': 'success', 'paymentDate': FieldValue.serverTimestamp(), 'dueDate': Timestamp.fromDate(DateTime.now().add(const Duration(days: 30)))});
    batch.update(_db.collection('groups').doc(groupId).collection('members').doc(userId), {'paymentStatus': 'paid', 'totalContributed': FieldValue.increment(amount)});
    batch.update(_db.collection('users').doc(userId), {'creditScore': FieldValue.increment(3), 'updatedAt': FieldValue.serverTimestamp()});
    await batch.commit();
    final foremanUid = groupDoc.data()?['foremanUid'] ?? '';
    if (foremanUid.isNotEmpty && foremanUid != userId) {
      await _db.collection('notifications').add({'toUid': foremanUid, 'fromUid': userId, 'type': 'payment', 'title': '💰 Payment Received', 'message': '$userName paid ₹${amount.toStringAsFixed(0)} for $groupName', 'isRead': false, 'relatedId': txnId, 'actionRoute': '/groups/$groupId', 'createdAt': FieldValue.serverTimestamp()});
    }
    final doc = await ref.get();
    return ContributionModel.fromDoc(doc);
  }
}
