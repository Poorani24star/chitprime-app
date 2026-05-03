import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../data/models/payment_model.dart';

class DashboardProvider extends ChangeNotifier {
  final _db = FirebaseFirestore.instance;
  bool isLoading = false;
  int creditScore = 650;
  int activeGroups = 0;
  double totalContributed = 0;
  double upcomingPayout = 0;
  List<ContributionModel> pendingPayments = [];
  String liveAuctionId = '';
  String liveAuctionName = '';
  double liveAuctionFund = 0;
  List<Map<String, dynamic>> recentActivity = [];

  Future<void> loadDashboard(String uid) async {
    if (uid.isEmpty) return;
    isLoading = true;
    notifyListeners();
    try {
      // Load user credit score
      final userDoc = await _db.collection('users').doc(uid).get();
      creditScore = (userDoc.data()?['creditScore'] as num?)?.toInt() ?? 650;

      // Load my groups
      final groupsSnap = await _db.collection('groups').where('memberUids', arrayContains: uid).get();
      activeGroups = groupsSnap.docs.where((d) => d.data()['status'] == 'active').length;

      // Load contributions
      final contribSnap = await _db.collection('contributions').where('userId', isEqualTo: uid).where('status', isEqualTo: 'success').get();
      totalContributed = contribSnap.docs.fold(0.0, (s, d) => s + ((d.data()['amount'] as num?)?.toDouble() ?? 0));

      // Build pending payments from groups
      pendingPayments = [];
      for (final g in groupsSnap.docs) {
        final data = g.data();
        if (data['status'] != 'active') continue;
        final memberDoc = await _db.collection('groups').doc(g.id).collection('members').doc(uid).get();
        if (memberDoc.exists && memberDoc.data()?['paymentStatus'] == 'pending') {
          final amount = (data['monthlyContribution'] as num?)?.toDouble() ?? 0;
          final dueDate = (data['nextAuctionDate'] as Timestamp?)?.toDate() ?? DateTime.now().add(const Duration(days: 7));
          pendingPayments.add(ContributionModel(
            contributionId: g.id, groupId: g.id, groupName: data['groupName'] ?? '',
            userId: uid, amount: amount, cycleNumber: (data['currentCycle'] as num?)?.toInt() ?? 1,
            paymentMethod: '', transactionId: '', status: 'pending', dueDate: dueDate,
          ));
        }
      }

      // Load live auction
      final auctionSnap = await _db.collection('auctions').where('status', isEqualTo: 'active').limit(1).get();
      if (auctionSnap.docs.isNotEmpty) {
        final a = auctionSnap.docs.first.data();
        liveAuctionId = auctionSnap.docs.first.id;
        liveAuctionName = a['groupName'] ?? '';
        liveAuctionFund = (a['totalFund'] as num?)?.toDouble() ?? 0;
      } else {
        liveAuctionId = '';
        liveAuctionName = '';
        liveAuctionFund = 0;
      }

      // Upcoming payout estimate
      upcomingPayout = activeGroups > 0 ? (totalContributed * 0.1) : 0;

    } catch (_) {}
    isLoading = false;
    notifyListeners();
  }
}
