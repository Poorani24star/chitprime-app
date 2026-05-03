import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../config/app_colors.dart';
import '../../models/group_model.dart';
import '../../models/sub_group_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../providers/sub_group_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common_widgets.dart';
import 'create_sub_group_screen.dart';
import 'sub_group_dashboard_screen.dart';
import 'edit_group_screen.dart';
import 'admin_dashboard_screen.dart';
import 'member_management_screen.dart';
import 'escrow_screen.dart';

class GroupDashboardScreen extends StatelessWidget {
  final GroupModel group;
  const GroupDashboardScreen({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final currentUser = authProvider.currentUser;
    final isAdmin = currentUser?.uid == group.adminUid;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 0,
            pinned: true,
            flexibleSpace: Container(
              decoration:
                  const BoxDecoration(gradient: AppColors.primaryGradient),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              group.groupName,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.share, color: Colors.white),
                onPressed: () => Share.share(
                  'Join my ChitPrime group "${group.groupName}" using code: ${group.groupCode}',
                ),
              ),
              if (isAdmin)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Colors.white),
                  onSelected: (val) => _handleAdminAction(context, val),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit Group')),
                    PopupMenuItem(
                        value: 'reports', child: Text('Admin Dashboard')),
                    PopupMenuItem(
                        value: 'members', child: Text('Manage Members')),
                    PopupMenuItem(value: 'escrow', child: Text('Escrow')),
                    PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete Group',
                            style: TextStyle(color: AppColors.error))),
                  ],
                ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _GroupInfoCard(group: group),
                  const SizedBox(height: 16),
                  _MembersPreviewCard(groupId: group.groupId),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Chit Sub-Groups',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (isAdmin)
                        TextButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CreateSubGroupScreen(
                                  parentGroupId: group.groupId),
                            ),
                          ),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Add'),
                          style: TextButton.styleFrom(
                              foregroundColor: AppColors.accent),
                        ),
                    ],
                  ),
                  Text(
                    'Select a group to participate',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
          _SubGroupsList(
            parentGroupId: group.groupId,
            currentUser: currentUser,
            isAdmin: isAdmin,
          ),
        ],
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      CreateSubGroupScreen(parentGroupId: group.groupId),
                ),
              ),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  void _handleAdminAction(BuildContext context, String action) {
    switch (action) {
      case 'edit':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => EditGroupScreen(group: group)),
        );
        break;
      case 'reports':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
        );
        break;
      case 'members':
        Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => MemberManagementScreen(group: group)),
        );
        break;
      case 'escrow':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => EscrowScreen(group: group)),
        );
        break;
      case 'delete':
        showConfirmationDialog(
          context,
          title: 'Delete Group',
          message:
              'Permanently delete "${group.groupName}"? This cannot be undone.',
          confirmLabel: 'Delete',
          isDestructive: true,
        ).then((confirm) async {
          if (confirm && context.mounted) {
            final success =
                await context.read<GroupProvider>().deleteGroup(group.groupId);
            if (success && context.mounted) {
              Navigator.of(context).popUntil((r) => r.isFirst);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Group deleted'),
                  backgroundColor: AppColors.error,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          }
        });
        break;
    }
  }
}

class _GroupInfoCard extends StatelessWidget {
  final GroupModel group;
  const _GroupInfoCard({required this.group});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              group.groupName,
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            if (group.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                group.description,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InfoChip(
                  icon: Icons.tag,
                  label: group.groupCode,
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: group.groupCode));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Group code copied! 📋'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
                _InfoChip(
                  icon: Icons.people_outline,
                  label: '${group.memberCount} Members',
                ),
                _InfoChip(
                  icon: Icons.calendar_today_outlined,
                  label: _formatDate(group.createdAt),
                ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => Share.share(
                'Join my ChitPrime group "${group.groupName}" using code: ${group.groupCode}',
              ),
              icon: const Icon(Icons.share_outlined, size: 18),
              label: const Text('Invite Members'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 44),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year.toString().substring(2)}';
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _InfoChip({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: onTap != null
              ? Border.all(color: AppColors.primary.withValues(alpha: 0.3))
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 4),
              const Icon(Icons.copy, size: 12, color: AppColors.primary),
            ],
          ],
        ),
      ),
    );
  }
}

