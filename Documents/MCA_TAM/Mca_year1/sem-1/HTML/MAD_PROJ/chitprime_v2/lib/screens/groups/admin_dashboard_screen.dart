import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../config/app_colors.dart';
import '../../models/group_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common_widgets.dart';
import 'create_group_screen.dart';
import 'edit_group_screen.dart';
import 'escrow_screen.dart';
import 'group_dashboard_screen.dart';
import 'member_management_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  final _firestore = FirestoreService();
  String? _selectedGroupId;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adminUid = context.watch<AuthProvider>().currentUser?.uid;

    if (adminUid == null || adminUid.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Admin Dashboard',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: Colors.white),
            onPressed: () => _push(context, const CreateGroupScreen()),
            tooltip: 'Create group',
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: AppColors.accent,
          labelStyle:
              GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
          tabs: const [
            Tab(
                icon: Icon(Icons.insights_outlined, size: 18),
                text: 'Overview'),
            Tab(
                icon: Icon(Icons.group_work_outlined, size: 18),
                text: 'Groups'),
            Tab(icon: Icon(Icons.people_outline, size: 18), text: 'Members'),
            Tab(
                icon: Icon(Icons.account_balance_wallet_outlined, size: 18),
                text: 'Escrow'),
            Tab(
                icon: Icon(Icons.receipt_long_outlined, size: 18),
                text: 'Payments'),
          ],
        ),
      ),
      body: StreamBuilder<List<GroupModel>>(
        stream: context.read<GroupProvider>().adminGroupsStream(adminUid),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return TabBarView(
              controller: _tab,
              children: const [
                _LoadingTab(),
                _LoadingTab(),
                _LoadingTab(),
                _LoadingTab(),
                _LoadingTab(),
              ],
            );
          }

          if (snap.hasError) {
            return TabBarView(
              controller: _tab,
              children: const [
                _ErrorTab(),
                _ErrorTab(),
                _ErrorTab(),
                _ErrorTab(),
                _ErrorTab(),
              ],
            );
          }

          final groups = snap.data ?? [];
          final selectedGroup = _selectedGroup(groups);

          return TabBarView(
            controller: _tab,
            children: [
              _OverviewTab(groups: groups),
              _GroupsTab(groups: groups),
              _MembersTab(
                groups: groups,
                selectedGroup: selectedGroup,
                selectedGroupId: selectedGroup?.groupId,
                onSelectGroup: (id) => setState(() => _selectedGroupId = id),
              ),
              _EscrowDashboardTab(
                groups: groups,
                selectedGroup: selectedGroup,
                selectedGroupId: selectedGroup?.groupId,
                onSelectGroup: (id) => setState(() => _selectedGroupId = id),
              ),
              _PaymentsDashboardTab(
                groups: groups,
                selectedGroup: selectedGroup,
                selectedGroupId: selectedGroup?.groupId,
                firestore: _firestore,
                onSelectGroup: (id) => setState(() => _selectedGroupId = id),
              ),
            ],
          );
        },
      ),
    );
  }

  GroupModel? _selectedGroup(List<GroupModel> groups) {
    if (groups.isEmpty) return null;
    if (_selectedGroupId == null) return groups.first;
    for (final group in groups) {
      if (group.groupId == _selectedGroupId) return group;
    }
    return groups.first;
  }
}

class _OverviewTab extends StatelessWidget {
  final List<GroupModel> groups;

  const _OverviewTab({required this.groups});

