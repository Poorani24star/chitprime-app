import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../config/app_colors.dart';
import '../../models/auction_lottery_models.dart';
import '../../models/group_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common_widgets.dart';

class EscrowScreen extends StatefulWidget {
  final GroupModel? group;
  final bool showAppBar;

  const EscrowScreen({
    super.key,
    this.group,
    this.showAppBar = true,
  });

  @override
  State<EscrowScreen> createState() => _EscrowScreenState();
}

class _EscrowScreenState extends State<EscrowScreen> {
  final _firestore = FirestoreService();
  String? _selectedGroupId;

  @override
  Widget build(BuildContext context) {
    final body = widget.group != null ? _groupBody(widget.group!) : _roleBody();

    if (!widget.showAppBar) return body;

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
          'Escrow',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
      body: body,
    );
  }

  Widget _roleBody() {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (user.role != 'admin') {
      return _EscrowListBody(
        title: 'My Escrow',
        subtitle: 'Funds held or released for your groups.',
        stream: _firestore.escrowStreamForMember(user.uid),
        firestore: _firestore,
        canManage: false,
      );
    }

    return StreamBuilder<List<GroupModel>>(
      stream: context.read<GroupProvider>().adminGroupsStream(user.uid),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const _EscrowLoading();
        }

        final groups = snap.data ?? [];
        if (groups.isEmpty) {
          return const EmptyStateWidget(
            icon: Icons.account_balance_wallet_outlined,
            title: 'No groups yet',
            subtitle: 'Create a group before reviewing escrow.',
          );
        }

        final selected = _selectedGroup(groups);
        return Column(
          children: [
            _EscrowGroupSelector(
              groups: groups,
              selectedGroupId: selected.groupId,
              onSelectGroup: (id) => setState(() => _selectedGroupId = id),
            ),
            Expanded(child: _groupBody(selected)),
          ],
        );
      },
    );
  }

  Widget _groupBody(GroupModel group) {
    return _EscrowListBody(
      title: group.groupName,
      subtitle: 'Entry amount: Rs. ${group.entryAmount.toStringAsFixed(0)}',
      stream: _firestore.escrowStreamForGroup(group.groupId),
      firestore: _firestore,
      canManage: true,
    );
  }

  GroupModel _selectedGroup(List<GroupModel> groups) {
    if (_selectedGroupId == null) return groups.first;
    for (final group in groups) {
      if (group.groupId == _selectedGroupId) return group;
    }
    return groups.first;
  }
}

class _EscrowListBody extends StatelessWidget {
  final String title;
  final String subtitle;
  final Stream<List<EscrowModel>> stream;
  final FirestoreService firestore;
  final bool canManage;

  const _EscrowListBody({
    required this.title,
    required this.subtitle,
    required this.stream,
    required this.firestore,
    required this.canManage,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<EscrowModel>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const _EscrowLoading();
        }

        final escrows = snap.data ?? [];
        final held = escrows.where((e) => e.status == 'held').toList();
        final released = escrows.where((e) => e.status == 'released').toList();
        final refunded = escrows.where((e) => e.status == 'refunded').toList();
        final heldTotal = held.fold<double>(0, (sum, e) => sum + e.amount);
        final releasedTotal =
            released.fold<double>(0, (sum, e) => sum + e.amount);
        final refundedTotal =
            refunded.fold<double>(0, (sum, e) => sum + e.amount);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _EscrowSummaryCard(
              title: title,
              subtitle: subtitle,
              heldTotal: heldTotal,
              releasedTotal: releasedTotal,
              refundedTotal: refundedTotal,
            ),
            const SizedBox(height: 16),
            if (escrows.isEmpty)
              const EmptyStateWidget(
                icon: Icons.account_balance_wallet_outlined,
                title: 'No escrow entries',
                subtitle:
                    'Held funds will appear here once escrow records are created.',
              )
            else ...[
              _EscrowSection(
                  title: 'Held',
                  escrows: held,
                  firestore: firestore,
                  canManage: canManage),
              _EscrowSection(
                  title: 'Released',
                  escrows: released,
                  firestore: firestore,
                  canManage: false),
              _EscrowSection(
                  title: 'Refunded',
                  escrows: refunded,
                  firestore: firestore,
                  canManage: false),
            ],
          ],
        );
      },
    );
  }
}

