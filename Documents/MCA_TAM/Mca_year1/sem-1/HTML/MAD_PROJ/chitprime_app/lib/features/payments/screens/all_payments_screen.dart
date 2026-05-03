import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../data/repositories/payment_repository.dart';
import '../../../data/models/payment_model.dart';

class AllPaymentsScreen extends StatefulWidget {
  const AllPaymentsScreen({super.key});
  @override
  State<AllPaymentsScreen> createState() => _AllPaymentsScreenState();
}

class _AllPaymentsScreenState extends State<AllPaymentsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().user?.userId ?? '';
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Payments'),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'History'),
            Tab(text: 'Pending'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _OverviewTab(uid: uid),
          _HistoryTab(
            uid: uid,
            filter: _filter,
            onFilterChanged: (f) => setState(() => _filter = f),
          ),
          _PendingTab(uid: uid),
        ],
      ),
    );
  }
}

// ── Overview Tab ──────────────────────────────────────────────────────────────

class _OverviewTab extends StatelessWidget {
  final String uid;
  const _OverviewTab({required this.uid});

  @override
  Widget build(BuildContext context) {
    if (uid.isEmpty) return const AppEmptyState(icon: Icons.payment_outlined, title: 'Please login');
    final repo = context.read<PaymentRepository>();
    return StreamBuilder<List<ContributionModel>>(
      stream: repo.userContributionsStream(uid),
      builder: (context, snap) {
        final contribs = snap.data ?? [];
        final total = contribs.where((c) => c.status == 'success').fold(0.0, (s, c) => s + c.amount);
        final successCount = contribs.where((c) => c.status == 'success').length;
        final pendingCount = contribs.where((c) => c.status == 'pending').length;

        return ListView(padding: const EdgeInsets.all(16), children: [
          // Summary card
          AppCard(
            gradient: AppColors.primaryGradient,
            child: Column(children: [
              const Text('Total Contributed', style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 8),
              Text(AppUtils.formatCurrency(total), style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: _statChip('${contribs.length}', 'Total', Colors.white)),
                Expanded(child: _statChip('$successCount', 'Success', AppColors.success)),
                Expanded(child: _statChip('$pendingCount', 'Pending', AppColors.warning)),
              ]),
            ]),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Groups with Pending Payment'),
          const SizedBox(height: 12),
          _PendingGroupsList(uid: uid),
          const SizedBox(height: 20),
          const SectionHeader(title: 'Recent Transactions'),
          const SizedBox(height: 12),
          if (snap.connectionState == ConnectionState.waiting)
            ...List.generate(3, (_) => const ShimmerCard())
          else if (contribs.isEmpty)
            const AppEmptyState(icon: Icons.receipt_long_outlined, title: 'No transactions yet', subtitle: 'Make your first contribution to get started')
          else
            ...contribs.take(5).map((c) => _txnCard(c)),
        ]);
      },
    );
  }

  Widget _statChip(String value, String label, Color color) => Column(children: [
    Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: color)),
    Text(label, style: const TextStyle(fontSize: 11, color: Colors.white70)),
  ]);

  Widget _txnCard(ContributionModel c) {
    final statusColor = c.status == 'success' ? AppColors.success : c.status == 'pending' ? AppColors.warning : AppColors.error;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(c.status == 'success' ? Icons.check_circle_rounded : Icons.pending_rounded, color: statusColor, size: 22)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.groupName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
          Text('Cycle ${c.cycleNumber} • ${c.paymentDate != null ? AppUtils.formatDate(c.paymentDate!) : 'Pending'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(AppUtils.formatCurrency(c.amount), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary)),
          StatusBadge(label: c.status.toUpperCase(), color: statusColor),
        ]),
      ]),
    );
  }
}

// ── Pending Groups List ───────────────────────────────────────────────────────

class _PendingGroupsList extends StatelessWidget {
  final String uid;
  const _PendingGroupsList({required this.uid});

  @override
  Widget build(BuildContext context) {
    if (uid.isEmpty) return const SizedBox.shrink();
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('groups')
          .where('memberUids', arrayContains: uid)
          .where('status', isEqualTo: 'active')
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return const AppEmptyState(icon: Icons.check_circle_outline_rounded, title: 'No pending payments!', subtitle: 'All contributions are up to date');
        }
        return Column(
          children: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance.collection('groups').doc(doc.id).collection('members').doc(uid).get(),
              builder: (context, memberSnap) {
                if (!memberSnap.hasData) return const SizedBox.shrink();
                final memberData = memberSnap.data!.data() as Map<String, dynamic>?;
                if (memberData == null || memberData['paymentStatus'] != 'pending') return const SizedBox.shrink();
                final amount = (data['monthlyContribution'] as num?)?.toDouble() ?? 0;
                return AppCard(
                  onTap: () => context.push('/payment/${doc.id}'),
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.payment_rounded, color: AppColors.warning, size: 20)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(data['groupName'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
                      Text('Cycle ${data['currentCycle']} • Due soon', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    ])),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(AppUtils.formatCurrency(amount), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary)),
                      const StatusBadge(label: 'PAY NOW', color: AppColors.warning),
                    ]),
                  ]),
                );
              },
            );
          }).toList(),
        );
      },
    );
  }
}

