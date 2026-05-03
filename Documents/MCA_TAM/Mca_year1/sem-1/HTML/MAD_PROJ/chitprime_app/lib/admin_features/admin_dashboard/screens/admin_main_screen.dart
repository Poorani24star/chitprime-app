import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../admin_auth/providers/admin_auth_provider.dart';
import '../../admin_dashboard/providers/admin_dashboard_provider.dart';
import '../../group_management/providers/group_management_provider.dart';
import '../../transactions/providers/transaction_provider.dart';
import '../../fraud_detection/providers/fraud_provider.dart';
import '../../user_management/providers/user_management_provider.dart';
import 'tabs/overview_tab.dart';
import 'tabs/users_tab.dart';
import 'tabs/groups_tab.dart';
import 'tabs/transactions_tab.dart';
import 'tabs/fraud_tab.dart';
import 'tabs/reports_tab.dart';
import 'tabs/settings_tab.dart';

class AdminMainScreen extends StatefulWidget {
  const AdminMainScreen({super.key});
  @override
  State<AdminMainScreen> createState() => _AdminMainScreenState();
}

class _AdminMainScreenState extends State<AdminMainScreen> {
  int _currentIndex = 0;

  static const _navItems = [
    _NavItem(Icons.dashboard_rounded, Icons.dashboard_outlined, 'Overview'),
    _NavItem(Icons.people_rounded, Icons.people_outline_rounded, 'Users'),
    _NavItem(Icons.group_rounded, Icons.group_outlined, 'Groups'),
    _NavItem(Icons.receipt_long_rounded, Icons.receipt_long_outlined, 'Txns'),
    _NavItem(Icons.security_rounded, Icons.security_outlined, 'Fraud'),
    _NavItem(Icons.bar_chart_rounded, Icons.bar_chart_outlined, 'Reports'),
    _NavItem(Icons.settings_rounded, Icons.settings_outlined, 'Settings'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminDashboardProvider>().loadDashboard();
      context.read<GroupManagementProvider>().loadGroups();
      context.read<TransactionProvider>().loadTransactions();
      context.read<FraudProvider>().loadAlerts();
      context.read<UserManagementProvider>().loadUsers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AdminAuthProvider>();
    final fraudProvider = context.watch<FraudProvider>();
    final fraudCount = fraudProvider.openAlerts;

    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.shield_rounded, color: Colors.white, size: 18)),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('CHITPRIME Admin', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            Text(auth.adminRole, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ]),
        ]),
        actions: [
          // Fraud alert bell
          if (fraudCount > 0)
            Stack(children: [
              IconButton(icon: const Icon(Icons.notifications_rounded), onPressed: () => setState(() => _currentIndex = 4)),
              Positioned(right: 8, top: 8, child: Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle), child: Text('$fraudCount', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)))),
            ]),
          IconButton(icon: const Icon(Icons.logout_rounded), onPressed: () => _confirmLogout(context)),
        ],
      ),
      body: IndexedStack(index: _currentIndex, children: const [
        OverviewTab(), UsersTab(), GroupsTab(), TransactionsTab(), FraudTab(), ReportsTab(), SettingsTab(),
      ]),
      bottomNavigationBar: _buildBottomNav(fraudCount),
    );
  }

  Widget _buildBottomNav(int fraudCount) {
    return Container(
      decoration: BoxDecoration(color: AppColors.card, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, -2))]),
      child: SafeArea(
        child: SizedBox(
          height: 64,
          child: Row(
            children: _navItems.asMap().entries.map((e) {
              final i = e.key;
              final item = e.value;
              final isSelected = _currentIndex == i;
              final showBadge = i == 4 && fraudCount > 0;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _currentIndex = i),
                  behavior: HitTestBehavior.opaque,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary.withValues(alpha: 0.12) : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Stack(clipBehavior: Clip.none, children: [
                        Icon(isSelected ? item.activeIcon : item.icon, color: isSelected ? AppColors.primary : AppColors.textSecondary, size: 22),
                        if (showBadge) Positioned(right: -4, top: -4, child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle))),
                      ]),
                    ),
                    const SizedBox(height: 2),
                    Text(item.label, style: TextStyle(fontSize: 10, fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400, color: isSelected ? AppColors.primary : AppColors.textSecondary)),
                  ]),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await context.read<AdminAuthProvider>().logout();
              if (context.mounted) context.go(AppRoutes.adminLogin);
            },
            child: const Text('Logout', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}

class _NavItem {
  final IconData activeIcon;
  final IconData icon;
  final String label;
  const _NavItem(this.activeIcon, this.icon, this.label);
}
