import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/group_provider.dart';
import '../../../data/models/group_model.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});
  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        context.read<GroupProvider>().loadMyGroups(user.userId);
        context.read<GroupProvider>().loadDiscoverGroups();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Chit Groups'),
        actions: [
          IconButton(icon: const Icon(Icons.search_rounded), onPressed: () {}),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [Tab(text: 'My Groups'), Tab(text: 'Discover')],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [_MyGroupsTab(), _DiscoverTab()],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            heroTag: 'join_code',
            onPressed: () => context.push(AppRoutes.joinByCode),
            backgroundColor: AppColors.secondary,
            child: const Icon(Icons.vpn_key_rounded, color: Colors.white),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'create_group',
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const _CreateGroupSheet(),
            ),
            backgroundColor: AppColors.primary,
            icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: const Text('Create Group',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class _MyGroupsTab extends StatelessWidget {
  const _MyGroupsTab();

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().user?.userId ?? '';
    final provider = context.watch<GroupProvider>();

    return StreamBuilder<List<GroupModel>>(
      stream: provider.myGroupsStream(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: 3,
              itemBuilder: (_, __) => const ShimmerCard());
        }
        final groups = snap.data ?? [];
        if (groups.isEmpty) {
          return const AppEmptyState(
              icon: Icons.group_outlined,
              title: 'No groups yet',
              subtitle: 'Join or create a chit group to get started');
        }
        return RefreshIndicator(
          onRefresh: () => provider.loadMyGroups(uid),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: groups.length,
            itemBuilder: (_, i) => _GroupCard(group: groups[i]),
          ),
        );
      },
    );
  }
}

class _DiscoverTab extends StatelessWidget {
  const _DiscoverTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GroupProvider>();

    return StreamBuilder<List<GroupModel>>(
      stream: provider.allGroupsStream(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: 3,
              itemBuilder: (_, __) => const ShimmerCard());
        }
        final all = snap.data ?? [];
        final myIds = provider.myGroups.map((g) => g.groupId).toSet();
        final discover = all.where((g) => !myIds.contains(g.groupId)).toList();
        if (discover.isEmpty) {
          return const AppEmptyState(
              icon: Icons.search_rounded,
              title: 'No groups available',
              subtitle: 'Check back soon for new groups');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: discover.length,
          itemBuilder: (_, i) => _DiscoverGroupCard(group: discover[i]),
        );
      },
    );
  }
}

class _GroupCard extends StatelessWidget {
  final GroupModel group;
  const _GroupCard({required this.group});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push('/groups/${group.groupId}'),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.group_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(group.groupName,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      color: AppColors.textPrimary)),
              Text('${group.currentMembers}/${group.totalMembers} Members',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
            ]),
          ),
          StatusBadge(
              label: group.status.toUpperCase(),
              color: group.isActive ? AppColors.success : AppColors.textSecondary),
        ]),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
              value: group.progressPercent,
              backgroundColor: AppColors.divider,
              color: AppColors.primary,
              minHeight: 6),
        ),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Cycle ${group.currentCycle}/${group.cycleDuration}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          Text('${AppUtils.formatCurrency(group.monthlyContribution)}/mo',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary)),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: _actionChip(
                  context,
                  Icons.chat_rounded,
                  'Chat',
                  AppColors.secondary,
                  () => context.push('/chat/${group.groupId}',
                      extra: group.groupName))),
          const SizedBox(width: 8),
          Expanded(
              child: _actionChip(
                  context,
                  Icons.payment_rounded,
                  'Pay',
                  AppColors.primary,
                  () => context.push('/payment/${group.groupId}'))),
          const SizedBox(width: 8),
          Expanded(
              child: _actionChip(
                  context,
                  Icons.gavel_rounded,
                  'Auction',
                  AppColors.accent,
                  () => context.push('/auction/${group.groupId}'))),
        ]),
      ]),
    );
  }

  Widget _actionChip(BuildContext context, IconData icon, String label,
      Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.3))),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

class _DiscoverGroupCard extends StatefulWidget {
  final GroupModel group;
  const _DiscoverGroupCard({required this.group});
  @override
  State<_DiscoverGroupCard> createState() => _DiscoverGroupCardState();
}

class _DiscoverGroupCardState extends State<_DiscoverGroupCard> {
  bool _joining = false;

