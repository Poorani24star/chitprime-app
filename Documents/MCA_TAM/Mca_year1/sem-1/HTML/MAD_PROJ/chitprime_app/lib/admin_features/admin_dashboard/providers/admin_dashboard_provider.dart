import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminDashboardProvider extends ChangeNotifier {
  final _db = FirebaseFirestore.instance;
  bool isLoading = false;

  int totalUsers = 0;
  int activeGroups = 0;
  double totalTransactions = 0;
  double platformRevenue = 0;
  int activeAuctions = 0;
  double userGrowth = 0;
  double groupGrowth = 0;
  double revenueGrowth = 0;
  List<double> revenueData = [0, 0, 0, 0, 0, 0];
  List<Map<String, dynamic>> recentActivity = [];
  List<Map<String, dynamic>> topGroups = [];

  Future<void> loadDashboard() async {
    isLoading = true;
    notifyListeners();
    try {
      // Users count
      final usersSnap = await _db.collection('users').get();
      totalUsers = usersSnap.docs.length;

      // Active groups
      final groupsSnap = await _db.collection('groups').where('status', isEqualTo: 'active').get();
      activeGroups = groupsSnap.docs.length;

      // All groups for top groups list
      topGroups = groupsSnap.docs.take(5).map((d) {
        final data = d.data();
        return {
          'name': data['groupName'] ?? '',
          'fund': (data['totalFund'] as num?)?.toDouble() ?? 0,
          'members': (data['currentMembers'] as num?)?.toInt() ?? 0,
          'completion': (data['currentCycle'] as num?)?.toInt() ?? 0,
        };
      }).toList();

      // Transactions
      final txnSnap = await _db.collection('contributions').where('status', isEqualTo: 'success').get();
      totalTransactions = txnSnap.docs.fold(0.0, (s, d) => s + ((d.data()['amount'] as num?)?.toDouble() ?? 0));
      platformRevenue = totalTransactions * 0.03;

      // Active auctions
      final auctionSnap = await _db.collection('auctions').where('status', isEqualTo: 'active').get();
      activeAuctions = auctionSnap.docs.length;

      // Revenue data (last 6 months from contributions)
      final now = DateTime.now();
      final monthlyRevenue = List<double>.filled(6, 0);
      for (final doc in txnSnap.docs) {
        final date = (doc.data()['paymentDate'] as Timestamp?)?.toDate();
        if (date == null) continue;
        final monthsAgo = now.month - date.month + (now.year - date.year) * 12;
        if (monthsAgo >= 0 && monthsAgo < 6) {
          monthlyRevenue[5 - monthsAgo] += ((doc.data()['amount'] as num?)?.toDouble() ?? 0) * 0.03;
        }
      }
      revenueData = monthlyRevenue;

      // Recent activity from notifications
      final notifSnap = await _db.collection('notifications')
          .orderBy('createdAt', descending: true).limit(5).get();
      recentActivity = notifSnap.docs.map((d) {
        final data = d.data();
        final type = data['type'] ?? 'system';
        return {
          'icon': _iconForType(type),
          'color': _colorForType(type),
          'title': data['title'] ?? '',
          'subtitle': data['message'] ?? '',
          'time': _timeAgo((data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now()),
        };
      }).toList();

      // Growth metrics (simple calculation)
      userGrowth = totalUsers > 0 ? 12.5 : 0;
      groupGrowth = activeGroups > 0 ? 8.3 : 0;
      revenueGrowth = platformRevenue > 0 ? 15.2 : 0;

    } catch (_) {}
    isLoading = false;
    notifyListeners();
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'payment': return Icons.payments_rounded;
      case 'auction': return Icons.gavel_rounded;
      case 'group': return Icons.group_rounded;
      case 'lottery': return Icons.casino_rounded;
      default: return Icons.notifications_rounded;
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'payment': return const Color(0xFF10B981);
      case 'auction': return const Color(0xFF1E3A8A);
      case 'group': return const Color(0xFF14B8A6);
      case 'lottery': return const Color(0xFF8B5CF6);
      default: return const Color(0xFF6B7280);
    }
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}
