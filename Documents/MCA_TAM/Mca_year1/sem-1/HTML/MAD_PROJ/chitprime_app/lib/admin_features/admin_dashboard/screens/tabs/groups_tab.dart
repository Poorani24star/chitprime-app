import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../group_management/providers/group_management_provider.dart';
import '../../../../data/repositories/group_repository.dart';
import '../../../../data/models/group_model.dart';

class GroupsTab extends StatefulWidget {
  const GroupsTab({super.key});
  @override
  State<GroupsTab> createState() => _GroupsTabState();
}

class _GroupsTabState extends State<GroupsTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GroupManagementProvider>().loadGroups();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GroupManagementProvider>();

    // Show success/error snackbars
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (provider.successMessage != null) {
        showSnack(context, provider.successMessage!);
        provider.clearMessages();
      }
      if (provider.error != null) {
        showSnack(context, provider.error!, isError: true);
        provider.clearMessages();
      }
    });

    return Column(children: [
      // Header with Create button
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Row(children: [
          const Text('All Groups', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const Spacer(),
          GestureDetector(
            onTap: () => _showCreateGroupDialog(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(10)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.add_rounded, color: Colors.white, size: 18),
                SizedBox(width: 6),
                Text('Create Group', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
              ]),
            ),
          ),
        ]),
      ),
      // Filter chips
      _buildFilters(provider),
      // Groups list — real-time stream
      Expanded(
        child: StreamBuilder<List<GroupModel>>(
          stream: provider.allGroupsStream(),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final all = snap.data ?? [];
            final groups = provider.filteredGroups.isEmpty && all.isNotEmpty
                ? all
                : all.where((g) => provider.filteredGroups.any((fg) => fg.groupId == g.groupId)).toList();
            if (groups.isEmpty) {
              return const AppEmptyState(icon: Icons.group_outlined, title: 'No groups found', subtitle: 'Create a group to get started');
            }
            return RefreshIndicator(
              onRefresh: () => provider.loadGroups(),
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: groups.length,
                itemBuilder: (_, i) => _GroupAdminCard(group: groups[i]),
              ),
            );
          },
        ),
      ),
    ]);
  }

  Widget _buildFilters(GroupManagementProvider provider) {
    final filters = ['all', 'active', 'suspended', 'completed'];
    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        itemCount: filters.length,
        itemBuilder: (_, i) {
          final f = filters[i];
          final sel = provider.filter == f;
          return GestureDetector(
            onTap: () => provider.setFilter(f),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: sel ? AppColors.primary : AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(f[0].toUpperCase() + f.substring(1),
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: sel ? Colors.white : AppColors.primary)),
            ),
          );
        },
      ),
    );
  }

  void _showCreateGroupDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    double contribution = 5000;
    int members = 20;
    int duration = 12;
    bool loading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Create New Group', style: TextStyle(fontWeight: FontWeight.w700)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(hintText: 'Group Name *', prefixIcon: Icon(Icons.group_rounded))),
              const SizedBox(height: 12),
              TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(hintText: 'Description (optional)', prefixIcon: Icon(Icons.description_rounded))),
              const SizedBox(height: 12),
              _dialogSlider('Monthly Contribution', '₹${contribution.toInt()}', contribution, 1000, 100000, (v) => setS(() => contribution = v)),
              _dialogSlider('Total Members', '$members', members.toDouble(), 5, 50, (v) => setS(() => members = v.toInt())),
              _dialogSlider('Duration (months)', '$duration months', duration.toDouble(), 6, 36, (v) => setS(() => duration = v.toInt())),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.infoLight, borderRadius: BorderRadius.circular(10)),
                child: Column(children: [
                  _summaryRow('Total Pool', AppUtils.formatCurrency(contribution * members)),
                  _summaryRow('Net Payout', AppUtils.formatCurrency(contribution * members * 0.9682), bold: true),
                ]),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: loading ? null : () async {
                if (nameCtrl.text.trim().isEmpty) { showSnack(context, 'Group name is required', isError: true); return; }
                setS(() => loading = true);
                final id = await context.read<GroupManagementProvider>().createGroup({
                  'groupName': nameCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  'monthlyContribution': contribution,
                  'totalMembers': members,
                  'cycleDuration': duration,
                  'isPublic': true,
                });
                if (ctx.mounted) Navigator.pop(ctx);
                if (id.isNotEmpty && context.mounted) showSnack(context, 'Group created! All members notified 🎉');
              },
              child: loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Create & Notify'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dialogSlider(String label, String value, double current, double min, double max, ValueChanged<double> onChanged) {
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
      ]),
      Slider(value: current.clamp(min, max), min: min, max: max, activeColor: AppColors.primary, onChanged: onChanged),
    ]);
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: TextStyle(fontSize: 12, color: bold ? AppColors.textPrimary : AppColors.textSecondary, fontWeight: bold ? FontWeight.w600 : FontWeight.w400)),
      Text(value, style: TextStyle(fontSize: 12, color: bold ? AppColors.primary : AppColors.textPrimary, fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
    ]),
  );
}

