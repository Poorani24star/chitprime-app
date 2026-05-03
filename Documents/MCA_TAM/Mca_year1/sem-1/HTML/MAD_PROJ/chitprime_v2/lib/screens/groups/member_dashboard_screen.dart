import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../config/app_colors.dart';
import '../../models/group_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common_widgets.dart';
import 'group_dashboard_screen.dart';

class MemberDashboardScreen extends StatelessWidget {
  const MemberDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) return const SizedBox.shrink();

    final firestore = FirestoreService();

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.tealGradient),
        ),
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: AvatarWidget(
                name: user.name, color: user.avatarColor, size: 36),
          ),
        ),
        title: Text('My Dashboard',
            style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white)),
        actions: [
          StreamBuilder<int>(
            stream: firestore.unreadNotificationCount(user.uid),
            builder: (context, snap) {
              final count = snap.data ?? 0;
              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined,
                        color: Colors.white),
                    onPressed: () =>
                        _showNotifications(context, user.uid, firestore),
                  ),
                  if (count > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text('$count',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<Map<String, dynamic>>(
        stream: firestore.memberDashboardStream(user.uid),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: List.generate(
                  5,
                  (_) => const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: ShimmerLoader(height: 80),
                      )),
            );
          }

          final data = snap.data ?? {};
          final totalGroups = data['totalGroups'] ?? 0;
          final pendingPayments = data['pendingPayments'] ?? 0;
          final activeAuctions = data['activeAuctions'] ?? 0;
          final activeLotteries = data['activeLotteries'] ?? 0;
          final joinedGroups =
              List<GroupModel>.from(data['joinedGroups'] ?? []);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Welcome card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppColors.tealGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, ${user.name.split(' ').first}! 👋',
                      style: GoogleFonts.poppins(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Here\'s your activity overview',
                      style: GoogleFonts.poppins(
                          fontSize: 13, color: Colors.white70),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                            child: _MiniStat(
                                label: 'Groups', value: '$totalGroups')),
                        const SizedBox(width: 8),
                        Expanded(
                            child: _MiniStat(
                                label: 'Auctions', value: '$activeAuctions')),
                        const SizedBox(width: 8),
                        Expanded(
                            child: _MiniStat(
                                label: 'Lotteries', value: '$activeLotteries')),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Payment alert
              if (pendingPayments > 0)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.warningLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppColors.warning.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded,
                          color: AppColors.warning),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$pendingPayments pending payment${pendingPayments > 1 ? 's' : ''} — please pay on time to maintain your credit score',
                          style: GoogleFonts.poppins(
                              fontSize: 12, color: AppColors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),

              // Live auctions banner
              if (activeAuctions > 0)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                            color: AppColors.error, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Text('LIVE',
                          style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.error)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$activeAuctions active auction${activeAuctions > 1 ? 's' : ''} in your groups — tap a group to bid!',
                          style: GoogleFonts.poppins(
                              fontSize: 12, color: AppColors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),

              // My groups
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('My Groups',
                      style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary)),
                  Text('${joinedGroups.length} joined',
                      style: GoogleFonts.poppins(
                          fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
              const SizedBox(height: 10),

              if (joinedGroups.isEmpty)
                const EmptyStateWidget(
                  icon: Icons.group_outlined,
                  title: 'No groups yet',
                  subtitle: 'Join a group using a group code',
                )
              else
                ...joinedGroups.map((g) => _GroupSummaryCard(group: g)),

              const SizedBox(height: 16),

              // Credit score
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(color: AppColors.shadow, blurRadius: 8)
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: _scoreColor(user.creditScore)
                            .withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text('${user.creditScore}',
                            style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: _scoreColor(user.creditScore))),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Credit Score',
                              style: GoogleFonts.poppins(
                                  fontSize: 14, fontWeight: FontWeight.w600)),
                          Text(_scoreLabel(user.creditScore),
                              style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: _scoreColor(user.creditScore))),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: user.creditScore / 1000,
                              backgroundColor: AppColors.surface,
                              color: _scoreColor(user.creditScore),
                              minHeight: 6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Color _scoreColor(int score) {
    if (score >= 750) return AppColors.success;
    if (score >= 400) return AppColors.warning;
    return AppColors.error;
  }

  String _scoreLabel(int score) {
    if (score >= 800) return 'Excellent — keep it up!';
    if (score >= 650) return 'Good standing';
    if (score >= 400) return 'Fair — pay on time to improve';
    return 'Poor — urgent attention needed';
  }

  void _showNotifications(
      BuildContext context, String uid, FirestoreService firestore) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, ctrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Notifications',
                      style: GoogleFonts.poppins(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  TextButton(
                    onPressed: () async {
                      await firestore.markAllNotificationsRead(uid);
                    },
                    child: const Text('Mark all read'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder(
                stream: firestore.notificationsStream(uid),
                builder: (context, snap) {
                  final notifs = snap.data ?? [];
                  if (notifs.isEmpty) {
                    return const Center(
                      child: EmptyStateWidget(
                        icon: Icons.notifications_none,
                        title: 'All caught up!',
                        subtitle: 'No new notifications',
                      ),
                    );
                  }
                  return ListView.builder(
                    controller: ctrl,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: notifs.length,
                    itemBuilder: (context, i) {
                      final n = notifs[i];
                      return ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: n.isRead
                                ? AppColors.surface
                                : AppColors.primary.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.notifications,
                              color: n.isRead
                                  ? AppColors.textSecondary
                                  : AppColors.primary,
                              size: 20),
                        ),
                        title: Text(n.title,
                            style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: n.isRead
                                    ? FontWeight.w400
                                    : FontWeight.w600)),
                        subtitle: Text(n.body,
                            style: GoogleFonts.poppins(
                                fontSize: 11, color: AppColors.textSecondary),
                            maxLines: 2),
                        trailing: n.isRead
                            ? null
                            : Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle),
                              ),
                        onTap: () => firestore.markNotificationRead(
                            uid, n.notificationId),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(value,
              style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          Text(label,
              style: GoogleFonts.poppins(fontSize: 10, color: Colors.white70)),
        ],
      ),
    );
  }
}

class _GroupSummaryCard extends StatelessWidget {
  final GroupModel group;
  const _GroupSummaryCard({required this.group});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => GroupDashboardScreen(group: group)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    group.groupName.isNotEmpty
                        ? group.groupName[0].toUpperCase()
                        : 'G',
                    style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(group.groupName,
                        style: GoogleFonts.poppins(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                    Text(
                        '${group.memberCount} members · ${group.subGroupCount} sub-groups',
                        style: GoogleFonts.poppins(
                            fontSize: 11, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