class _EscrowSummaryCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final double heldTotal;
  final double releasedTotal;
  final double refundedTotal;

  const _EscrowSummaryCard({
    required this.title,
    required this.subtitle,
    required this.heldTotal,
    required this.releasedTotal,
    required this.refundedTotal,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(fontSize: 12, color: Colors.white70),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _EscrowStat(label: 'Held', amount: heldTotal)),
              const SizedBox(width: 8),
              Expanded(
                  child: _EscrowStat(label: 'Released', amount: releasedTotal)),
              const SizedBox(width: 8),
              Expanded(
                  child: _EscrowStat(label: 'Refunded', amount: refundedTotal)),
            ],
          ),
        ],
      ),
    );
  }
}

class _EscrowStat extends StatelessWidget {
  final String label;
  final double amount;

  const _EscrowStat({required this.label, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            'Rs. ${amount.toStringAsFixed(0)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 14,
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

class _EscrowSection extends StatelessWidget {
  final String title;
  final List<EscrowModel> escrows;
  final FirestoreService firestore;
  final bool canManage;

  const _EscrowSection({
    required this.title,
    required this.escrows,
    required this.firestore,
    required this.canManage,
  });

  @override
  Widget build(BuildContext context) {
    if (escrows.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 8),
          child: Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        ...escrows.map(
          (escrow) => _EscrowTile(
            escrow: escrow,
            firestore: firestore,
            canManage: canManage && escrow.status == 'held',
          ),
        ),
      ],
    );
  }
}

class _EscrowTile extends StatelessWidget {
  final EscrowModel escrow;
  final FirestoreService firestore;
  final bool canManage;

  const _EscrowTile({
    required this.escrow,
    required this.firestore,
    required this.canManage,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _statusColor(escrow.status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: _statusColor(escrow.status),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        escrow.memberName.isEmpty
                            ? 'Member'
                            : escrow.memberName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${escrow.groupName} - ${_formatDate(escrow.createdAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                _StatusPill(status: escrow.status),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Rs. ${escrow.amount.toStringAsFixed(0)}',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (canManage) ...[
                  TextButton(
                    onPressed: () => _refund(context),
                    child: const Text('Refund'),
                  ),
                  const SizedBox(width: 4),
                  ElevatedButton(
                    onPressed: () => _release(context),
                    child: const Text('Release'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _release(BuildContext context) async {
    final confirm = await showConfirmationDialog(
      context,
      title: 'Release Escrow',
      message:
          'Release Rs. ${escrow.amount.toStringAsFixed(0)} to ${escrow.memberName}?',
      confirmLabel: 'Release',
    );
    if (!confirm || !context.mounted) return;
    await firestore.releaseEscrow(escrow.escrowId, escrow.memberUid);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Escrow released'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _refund(BuildContext context) async {
    final confirm = await showConfirmationDialog(
      context,
      title: 'Refund Escrow',
      message:
          'Refund Rs. ${escrow.amount.toStringAsFixed(0)} for ${escrow.memberName}?',
      confirmLabel: 'Refund',
      isDestructive: true,
    );
    if (!confirm || !context.mounted) return;
    await firestore.refundEscrow(escrow.escrowId);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Escrow refunded'),
        backgroundColor: AppColors.warning,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'released':
        return AppColors.success;
      case 'refunded':
        return AppColors.warning;
      default:
        return AppColors.primary;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}

class _StatusPill extends StatelessWidget {
  final String status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'released' => AppColors.success,
      'refunded' => AppColors.warning,
      _ => AppColors.primary,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        status[0].toUpperCase() + status.substring(1),
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _EscrowGroupSelector extends StatelessWidget {
  final List<GroupModel> groups;
  final String selectedGroupId;
  final ValueChanged<String> onSelectGroup;

  const _EscrowGroupSelector({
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
            backgroundColor: AppColors.surface,
            side: BorderSide(
                color: selected ? AppColors.primary : AppColors.divider),
            labelStyle: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppColors.textPrimary,
            ),
          );
        },
      ),
    );
  }
}

class _EscrowLoading extends StatelessWidget {
  const _EscrowLoading();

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