  @override
  Widget build(BuildContext context) {
    final totalMembers =
        groups.fold<int>(0, (sum, group) => sum + group.memberCount);
    final totalCapacity =
        groups.fold<int>(0, (sum, group) => sum + group.maxMembers);
    final activeGroups = groups.where((group) => group.isActive).length;
    final projectedPool = groups.fold<double>(
      0,
      (sum, group) => sum + group.entryAmount * group.maxMembers,
    );
    final collectedEntry = groups.fold<double>(
      0,
      (sum, group) => sum + group.entryAmount * group.memberCount,
    );
    final availableSeats = totalCapacity - totalMembers;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _AdminHeroCard(
          totalGroups: groups.length,
          totalMembers: totalMembers,
          projectedPool: projectedPool,
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _StatCard(
              icon: Icons.group_work_outlined,
              label: 'Total Groups',
              value: '${groups.length}',
              color: AppColors.primary,
            ),
            _StatCard(
              icon: Icons.verified_outlined,
              label: 'Active Groups',
              value: '$activeGroups',
              color: AppColors.success,
            ),
            _StatCard(
              icon: Icons.people_outline,
              label: 'Members',
              value: '$totalMembers',
              color: AppColors.secondary,
            ),
            _StatCard(
              icon: Icons.event_seat_outlined,
              label: 'Open Seats',
              value: '${availableSeats < 0 ? 0 : availableSeats}',
              color: AppColors.warning,
            ),
            _StatCard(
              icon: Icons.payments_outlined,
              label: 'Entry Held',
              value: 'Rs. ${collectedEntry.toStringAsFixed(0)}',
              color: AppColors.accent,
            ),
            _StatCard(
              icon: Icons.account_balance_wallet_outlined,
              label: 'Full Pool',
              value: 'Rs. ${projectedPool.toStringAsFixed(0)}',
              color: AppColors.info,
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _QuickAction(
                icon: Icons.add_circle_outline,
                label: 'Create Group',
                color: AppColors.primary,
                onTap: () => _push(context, const CreateGroupScreen()),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickAction(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Escrow',
                color: AppColors.accent,
                onTap: () => _push(context, const EscrowScreen()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        _SectionHeader(title: 'Recently Created', count: groups.length),
        const SizedBox(height: 10),
        if (groups.isEmpty)
          EmptyStateWidget(
            icon: Icons.group_add_outlined,
            title: 'No groups yet',
            subtitle: 'Create a group to start managing members.',
            actionLabel: 'Create Group',
            onAction: () => _push(context, const CreateGroupScreen()),
          )
        else
          ...groups.take(4).map((group) => _CompactGroupTile(group: group)),
      ],
    );
  }
}

class _GroupsTab extends StatelessWidget {
  final List<GroupModel> groups;

  const _GroupsTab({required this.groups});

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.group_add_outlined,
        title: 'No groups yet',
        subtitle: 'Create your first group to manage members and escrow.',
        actionLabel: 'Create Group',
        onAction: () => _push(context, const CreateGroupScreen()),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: groups.length,
      itemBuilder: (context, index) => _AdminGroupCard(group: groups[index]),
    );
  }
}

class _MembersTab extends StatelessWidget {
  final List<GroupModel> groups;
  final GroupModel? selectedGroup;
  final String? selectedGroupId;
  final ValueChanged<String> onSelectGroup;

  const _MembersTab({
    required this.groups,
    required this.selectedGroup,
    required this.selectedGroupId,
    required this.onSelectGroup,
  });

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty || selectedGroup == null) {
      return const EmptyStateWidget(
        icon: Icons.people_outline,
        title: 'No members to manage',
        subtitle: 'Members will appear after you create a group.',
      );
    }

    return Column(
      children: [
        _GroupSelector(
          groups: groups,
          selectedGroupId: selectedGroupId,
          onSelectGroup: onSelectGroup,
        ),
        Expanded(child: MemberManagementScreen(group: selectedGroup!)),
      ],
    );
  }
}

class _EscrowDashboardTab extends StatelessWidget {
  final List<GroupModel> groups;
  final GroupModel? selectedGroup;
  final String? selectedGroupId;
  final ValueChanged<String> onSelectGroup;

  const _EscrowDashboardTab({
    required this.groups,
    required this.selectedGroup,
    required this.selectedGroupId,
    required this.onSelectGroup,
  });

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty || selectedGroup == null) {
      return const EmptyStateWidget(
        icon: Icons.account_balance_wallet_outlined,
        title: 'No escrow records',
        subtitle: 'Escrow will appear once groups and payments are created.',
      );
    }

    return Column(
      children: [
        _GroupSelector(
          groups: groups,
          selectedGroupId: selectedGroupId,
          onSelectGroup: onSelectGroup,
        ),
        Expanded(
          child: EscrowScreen(group: selectedGroup!, showAppBar: false),
        ),
      ],
    );
  }
}

class _PaymentsDashboardTab extends StatelessWidget {
  final List<GroupModel> groups;
  final GroupModel? selectedGroup;
  final String? selectedGroupId;
  final FirestoreService firestore;
  final ValueChanged<String> onSelectGroup;