class _MembersPreviewCard extends StatelessWidget {
  final String groupId;
  const _MembersPreviewCard({required this.groupId});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.divider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Members',
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                TextButton(
                  onPressed: () {},
                  child: const Text('View All →'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            StreamBuilder<List<Map<String, dynamic>>>(
              stream: FirestoreService().groupMembersStream(groupId),
              builder: (context, snap) {
                final members = snap.data ?? [];
                if (members.isEmpty) {
                  return Text(
                    'No members yet',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  );
                }
                final shown = members.take(8).toList();
                final extra = members.length - 8;
                return Row(
                  children: [
                    ...shown.map((m) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: AvatarWidget(
                            name: m['name'] ?? '?',
                            color: m['avatarColor'] ?? '#3B82F6',
                            size: 36,
                          ),
                        )),
                    if (extra > 0)
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Center(
                          child: Text(
                            '+$extra',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SubGroupsList extends StatelessWidget {
  final String parentGroupId;
  final dynamic currentUser;
  final bool isAdmin;
  const _SubGroupsList({
    required this.parentGroupId,
    required this.currentUser,
    required this.isAdmin,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<SubGroupModel>>(
      stream: FirestoreService().subGroupsStream(parentGroupId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return SliverList(
            delegate: SliverChildBuilderDelegate(
              (_, __) => const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: ShimmerLoader(height: 160),
              ),
              childCount: 3,
            ),
          );
        }

        final subGroups = snap.data ?? [];

        if (subGroups.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: EmptyStateWidget(
                icon: Icons.folder_open_outlined,
                title: 'No sub-groups yet',
                subtitle:
                    'The admin can create chit sub-groups for this circle',
                actionLabel: isAdmin ? 'Create Sub-Group' : null,
                onAction: isAdmin
                    ? () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CreateSubGroupScreen(
                                parentGroupId: parentGroupId),
                          ),
                        )
                    : null,
              ),
            ),
          );
        }

        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: _SubGroupCard(
                subGroup: subGroups[i],
                currentUser: currentUser,
                isAdmin: isAdmin,
              ),
            ),
            childCount: subGroups.length,
          ),
        );
      },
    );
  }
}

class _SubGroupCard extends StatelessWidget {
  final SubGroupModel subGroup;
  final dynamic currentUser;
  final bool isAdmin;
  const _SubGroupCard({
    required this.subGroup,
    required this.currentUser,
    required this.isAdmin,
  });

  @override
  Widget build(BuildContext context) {
    final isMember =
        currentUser != null && (subGroup.adminUid == currentUser.uid);
    final progress = subGroup.totalMembers > 0
        ? subGroup.currentMembers / subGroup.totalMembers
        : 0.0;
    final cycleProgress = subGroup.cycleDuration > 0
        ? subGroup.currentCycle / subGroup.cycleDuration
        : 0.0;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SubGroupDashboardScreen(subGroup: subGroup),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _FundTypeChip(fundType: subGroup.fundType),
                  const SizedBox(width: 8),
                  StatusBadge(status: subGroup.status),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                subGroup.subGroupName,
                style: GoogleFonts.poppins(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '₹${subGroup.monthlyContribution.toStringAsFixed(0)}/month  ·  ${subGroup.cycleDuration} months  ·  ${subGroup.currentMembers}/${subGroup.totalMembers} members',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Members',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress.clamp(0.0, 1.0),
                            backgroundColor: AppColors.surface,
                            color: AppColors.secondary,
                            minHeight: 6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cycle ${subGroup.currentCycle}/${subGroup.cycleDuration}',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: cycleProgress.clamp(0.0, 1.0),
                            backgroundColor: AppColors.surface,
                            color: AppColors.accent,
                            minHeight: 6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              SubGroupDashboardScreen(subGroup: subGroup),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: const Text('Enter Group →'),
                    ),
                  ),
                  if (!isMember && !isAdmin) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _showJoinSheet(context),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          backgroundColor: AppColors.secondary,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: const Text('Join'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showJoinSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Join ${subGroup.subGroupName}',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Monthly contribution: ₹${subGroup.monthlyContribution.toStringAsFixed(0)}\nCycle: ${subGroup.cycleDuration} months\nMembers: ${subGroup.currentMembers}/${subGroup.totalMembers}',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                final subGroupProvider = context.read<SubGroupProvider>();
                final user = context.read<AuthProvider>().currentUser;
                if (user == null) return;
                final success = await subGroupProvider.joinSubGroup(
                  subGroup.subGroupId,
                  user,
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(success
                          ? 'Joined ${subGroup.subGroupName}! 🎉'
                          : 'Failed to join group'),
                      backgroundColor:
                          success ? AppColors.success : AppColors.error,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              child: const Text('Confirm & Join'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FundTypeChip extends StatelessWidget {
  final String fundType;
  const _FundTypeChip({required this.fundType});

  @override
  Widget build(BuildContext context) {
    final Map<String, Map<String, dynamic>> types = {
      'auction': {'icon': '🔨', 'label': 'Auction', 'color': AppColors.accent},
      'lottery': {'icon': '🎲', 'label': 'Lottery', 'color': AppColors.info},
      'on_request': {
        'icon': '📋',
        'label': 'On-request',
        'color': AppColors.secondary
      },
      'festival': {
        'icon': '🎉',
        'label': 'Festival',
        'color': AppColors.warning
      },
    };
    final t = types[fundType] ?? types['auction']!;
    final color = t['color'] as Color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '${t['icon']} ${t['label']}',
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
