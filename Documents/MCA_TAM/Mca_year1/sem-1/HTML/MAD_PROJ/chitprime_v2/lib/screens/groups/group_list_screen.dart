import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../config/app_colors.dart';
import '../../config/app_strings.dart';
import '../../models/group_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../widgets/common_widgets.dart';
import '../auth/role_select_screen.dart';
import 'admin_dashboard_screen.dart';
import 'create_group_screen.dart';
import 'edit_group_screen.dart';
import 'group_dashboard_screen.dart';
import 'join_group_screen.dart';
import 'member_dashboard_screen.dart';

class GroupListScreen extends StatefulWidget {
  const GroupListScreen({super.key});

  @override
  State<GroupListScreen> createState() => _GroupListScreenState();
}

class _GroupListScreenState extends State<GroupListScreen> {
  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final currentUser = authProvider.currentUser;

    if (currentUser == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isAdmin = authProvider.isAdmin;

    return Scaffold(
      appBar: _buildAppBar(context, currentUser, isAdmin),
      body: isAdmin
          ? _AdminGroupsView(user: currentUser)
          : _MemberGroupsView(user: currentUser),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _push(context, const CreateGroupScreen()),
              icon: const Icon(Icons.add),
              label: const Text('Create'),
            )
          : FloatingActionButton.extended(
              onPressed: () => _push(context, const JoinGroupScreen()),
              icon: const Icon(Icons.vpn_key_outlined),
              label: const Text('Join'),
              backgroundColor: AppColors.secondary,
            ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    UserModel user,
    bool isAdmin,
  ) {
    return AppBar(
      elevation: 0,
      flexibleSpace: Container(
        decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      ),
      leading: GestureDetector(
        onTap: () => _showProfileBottomSheet(context, user),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child:
              AvatarWidget(name: user.name, color: user.avatarColor, size: 36),
        ),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAdmin ? Icons.admin_panel_settings : Icons.verified_user_outlined,
            size: 20,
            color: Colors.white,
          ),
          const SizedBox(width: 8),
          Text(
            AppStrings.appName,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
      actions: [
        if (isAdmin)
          IconButton(
            icon: const Icon(Icons.dashboard_customize_outlined,
                color: Colors.white),
            onPressed: () => _push(context, const AdminDashboardScreen()),
            tooltip: 'Admin dashboard',
          )
        else
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Colors.white),
            onPressed: () => _push(context, const MemberDashboardScreen()),
            tooltip: 'Member dashboard',
          ),
      ],
    );
  }

  void _showProfileBottomSheet(BuildContext context, UserModel user) {
    final isAdmin = user.role == 'admin';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.58,
        minChildSize: 0.35,
        maxChildSize: 0.85,
        expand: false,
        builder: (_, controller) => SingleChildScrollView(
          controller: controller,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                AvatarWidget(
                    name: user.name, color: user.avatarColor, size: 80),
                const SizedBox(height: 12),
                Text(
                  user.name,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color:
                        (isAdmin ? AppColors.adminGold : AppColors.memberBlue)
                            .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isAdmin ? 'Admin' : 'Member',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color:
                          isAdmin ? AppColors.adminGold : AppColors.memberBlue,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  user.email,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.logout, color: AppColors.error),
                  title: Text(
                    'Sign Out',
                    style: GoogleFonts.poppins(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final confirm = await showConfirmationDialog(
                      context,
                      title: 'Sign Out',
                      message: 'Sign out of CHITPRIME?',
                      confirmLabel: 'Sign Out',
                      isDestructive: true,
                    );
                    if (!confirm || !context.mounted) return;
                    await context.read<AuthProvider>().logout();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                          builder: (_) => const RoleSelectScreen()),
                      (route) => false,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminGroupsView extends StatefulWidget {
  final UserModel user;

  const _AdminGroupsView({required this.user});

  @override
  State<_AdminGroupsView> createState() => _AdminGroupsViewState();
}

class _AdminGroupsViewState extends State<_AdminGroupsView> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<GroupModel>>(
      stream: context.read<GroupProvider>().adminGroupsStream(widget.user.uid),
      builder: (context, snap) {
        final groups = snap.data ?? [];
        final isLoading = snap.connectionState == ConnectionState.waiting;

        return RefreshIndicator(
          onRefresh: () async => setState(() {}),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              _RoleHeaderCard(
                gradient: AppColors.accentGradient,
                title: 'Admin Workspace',
                subtitle: 'Create groups, review members, and manage escrow.',
                stats: [
                  _HeaderStat(label: 'Groups', value: '${groups.length}'),
                  _HeaderStat(
                    label: 'Members',
                    value:
                        '${groups.fold<int>(0, (sum, g) => sum + g.memberCount)}',
                  ),
                  _HeaderStat(
                    label: 'Escrow',
                    value:
                        'Rs. ${groups.fold<double>(0, (sum, g) => sum + g.entryAmount * g.memberCount).toStringAsFixed(0)}',
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.dashboard_customize_outlined,
                      label: 'Dashboard',
                      onTap: () => _push(context, const AdminDashboardScreen()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.add_circle_outline,
                      label: 'Create Group',
                      highlighted: true,
                      onTap: () => _push(context, const CreateGroupScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _ListHeader(title: 'Groups You Admin', count: groups.length),
              const SizedBox(height: 10),
              if (isLoading)
                ...List.generate(
                  3,
                  (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: ShimmerLoader(height: 132),
                  ),
                )
              else if (groups.isEmpty)
                EmptyStateWidget(
                  icon: Icons.admin_panel_settings_outlined,
                  title: 'No admin groups yet',
                  subtitle:
                      'Create your first group to start onboarding members.',
                  actionLabel: 'Create Group',
                  onAction: () => _push(context, const CreateGroupScreen()),
                )
              else
                ...groups.map(
                  (group) => _GroupCard(
                    group: group,
                    currentUid: widget.user.uid,
                    role: _GroupListRole.admin,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _MemberGroupsView extends StatefulWidget {
  final UserModel user;

  const _MemberGroupsView({required this.user});

  @override
  State<_MemberGroupsView> createState() => _MemberGroupsViewState();
}

class _MemberGroupsViewState extends State<_MemberGroupsView> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<GroupModel>>(
      stream: context.read<GroupProvider>().myGroupsStream(widget.user.uid),
      builder: (context, snap) {
        final groups = snap.data ?? [];
        final isLoading = snap.connectionState == ConnectionState.waiting;

        return RefreshIndicator(
          onRefresh: () async => setState(() {}),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              _RoleHeaderCard(
                gradient: AppColors.tealGradient,
                title: 'Member Workspace',
                subtitle: 'Join groups and track your chit participation.',
                stats: [
                  _HeaderStat(label: 'Groups', value: '${groups.length}'),
                  _HeaderStat(
                      label: 'Credit', value: '${widget.user.creditScore}'),
                  _HeaderStat(
                    label: 'Due',
                    value:
                        'Rs. ${groups.fold<double>(0, (sum, g) => sum + g.entryAmount).toStringAsFixed(0)}',
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.vpn_key_outlined,
                      label: 'Join Group',
                      highlighted: true,
                      onTap: () => _push(context, const JoinGroupScreen()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.person_outline,
                      label: 'My Dashboard',
                      onTap: () =>
                          _push(context, const MemberDashboardScreen()),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _ListHeader(title: 'Groups You Joined', count: groups.length),
              const SizedBox(height: 10),
              if (isLoading)
                ...List.generate(
                  3,
                  (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: ShimmerLoader(height: 132),
                  ),
                )
              else if (groups.isEmpty)
                EmptyStateWidget(
                  icon: Icons.group_outlined,
                  title: AppStrings.noGroupsYet,
                  subtitle: AppStrings.joinExisting,
                  actionLabel: 'Join a Group',
                  onAction: () => _push(context, const JoinGroupScreen()),
                )
              else
                ...groups.map(
                  (group) => _GroupCard(
                    group: group,
                    currentUid: widget.user.uid,
                    role: _GroupListRole.member,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

enum _GroupListRole { admin, member }

class _GroupCard extends StatelessWidget {
  final GroupModel group;
  final String currentUid;
  final _GroupListRole role;

  const _GroupCard({
    required this.group,
    required this.currentUid,
    required this.role,
  });

  static const List<LinearGradient> _gradients = [
    AppColors.cardGradient1,
    AppColors.cardGradient2,
    AppColors.cardGradient3,
    AppColors.primaryGradient,
    AppColors.successGradient,
  ];

  @override
  Widget build(BuildContext context) {
    final gradient = _gradients[group.coverGradientIndex % _gradients.length];
    final progress =
        group.maxMembers > 0 ? group.memberCount / group.maxMembers : 0.0;
    final isAdmin = role == _GroupListRole.admin;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _push(context, GroupDashboardScreen(group: group)),
        onLongPress: () => _showContextMenu(context, isAdmin),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: gradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        group.groupName.isNotEmpty
                            ? group.groupName[0].toUpperCase()
                            : 'G',
                        style: GoogleFonts.poppins(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                group.groupName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(
                              status: group.isActive ? 'active' : 'paused',
                              small: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isAdmin
                              ? 'Code ${group.groupCode}'
                              : 'Admin: ${group.adminName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) => _handleMenu(context, value, isAdmin),
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                          value: 'share', child: Text('Share Code')),
                      if (isAdmin) ...[
                        const PopupMenuItem(
                            value: 'edit', child: Text('Edit Group')),
                        const PopupMenuItem(
                            value: 'delete', child: Text('Delete Group')),
                      ] else
                        const PopupMenuItem(
                            value: 'leave', child: Text('Leave Group')),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _InfoPill(
                    icon: Icons.payments_outlined,
                    label: 'Rs. ${group.entryAmount.toStringAsFixed(0)}',
                  ),
                  _InfoPill(
                    icon: Icons.people_outline,
                    label: '${group.memberCount}/${group.maxMembers} members',
                  ),
                  _InfoPill(
                    icon: Icons.folder_outlined,
                    label: '${group.subGroupCount} sub-groups',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  backgroundColor: AppColors.surface,
                  color: group.isFull ? AppColors.warning : AppColors.secondary,
                  minHeight: 7,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showContextMenu(BuildContext context, bool isAdmin) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Share Group Code'),
              onTap: () {
                Navigator.pop(context);
                _shareGroup();
              },
            ),
            if (isAdmin) ...[
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit Group'),
                onTap: () {
                  Navigator.pop(context);
                  _push(context, EditGroupScreen(group: group));
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.delete_outline, color: AppColors.error),
                title: const Text('Delete Group',
                    style: TextStyle(color: AppColors.error)),
                onTap: () {
                  Navigator.pop(context);
                  _deleteGroup(context);
                },
              ),
            ] else
              ListTile(
                leading: const Icon(Icons.exit_to_app, color: AppColors.error),
                title: const Text('Leave Group',
                    style: TextStyle(color: AppColors.error)),
                onTap: () {
                  Navigator.pop(context);
                  _leaveGroup(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _handleMenu(BuildContext context, String value, bool isAdmin) {
    switch (value) {
      case 'share':
        _shareGroup();
        break;
      case 'edit':
        _push(context, EditGroupScreen(group: group));
        break;
      case 'delete':
        _deleteGroup(context);
        break;
      case 'leave':
        _leaveGroup(context);
        break;
    }
  }

  void _shareGroup() {
    Share.share(
        'Join "${group.groupName}" on ChitPrime using code: ${group.groupCode}');
  }

  Future<void> _deleteGroup(BuildContext context) async {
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

  Future<void> _leaveGroup(BuildContext context) async {
    final confirm = await showConfirmationDialog(
      context,
      title: 'Leave Group',
      message: 'Are you sure you want to leave "${group.groupName}"?',
      confirmLabel: 'Leave',
      isDestructive: true,
    );
    if (!confirm || !context.mounted) return;
    await context.read<GroupProvider>().leaveGroup(group.groupId, currentUid);
  }
}

class _RoleHeaderCard extends StatelessWidget {
  final LinearGradient gradient;
  final String title;
  final String subtitle;
  final List<_HeaderStat> stats;

  const _RoleHeaderCard({
    required this.gradient,
    required this.title,
    required this.subtitle,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: GoogleFonts.poppins(fontSize: 13, color: Colors.white70),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (var i = 0; i < stats.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: stats[i]),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  final String label;
  final String value;

  const _HeaderStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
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
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(fontSize: 10, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _ListHeader extends StatelessWidget {
  final String title;
  final int count;

  const _ListHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 16,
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

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        height: 88,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: highlighted ? AppColors.accent : Colors.white,
          border: Border.all(
            color: highlighted ? AppColors.accent : AppColors.divider,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: highlighted
              ? null
              : const [BoxShadow(color: AppColors.shadow, blurRadius: 8)],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: highlighted ? Colors.white : AppColors.primary,
                size: 24),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: highlighted ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _push(BuildContext context, Widget screen) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
}