  const _PaymentsDashboardTab({
    required this.groups,
    required this.selectedGroup,
    required this.selectedGroupId,
    required this.firestore,
    required this.onSelectGroup,
  });

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty || selectedGroup == null) {
      return const EmptyStateWidget(
        icon: Icons.receipt_long_outlined,
        title: 'No payment data',
        subtitle: 'Payment status will appear once members join groups.',
      );
    }

    return Column(
      children: [
        _GroupSelector(
          groups: groups,
          selectedGroupId: selectedGroupId,
          onSelectGroup: onSelectGroup,
        ),
        Expanded(
          child:
              _PaymentsPreviewTab(group: selectedGroup!, firestore: firestore),
        ),
      ],
    );
  }
}

class _GroupSelector extends StatelessWidget {
  final List<GroupModel> groups;
  final String? selectedGroupId;
  final ValueChanged<String> onSelectGroup;

  const _GroupSelector({
    required this.groups,
    required this.selectedGroupId,
    required this.onSelectGroup,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: groups.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final group = groups[index];
          final selected = group.groupId == selectedGroupId;
          return ChoiceChip(
            selected: selected,
            label: Text(group.groupName),
            onSelected: (_) => onSelectGroup(group.groupId),
            selectedColor: AppColors.primary,
            labelStyle: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textPrimary,
            ),
            backgroundColor: AppColors.surface,
            side: BorderSide(
              color: selected ? AppColors.primary : AppColors.divider,
            ),
          );
        },
      ),
    );
  }
}

class _AdminHeroCard extends StatelessWidget {
  final int totalGroups;
  final int totalMembers;
  final double projectedPool;

  const _AdminHeroCard({
    required this.totalGroups,
    required this.totalMembers,
    required this.projectedPool,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Admin Overview',
            style: GoogleFonts.poppins(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'All groups created by this admin account.',
            style: GoogleFonts.poppins(fontSize: 13, color: Colors.white70),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                  child: _HeroStat(label: 'Groups', value: '$totalGroups')),
              const SizedBox(width: 8),
              Expanded(
                  child: _HeroStat(label: 'Members', value: '$totalMembers')),
              const SizedBox(width: 8),
              Expanded(
                child: _HeroStat(
                  label: 'Pool',
                  value: 'Rs. ${projectedPool.toStringAsFixed(0)}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;

  const _HeroStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(label,
              style: GoogleFonts.poppins(fontSize: 10, color: Colors.white70)),
        ],
      ),
    );
  }
}

class _AdminGroupCard extends StatelessWidget {
  final GroupModel group;

  const _AdminGroupCard({required this.group});

  @override
  Widget build(BuildContext context) {
    final progress =
        group.maxMembers > 0 ? group.memberCount / group.maxMembers : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _push(context, GroupDashboardScreen(group: group)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _GroupInitial(group: group),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          group.groupName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Code ${group.groupCode}',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(
                      status: group.isActive ? 'active' : 'paused',
                      small: true),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _InfoPill(
                      icon: Icons.people_outline,
                      label: '${group.memberCount}/${group.maxMembers}'),
                  _InfoPill(
                      icon: Icons.payments_outlined,
                      label: 'Rs. ${group.entryAmount.toStringAsFixed(0)}'),
                  _InfoPill(
                      icon: Icons.folder_outlined,
                      label: '${group.subGroupCount} sub-groups'),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 7,
                  backgroundColor: AppColors.surface,
                  color: group.isFull ? AppColors.warning : AppColors.secondary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _push(context, GroupDashboardScreen(group: group)),
                      icon: const Icon(Icons.open_in_new, size: 17),
                      label: const Text('Open'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () =>
                        _push(context, EditGroupScreen(group: group)),
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: 'Edit group',
                  ),
                  IconButton(
                    onPressed: () => Share.share(
                      'Join "${group.groupName}" on ChitPrime using code: ${group.groupCode}',
                    ),
                    icon: const Icon(Icons.share_outlined),
                    tooltip: 'Share code',
                  ),
                  IconButton(
                    onPressed: () => _deleteGroup(context, group),
                    icon: const Icon(Icons.delete_outline,
                        color: AppColors.error),
                    tooltip: 'Delete group',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteGroup(BuildContext context, GroupModel group) async {
    final confirm = await showConfirmationDialog(
      context,
      title: 'Delete Group',
      message: 'Permanently delete "${group.groupName}"?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirm || !context.mounted) return;
    await context.read<GroupProvider>().deleteGroup(group.groupId);
  }
}

class _CompactGroupTile extends StatelessWidget {
  final GroupModel group;

  const _CompactGroupTile({required this.group});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: _GroupInitial(group: group),
        title: Text(
          group.groupName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${group.memberCount}/${group.maxMembers} members',
          style:
              GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing:
            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        onTap: () => _push(context, GroupDashboardScreen(group: group)),
      ),
    );
  }
}

class _PaymentsPreviewTab extends StatelessWidget {
  final GroupModel group;
  final FirestoreService firestore;

