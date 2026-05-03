import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../notifications/providers/notification_provider.dart';
import '../../groups/providers/group_provider.dart';
import '../../profile/screens/profile_screen.dart';
import '../providers/dashboard_provider.dart';
import '../../groups/screens/groups_screen.dart';
import '../../payments/screens/all_payments_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _navIndex = 0;

  static const _tabs = [
    _HomeTab(),
    GroupsScreen(),
    AllPaymentsScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        context.read<DashboardProvider>().loadDashboard(user.userId);
        context.read<NotificationProvider>().loadNotifications(user.userId);
        context.read<GroupProvider>().loadMyGroups(user.userId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<NotificationProvider>().unreadCount;
    return Scaffold(
      body: IndexedStack(index: _navIndex, children: _tabs),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, -2))],
        ),
        child: SafeArea(
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                _navItem(0, Icons.home_rounded, Icons.home_outlined, 'Home'),
                _navItem(1, Icons.group_rounded, Icons.group_outlined, 'Groups'),
                _navItem(2, Icons.account_balance_wallet_rounded, Icons.account_balance_wallet_outlined, 'Payments'),
                _navItemBadge(3, Icons.person_rounded, Icons.person_outline_rounded, 'Profile', unread),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int idx, IconData active, IconData inactive, String label) {
    final sel = _navIndex == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _navIndex = idx),
        behavior: HitTestBehavior.opaque,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: sel ? AppColors.primary.withValues(alpha: 0.12) : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(sel ? active : inactive, color: sel ? AppColors.primary : AppColors.textSecondary, size: 24),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: sel ? FontWeight.w600 : FontWeight.w400, color: sel ? AppColors.primary : AppColors.textSecondary)),
        ]),
      ),
    );
  }

  Widget _navItemBadge(int idx, IconData active, IconData inactive, String label, int badge) {
    final sel = _navIndex == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _navIndex = idx),
        behavior: HitTestBehavior.opaque,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: sel ? AppColors.primary.withValues(alpha: 0.12) : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Stack(clipBehavior: Clip.none, children: [
              Icon(sel ? active : inactive, color: sel ? AppColors.primary : AppColors.textSecondary, size: 24),
              if (badge > 0) Positioned(right: -6, top: -4, child: Container(padding: const EdgeInsets.all(3), decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle), child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)))),
            ]),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: sel ? FontWeight.w600 : FontWeight.w400, color: sel ? AppColors.primary : AppColors.textSecondary)),
        ]),
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final dash = context.watch<DashboardProvider>();
    final notifProvider = context.watch<NotificationProvider>();
    final groups = context.watch<GroupProvider>().myGroups;

    return RefreshIndicator(
      onRefresh: () async {
        await context.read<DashboardProvider>().loadDashboard(user?.userId ?? '');
        await context.read<GroupProvider>().loadMyGroups(user?.userId ?? '');
      },
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildHeader(context, user?.fullName ?? 'User', notifProvider.unreadCount, dash.creditScore)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverList(delegate: SliverChildListDelegate([
              const SizedBox(height: 16),
              _buildStats(context, groups.length, dash.totalContributed, dash.upcomingPayout),
              const SizedBox(height: 20),
              _buildQuickActions(context),
              const SizedBox(height: 20),
              _buildUpcomingPayments(context, dash),
              const SizedBox(height: 20),
              _buildLiveAuction(context, dash),
              const SizedBox(height: 20),
              _buildRecentActivity(context, notifProvider),
              const SizedBox(height: 24),
            ])),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String name, int unread, int score) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$greeting,', style: const TextStyle(fontSize: 13, color: Colors.white70)),
            Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
          ])),
          GestureDetector(
            onTap: () => context.push(AppRoutes.notifications),
            child: Stack(children: [
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle), child: const Icon(Icons.notifications_outlined, color: Colors.white, size: 22)),
              if (unread > 0) Positioned(right: 0, top: 0, child: Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle), child: Text('$unread', style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w700)))),
            ]),
          ),
        ]),
        const SizedBox(height: 20),
        GestureDetector(
          onTap: () => context.push(AppRoutes.creditScore),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withValues(alpha: 0.2))),
            child: Row(children: [
              Container(width: 56, height: 56, decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.2), shape: BoxShape.circle, border: Border.all(color: AppColors.accent, width: 2)), child: Center(child: Text('$score', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)))),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('AI Credit Score', style: TextStyle(fontSize: 13, color: Colors.white70)),
                Row(children: [
                  Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)), child: Text(AppUtils.creditScoreRating(score), style: const TextStyle(fontSize: 12, color: AppColors.success, fontWeight: FontWeight.w600))),
                  const SizedBox(width: 8),
                  const Text('out of 1000', style: TextStyle(fontSize: 12, color: Colors.white60)),
                ]),
              ])),
              const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white60, size: 14),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _buildStats(BuildContext context, int groupCount, double contributed, double payout) {
    return Row(children: [
      Expanded(child: StatCard(label: 'Active Groups', value: '$groupCount', icon: Icons.group_rounded, iconColor: AppColors.primary, iconBg: AppColors.primary.withValues(alpha: 0.1))),
      const SizedBox(width: 10),
      Expanded(child: StatCard(label: 'Contributed', value: AppUtils.formatCurrency(contributed), icon: Icons.currency_rupee_rounded, iconColor: AppColors.secondary, iconBg: AppColors.secondary.withValues(alpha: 0.1))),
      const SizedBox(width: 10),
      Expanded(child: StatCard(label: 'Upcoming', value: AppUtils.formatCurrency(payout), icon: Icons.trending_up_rounded, iconColor: AppColors.accent, iconBg: AppColors.accent.withValues(alpha: 0.1))),
    ]);
  }

  Widget _buildQuickActions(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionHeader(title: 'Quick Actions'),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: _actionBtn(context, 'Join Group', Icons.group_add_rounded, AppColors.primary, () => context.push(AppRoutes.groups))),
        const SizedBox(width: 12),
        Expanded(child: _actionBtn(context, 'Pay Now', Icons.payment_rounded, AppColors.secondary, () => context.push(AppRoutes.groups))),
        const SizedBox(width: 12),
        Expanded(child: _actionBtn(context, 'KYC', Icons.verified_user_rounded, AppColors.success, () => context.push('/kyc'))),
      ]),
    ]);
  }

  Widget _actionBtn(BuildContext context, String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withValues(alpha: 0.3))),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
        ]),
      ),
    );
  }

  Widget _buildUpcomingPayments(BuildContext context, DashboardProvider dash) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title: 'Upcoming Payments', actionLabel: 'View All', onAction: () => context.push(AppRoutes.groups)),
      const SizedBox(height: 12),
      if (dash.pendingPayments.isEmpty)
        const AppEmptyState(icon: Icons.check_circle_outline_rounded, title: 'All payments up to date!')
      else
        ...dash.pendingPayments.take(3).map((p) {
          final daysLeft = p.dueDate.difference(DateTime.now()).inDays;
          return AppCard(
            onTap: () => context.push('/payment/${p.groupId}'),
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.calendar_today_rounded, color: AppColors.warning, size: 20)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.groupName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
                Text('Due in $daysLeft days', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(AppUtils.formatCurrency(p.amount), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary)),
                StatusBadge(label: daysLeft <= 3 ? 'Due Soon' : 'Pending', color: daysLeft <= 3 ? AppColors.error : AppColors.warning),
              ]),
            ]),
          );
        }),
    ]);
  }

  Widget _buildLiveAuction(BuildContext context, DashboardProvider dash) {
    if (dash.liveAuctionId.isEmpty) return const SizedBox.shrink();
    return AppCard(
      gradient: AppColors.cardGradient,
      onTap: () => context.push('/auction/${dash.liveAuctionId}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('Live Auction', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
          const Spacer(),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(20)), child: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.circle, size: 8, color: Colors.white), SizedBox(width: 4), Text('LIVE', style: TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w700))])),
        ]),
        const SizedBox(height: 10),
        Text(dash.liveAuctionName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
        Text('Fund: ${AppUtils.formatCurrency(dash.liveAuctionFund)}', style: const TextStyle(fontSize: 13, color: Colors.white70)),
        const SizedBox(height: 14),
        Container(padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)), child: const Center(child: Text('Place Bid →', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15)))),
      ]),
    );
  }

  Widget _buildRecentActivity(BuildContext context, NotificationProvider notifProvider) {
    final notifs = notifProvider.notifications.take(4).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title: 'Recent Activity', actionLabel: 'View All', onAction: () => context.push(AppRoutes.notifications)),
      const SizedBox(height: 12),
      if (notifs.isEmpty)
        const AppEmptyState(icon: Icons.notifications_none_rounded, title: 'No recent activity')
      else
        ...notifs.map((n) {
          final color = _notifColor(n.type);
          return AppCard(
            onTap: () { context.read<NotificationProvider>().markAsRead(n.notificationId); if (n.actionRoute.isNotEmpty) context.push(n.actionRoute); },
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)), child: Icon(_notifIcon(n.type), color: color, size: 18)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700, fontSize: 13, color: AppColors.textPrimary)),
                Text(n.message, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
              ])),
              Text(AppUtils.timeAgo(n.createdAt), style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
              if (!n.isRead) Container(width: 8, height: 8, margin: const EdgeInsets.only(left: 6), decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            ]),
          );
        }),
    ]);
  }

  Color _notifColor(String type) {
    switch (type) {
      case 'payment': return AppColors.success;
      case 'auction': return AppColors.primary;
      case 'group': return AppColors.secondary;
      case 'lottery': return const Color(0xFF8B5CF6);
      default: return AppColors.textSecondary;
    }
  }

  IconData _notifIcon(String type) {
    switch (type) {
      case 'payment': return Icons.payment_rounded;
      case 'auction': return Icons.gavel_rounded;
      case 'group': return Icons.group_rounded;
      case 'lottery': return Icons.casino_rounded;
      default: return Icons.notifications_rounded;
    }
  }
}