  Future<void> _join() async {
    setState(() => _joining = true);
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    final success = await context
        .read<GroupProvider>()
        .joinGroup(widget.group.groupId, user.userId);
    if (mounted) {
      setState(() => _joining = false);
      showSnack(
          context,
          success
              ? 'Successfully joined ${widget.group.groupName}! 🎉'
              : 'Failed to join. Try again.',
          isError: !success);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(widget.group.groupName,
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: AppColors.textPrimary)),
          ),
          if (!widget.group.isPublic)
            const Icon(Icons.lock_rounded,
                size: 16, color: AppColors.textSecondary),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, children: [
          _chip(Icons.group_rounded,
              '${widget.group.currentMembers}/${widget.group.totalMembers}'),
          _chip(Icons.currency_rupee_rounded,
              '${AppUtils.formatCurrency(widget.group.monthlyContribution)}/mo'),
          _chip(Icons.calendar_today_rounded,
              '${widget.group.cycleDuration} months'),
          if (widget.group.minCreditScore > 0)
            _chip(Icons.psychology_rounded,
                'Score: ${widget.group.minCreditScore}+'),
        ]),
        if (widget.group.description.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(widget.group.description,
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary),
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
        ],
        const SizedBox(height: 12),
        AppButton(
          label: widget.group.isFull ? 'Group Full' : 'Join Group',
          onPressed: widget.group.isFull || _joining ? null : _join,
          isLoading: _joining,
          color: widget.group.isFull ? AppColors.textSecondary : AppColors.primary,
        ),
      ]),
    );
  }

  Widget _chip(IconData icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
            color: AppColors.inputFill,
            borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 12, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500)),
        ]),
      );
}

class _CreateGroupSheet extends StatefulWidget {
  const _CreateGroupSheet();
  @override
  State<_CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends State<_CreateGroupSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  double _contribution = 5000;
  int _members = 20;
  int _duration = 12;
  int _minScore = 0;
  bool _isPublic = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [
                  const Text('Create New Group',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary)),
                  const Spacer(),
                  IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context)),
                ]),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                      hintText: 'Group Name',
                      prefixIcon: Icon(Icons.group_rounded)),
                  validator: (v) =>
                      (v?.trim().isEmpty ?? true) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                      hintText: 'Description (optional)',
                      prefixIcon: Icon(Icons.description_rounded)),
                ),
                const SizedBox(height: 12),
                _sliderField('Monthly Contribution',
                    '₹${_contribution.toInt()}', _contribution, 1000, 50000,
                    (v) => setState(() => _contribution = v)),
                _sliderField('Total Members', '$_members',
                    _members.toDouble(), 5, 50,
                    (v) => setState(() => _members = v.toInt())),
                _sliderField('Duration (months)', '$_duration months',
                    _duration.toDouble(), 6, 36,
                    (v) => setState(() => _duration = v.toInt())),
                _sliderField('Min Credit Score', '$_minScore',
                    _minScore.toDouble(), 0, 900,
                    (v) => setState(() => _minScore = v.toInt())),
                Row(children: [
                  const Text('Public Group',
                      style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary)),
                  const Spacer(),
                  Switch(
                      value: _isPublic,
                      onChanged: (v) => setState(() => _isPublic = v),
                      activeThumbColor: AppColors.primary),
                ]),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: AppColors.infoLight,
                      borderRadius: BorderRadius.circular(12)),
                  child: Column(children: [
                    _summaryRow('Total Pool',
                        AppUtils.formatCurrency(_contribution * _members)),
                    _summaryRow('Commission (3%)',
                        AppUtils.formatCurrency(_contribution * _members * 0.03)),
                    _summaryRow(
                        'Net Payout',
                        AppUtils.formatCurrency(
                            _contribution * _members * 0.9682),
                        bold: true),
                  ]),
                ),
                const SizedBox(height: 16),
                Consumer<GroupProvider>(
                  builder: (_, provider, __) => GradientButton(
                    label: 'Create Group',
                    isLoading: provider.isLoading,
                    onPressed: _submit,
                    icon: Icons.add_circle_rounded,
                  ),
                ),
              ]),
        ),
      ),
    );
  }

  Widget _sliderField(String label, String value, double current, double min,
      double max, ValueChanged<double> onChanged) {
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary)),
        Text(value,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.primary)),
      ]),
      Slider(
          value: current.clamp(min, max),
          min: min,
          max: max,
          activeColor: AppColors.primary,
          onChanged: onChanged),
    ]);
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  color: bold ? AppColors.textPrimary : AppColors.textSecondary,
                  fontWeight: bold ? FontWeight.w600 : FontWeight.w400)),
          Text(value,
              style: TextStyle(
                  fontSize: 13,
                  color: bold ? AppColors.primary : AppColors.textPrimary,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
        ]),
      );

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final user = context.read<AuthProvider>().user;
    final id = await context.read<GroupProvider>().createGroup({
      'groupName': _nameCtrl.text.trim(),
      'adminUserId': user?.userId ?? '',
      'totalMembers': _members,
      'monthlyContribution': _contribution,
      'cycleDuration': _duration,
      'startDate': DateTime.now(),
      'minCreditScore': _minScore,
      'description': _descCtrl.text.trim(),
      'isPublic': _isPublic,
    });
    if (id.isNotEmpty && mounted) {
      Navigator.pop(context);
      showSnack(context, 'Group created successfully! 🎉');
    }
  }
}