  const _PaymentsPreviewTab({required this.group, required this.firestore});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: firestore.groupMembersStream(group.groupId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const _LoadingTab();
        }

        final members = snap.data ?? [];
        final paid = members.where((m) => m['paymentStatus'] == 'paid').length;
        final pending = members
            .where((m) =>
                m['paymentStatus'] == 'pending' || m['paymentStatus'] == null)
            .length;
        final overdue =
            members.where((m) => m['paymentStatus'] == 'overdue').length;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppColors.tealGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(child: _PayStat(label: 'Paid', value: '$paid')),
                  Expanded(
                      child: _PayStat(label: 'Pending', value: '$pending')),
                  Expanded(
                      child: _PayStat(label: 'Overdue', value: '$overdue')),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (members.isEmpty)
              const EmptyStateWidget(
                icon: Icons.payment_outlined,
                title: 'No payment data',
                subtitle: 'Payment status will appear once members join.',
              )
            else
              ...members.map((member) => _PaymentMemberTile(
                    group: group,
                    member: member,
                    firestore: firestore,
                  )),
          ],
        );
      },
    );
  }
}

class _PaymentMemberTile extends StatelessWidget {
  final GroupModel group;
  final Map<String, dynamic> member;
  final FirestoreService firestore;

  const _PaymentMemberTile({
    required this.group,
    required this.member,
    required this.firestore,
  });

  @override
  Widget build(BuildContext context) {
    final name = member['name'] ?? 'Member';
    final uid = member['uid'] ?? '';
    final status = member['paymentStatus'] ?? 'pending';
    final color = member['avatarColor'] ?? '#3B82F6';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: AvatarWidget(name: name, color: color, size: 40),
        title: Text(
          name,
          style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          'Entry amount: Rs. ${group.entryAmount.toStringAsFixed(0)}',
          style:
              GoogleFonts.poppins(fontSize: 11, color: AppColors.textSecondary),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StatusBadge(status: status, small: true),
            PopupMenuButton<String>(
              onSelected: (value) async {
                final subGroups =
                    await firestore.subGroupsStream(group.groupId).first;
                for (final subGroup in subGroups) {
                  await firestore.updatePaymentStatus(
                      subGroup.subGroupId, uid, value);
                }
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Payment status updated to $value'),
                    backgroundColor: AppColors.success,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'paid', child: Text('Mark Paid')),
                PopupMenuItem(value: 'pending', child: Text('Mark Pending')),
                PopupMenuItem(value: 'overdue', child: Text('Mark Overdue')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupInitial extends StatelessWidget {
  final GroupModel group;

  const _GroupInitial({required this.group});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          group.groupName.isNotEmpty ? group.groupName[0].toUpperCase() : 'G',
          style: GoogleFonts.poppins(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        height: 82,
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;

  const _SectionHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          '$count total',
          style:
              GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _PayStat extends StatelessWidget {
  final String label;
  final String value;

  const _PayStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        Text(label,
            style: GoogleFonts.poppins(fontSize: 12, color: Colors.white70)),
      ],
    );
  }
}

class _LoadingTab extends StatelessWidget {
  const _LoadingTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: List.generate(
        5,
        (_) => const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: ShimmerLoader(height: 90),
        ),
      ),
    );
  }
}

class _ErrorTab extends StatelessWidget {
  const _ErrorTab();

  @override
  Widget build(BuildContext context) {
    return const EmptyStateWidget(
      icon: Icons.error_outline,
      title: 'Unable to load dashboard',
      subtitle: 'Please check your connection and try again.',
    );
  }
}

void _push(BuildContext context, Widget screen) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
}