// ── History Tab ───────────────────────────────────────────────────────────────

class _HistoryTab extends StatelessWidget {
  final String uid;
  final String filter;
  final ValueChanged<String> onFilterChanged;
  const _HistoryTab({required this.uid, required this.filter, required this.onFilterChanged});

  @override
  Widget build(BuildContext context) {
    if (uid.isEmpty) return const AppEmptyState(icon: Icons.receipt_long_outlined, title: 'Please login');
    final repo = context.read<PaymentRepository>();
    return StreamBuilder<List<ContributionModel>>(
      stream: repo.userContributionsStream(uid),
      builder: (context, snap) {
        final all = snap.data ?? [];
        final filtered = filter == 'all' ? all : all.where((c) => c.status == filter).toList();
        return Column(children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: ['all', 'success', 'pending', 'failed'].map((f) => GestureDetector(
                onTap: () => onFilterChanged(f),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: filter == f ? AppColors.primary : AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(f.toUpperCase(), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: filter == f ? Colors.white : AppColors.primary)),
                ),
              )).toList(),
            ),
          ),
          Expanded(
            child: snap.connectionState == ConnectionState.waiting
                ? ListView.builder(padding: const EdgeInsets.all(16), itemCount: 5, itemBuilder: (_, __) => const ShimmerCard())
                : filtered.isEmpty
                    ? const AppEmptyState(icon: Icons.receipt_long_outlined, title: 'No transactions found')
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final c = filtered[i];
                          final statusColor = c.status == 'success' ? AppColors.success : c.status == 'pending' ? AppColors.warning : AppColors.error;
                          return AppCard(
                            padding: const EdgeInsets.all(14),
                            child: Column(children: [
                              Row(children: [
                                Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(c.status == 'success' ? Icons.check_circle_rounded : c.status == 'pending' ? Icons.pending_rounded : Icons.cancel_rounded, color: statusColor, size: 22)),
                                const SizedBox(width: 12),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(c.groupName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
                                  Text('Cycle ${c.cycleNumber} • ${c.paymentDate != null ? AppUtils.formatDate(c.paymentDate!) : 'Pending'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  Text('via ${c.paymentMethod}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                ])),
                                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                  Text(AppUtils.formatCurrency(c.amount), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary)),
                                  StatusBadge(label: c.status.toUpperCase(), color: statusColor),
                                ]),
                              ]),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(color: AppColors.inputFill, borderRadius: BorderRadius.circular(8)),
                                child: Row(children: [
                                  const Icon(Icons.receipt_outlined, size: 14, color: AppColors.textSecondary),
                                  const SizedBox(width: 6),
                                  Expanded(child: Text('TXN: ${c.transactionId}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))),
                                ]),
                              ),
                            ]),
                          );
                        },
                      ),
          ),
        ]);
      },
    );
  }
}

// ── Pending Tab ───────────────────────────────────────────────────────────────

class _PendingTab extends StatelessWidget {
  final String uid;
  const _PendingTab({required this.uid});

  @override
  Widget build(BuildContext context) {
    if (uid.isEmpty) return const AppEmptyState(icon: Icons.payment_outlined, title: 'Please login');
    final repo = context.read<PaymentRepository>();
    return StreamBuilder<List<ContributionModel>>(
      stream: repo.userContributionsStream(uid),
      builder: (context, snap) {
        final pending = (snap.data ?? []).where((c) => c.status == 'pending').toList();
        if (snap.connectionState == ConnectionState.waiting) {
          return ListView.builder(padding: const EdgeInsets.all(16), itemCount: 3, itemBuilder: (_, __) => const ShimmerCard());
        }
        if (pending.isEmpty) {
          return const AppEmptyState(icon: Icons.check_circle_outline_rounded, title: 'No pending payments!', subtitle: 'All your contributions are up to date 🎉');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: pending.length,
          itemBuilder: (_, i) {
            final c = pending[i];
            final daysLeft = c.dueDate.difference(DateTime.now()).inDays;
            return AppCard(
              onTap: () => context.push('/payment/${c.groupId}'),
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.payment_rounded, color: AppColors.warning, size: 24)),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.groupName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary)),
                  Text('Cycle ${c.cycleNumber}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  Text(daysLeft <= 0 ? 'Overdue!' : 'Due in $daysLeft days', style: TextStyle(fontSize: 12, color: daysLeft <= 0 ? AppColors.error : AppColors.warning, fontWeight: FontWeight.w600)),
                ])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(AppUtils.formatCurrency(c.amount), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: AppColors.textPrimary)),
                  const SizedBox(height: 6),
                  Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(8)), child: const Text('Pay Now', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600))),
                ]),
              ]),
            );
          },
        );
      },
    );
  }
}
