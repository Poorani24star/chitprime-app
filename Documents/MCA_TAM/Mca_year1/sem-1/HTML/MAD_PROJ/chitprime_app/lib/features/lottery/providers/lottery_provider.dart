import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class LotteryEntry {
  final String userId;
  final String userName;
  final DateTime joinedAt;
  const LotteryEntry({required this.userId, required this.userName, required this.joinedAt});
  factory LotteryEntry.fromMap(Map<String, dynamic> m) => LotteryEntry(
        userId: m['userId'] ?? '',
        userName: m['userName'] ?? '',
        joinedAt: (m['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
  Map<String, dynamic> toMap() => {'userId': userId, 'userName': userName, 'joinedAt': Timestamp.fromDate(joinedAt)};
}

class LotteryModel {
  final String id;
  final String groupId;
  final String groupName;
  final double prizeAmount;
  final String status;
  final List<LotteryEntry> participants;
  final String? winnerUid;
  final String? winnerName;
  final DateTime? drawTime;
  final DateTime createdAt;

  const LotteryModel({required this.id, required this.groupId, required this.groupName, required this.prizeAmount, this.status = 'open', this.participants = const [], this.winnerUid, this.winnerName, this.drawTime, required this.createdAt});

  factory LotteryModel.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return LotteryModel(
      id: doc.id,
      groupId: d['groupId'] ?? '',
      groupName: d['groupName'] ?? '',
      prizeAmount: (d['prizeAmount'] as num?)?.toDouble() ?? 0,
      status: d['status'] ?? 'open',
      participants: (d['participants'] as List<dynamic>? ?? []).map((p) => LotteryEntry.fromMap(p as Map<String, dynamic>)).toList(),
      winnerUid: d['winnerUid'],
      winnerName: d['winnerName'],
      drawTime: (d['drawTime'] as Timestamp?)?.toDate(),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  bool isParticipating(String uid) => participants.any((p) => p.userId == uid);
}

class LotteryProvider extends ChangeNotifier {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  bool _isDrawing = false;
  String? _error;
  bool get isDrawing => _isDrawing;
  String? get error => _error;

  Stream<List<LotteryModel>> lotteriesStream(String groupId) => _db
      .collection('lotteries')
      .where('groupId', isEqualTo: groupId)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(LotteryModel.fromDoc).toList());

  Future<void> joinLottery({required String lotteryId, required String userName}) async {
    final uid = _auth.currentUser?.uid ?? '';
    if (uid.isEmpty) return;
    try {
      await _db.collection('lotteries').doc(lotteryId).update({
        'participants': FieldValue.arrayUnion([LotteryEntry(userId: uid, userName: userName, joinedAt: DateTime.now()).toMap()])
      });
    } catch (e) {
      _error = 'Failed to join lottery';
      notifyListeners();
    }
  }

  Future<String?> drawWinner(String lotteryId) async {
    _isDrawing = true;
    _error = null;
    notifyListeners();
    try {
      await _db.collection('lotteries').doc(lotteryId).update({'status': 'drawing'});
      await Future.delayed(const Duration(seconds: 3));
      final doc = await _db.collection('lotteries').doc(lotteryId).get();
      final lottery = LotteryModel.fromDoc(doc);
      if (lottery.participants.isEmpty) { _error = 'No participants'; _isDrawing = false; notifyListeners(); return null; }
      final winner = lottery.participants[Random().nextInt(lottery.participants.length)];
      await _db.collection('lotteries').doc(lotteryId).update({'status': 'completed', 'winnerUid': winner.userId, 'winnerName': winner.userName, 'drawTime': FieldValue.serverTimestamp()});
      for (final p in lottery.participants) {
        await _db.collection('notifications').add({'toUid': p.userId, 'fromUid': 'system', 'type': 'lottery', 'title': p.userId == winner.userId ? '🎉 You Won!' : '🎲 Lottery Result', 'message': p.userId == winner.userId ? 'You won ₹${lottery.prizeAmount.toStringAsFixed(0)}!' : '${winner.userName} won the lottery.', 'isRead': false, 'relatedId': lotteryId, 'actionRoute': '/groups', 'createdAt': FieldValue.serverTimestamp()});
      }
      _isDrawing = false;
      notifyListeners();
      return winner.userName;
    } catch (e) {
      _error = 'Draw failed';
      _isDrawing = false;
      notifyListeners();
      return null;
    }
  }

  Future<void> createLottery({required String groupId, required String groupName, required double prizeAmount}) async {
    try {
      await _db.collection('lotteries').add({'groupId': groupId, 'groupName': groupName, 'prizeAmount': prizeAmount, 'status': 'open', 'participants': [], 'winnerUid': null, 'winnerName': null, 'drawTime': null, 'createdAt': FieldValue.serverTimestamp()});
    } catch (e) {
      _error = 'Failed to create lottery';
      notifyListeners();
    }
  }

  void clearError() { _error = null; notifyListeners(); }
}