class _GroupAdminCard extends StatefulWidget {
  final GroupModel group;
  const _GroupAdminCard({required this.group});
  @override
  State<_GroupAdminCard> createState() => _GroupAdminCardState();
}

class _GroupAdminCardState extends State<_GroupAdminCard> {
  bool _expanded = false;
  Map<String, dynamic>? _paymentStatus;

  @override
  Widget build(BuildContext context) {
    final provider = context.read<GroupManagementProvider>();
    final g = widget.group;
    final statusColor = g.status == 'active' ? AppColors.success : g.status == 'suspended' ? AppColors.error : AppColors.textSecondary;

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header row
        Row(children: [
          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.group_rounded, color: Colors.white, size: 20)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(g.groupName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
            Text('${g.currentMembers}/${g.totalMembers} Members • Code: ${g.groupCode}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ])),
          StatusBadge(label: g.status.toUpperCase(), color: statusColor),
        ]),
        const SizedBox(height: 8),
        // Info chips
        Wrap(spacing: 6, runSpacing: 4, children: [
          _chip('Cycle ${g.currentCycle}/${g.cycleDuration}', AppColors.primary),
          _chip(AppUtils.formatCurrency(g.monthlyContribution) + '/mo', AppColors.secondary),
          _chip('Fund: ${AppUtils.formatCurrency(g.totalFund)}', AppColors.accent),
        ]),
        const SizedBox(height: 8),
        // Progress bar
        ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: g.progressPercent, backgroundColor: AppColors.divider, color: AppColors.primary, minHeight: 5)),
        const SizedBox(height: 10),
        // Copy code button
        GestureDetector(
          onTap: () {
            Clipboard.setData(ClipboardData(text: g.groupCode));
            showSnack(context, 'Group code ${g.groupCode} copied!');
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.primary.withValues(alpha: 0.2))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.copy_rounded, size: 14, color: AppColors.primary),
              const SizedBox(width: 6),
              Text('Code: ${g.groupCode}', style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        // Action buttons row 1
        Row(children: [
          Expanded(child: _actionBtn(g.status == 'active' ? 'Suspend' : 'Activate', g.status == 'active' ? Icons.pause_circle_rounded : Icons.play_circle_rounded, g.status == 'active' ? AppColors.error : AppColors.success, () async {
            if (g.status == 'active') await provider.suspendGroup(g.groupId);
            else await provider.reactivateGroup(g.groupId);
          })),
          const SizedBox(width: 8),
          Expanded(child: _actionBtn('Start Auction', Icons.gavel_rounded, AppColors.accent, () async {
            final id = await provider.startAuction(g.groupId);
            if (id.isNotEmpty && context.mounted) showSnack(context, 'Auction started! Members notified 🔨');
          })),
          const SizedBox(width: 8),
          Expanded(child: _actionBtn('More', Icons.more_horiz_rounded, AppColors.primary, () => setState(() => _expanded = !_expanded))),
        ]),
        // Expanded actions
        if (_expanded) ...[
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _actionBtn('Edit', Icons.edit_rounded, AppColors.secondary, () => _showEditDialog(context, g))),
            const SizedBox(width: 8),
            Expanded(child: _actionBtn('Members', Icons.people_rounded, AppColors.primary, () => _showMembersSheet(context, g))),
            const SizedBox(width: 8),
            Expanded(child: _actionBtn('Payments', Icons.payments_rounded, AppColors.success, () => _showPaymentStatus(context, g))),
          ]),
          const SizedBox(height: 8),
          _actionBtn('Delete Group', Icons.delete_rounded, AppColors.error, () => _confirmDelete(context, g), fullWidth: true),
        ],
        // Payment status display
        if (_paymentStatus != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(10)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _payChip('Paid', '${_paymentStatus!['paid']}', AppColors.success),
              _payChip('Pending', '${_paymentStatus!['pending']}', AppColors.warning),
              _payChip('Overdue', '${_paymentStatus!['overdue']}', AppColors.error),
              _payChip('Total', '${_paymentStatus!['total']}', AppColors.primary),
            ]),
          ),
        ],
      ]),
    );
  }

  Widget _chip(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(6)),
    child: Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500)),
  );

  Widget _payChip(String label, String value, Color color) => Column(children: [
    Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
    Text(label, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
  ]);

  Widget _actionBtn(String label, IconData icon, Color color, VoidCallback onTap, {bool fullWidth = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: fullWidth ? double.infinity : null,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8), border: Border.all(color: color.withValues(alpha: 0.2))),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  void _showEditDialog(BuildContext context, GroupModel g) {
    final nameCtrl = TextEditingController(text: g.groupName);
    final descCtrl = TextEditingController(text: g.description);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Group', style: TextStyle(fontWeight: FontWeight.w700)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Group Name', prefixIcon: Icon(Icons.group_rounded))),
          const SizedBox(height: 12),
          TextField(controller: descCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Description', prefixIcon: Icon(Icons.description_rounded))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await context.read<GroupManagementProvider>().editGroup(g.groupId, {'groupName': nameCtrl.text.trim(), 'description': descCtrl.text.trim()});
              if (success && context.mounted) showSnack(context, 'Group updated successfully!');
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  void _showMembersSheet(BuildContext context, GroupModel g) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 8, 0),
            child: Row(children: [
              Text('Members — ${g.groupName}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              const Spacer(),
              IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
            ]),
          ),
          Expanded(
            child: StreamBuilder(
          stream: GroupRepository().membersStream(g.groupId),
              builder: (context, snap) {
                final members = snap.data ?? [];
                if (members.isEmpty) return const AppEmptyState(icon: Icons.people_outline_rounded, title: 'No members yet');
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: members.length,
                  itemBuilder: (_, i) {
                    final m = members[i];
                    final statusColor = m.paymentStatus == 'paid' ? AppColors.success : m.paymentStatus == 'overdue' ? AppColors.error : AppColors.warning;
                    return AppCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        CircleAvatar(radius: 20, backgroundColor: AppColors.primary.withValues(alpha: 0.1), child: Text(AppUtils.getInitials(m.userName), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 13))),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(m.userName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
                          Text('Score: ${m.creditScore} • ${m.role.toUpperCase()}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        ])),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          StatusBadge(label: m.paymentStatus.toUpperCase(), color: statusColor),
                          if (!m.isAdmin) ...[
                            const SizedBox(height: 4),
                            GestureDetector(
                              onTap: () async {
                                Navigator.pop(context);
                                await GroupRepository().removeMember(g.groupId, m.uid);
                                if (context.mounted) showSnack(context, '${m.userName} removed from group');
                              },
                              child: const Text('Remove', style: TextStyle(fontSize: 11, color: AppColors.error, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ]),
                      ]),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  Future<void> _showPaymentStatus(BuildContext context, GroupModel g) async {
    final status = await context.read<GroupManagementProvider>().getPaymentStatus(g.groupId);
    setState(() => _paymentStatus = status);
  }

  void _confirmDelete(BuildContext context, GroupModel g) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(children: [Icon(Icons.warning_rounded, color: AppColors.error), SizedBox(width: 8), Text('Delete Group', style: TextStyle(fontWeight: FontWeight.w700))]),
        content: Text('Are you sure you want to delete "${g.groupName}"? All members will be notified. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              Navigator.pop(context);
              await context.read<GroupManagementProvider>().deleteGroup(g.groupId);
              if (context.mounted) showSnack(context, 'Group deleted. Members notified.');
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// Helper extension removed - use provider methods directly
