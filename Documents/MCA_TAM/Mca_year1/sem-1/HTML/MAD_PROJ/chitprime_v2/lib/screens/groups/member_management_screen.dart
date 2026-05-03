import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../config/app_colors.dart';
import '../../models/group_model.dart';
import '../../providers/group_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common_widgets.dart';

class MemberManagementScreen extends StatefulWidget {
  final GroupModel group;
  const MemberManagementScreen({super.key, required this.group});

  @override
  State<MemberManagementScreen> createState() => _MemberManagementScreenState();
}

class _MemberManagementScreenState extends State<MemberManagementScreen> {
  final _firestore = FirestoreService();
  String _search = '';
  String _filter = 'all'; // all | active | removed

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Search + filter
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            children: [
              TextField(
                onChanged: (v) => setState(() => _search = v.toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search members...',
                  hintStyle: GoogleFonts.poppins(
                      color: AppColors.textHint, fontSize: 13),
                  prefixIcon:
                      const Icon(Icons.search, color: AppColors.textSecondary),
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['all', 'active', 'removed'].map((f) {
                    final selected = _filter == f;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(() => _filter = f),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            f[0].toUpperCase() + f.substring(1),
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _firestore.allGroupMembersStream(widget.group.groupId),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: List.generate(
                      4,
                      (_) => const Padding(
                            padding: EdgeInsets.only(bottom: 10),
                            child: ShimmerLoader(height: 70),
                          )),
                );
              }

              var members = snap.data ?? [];

              // Filter
              if (_filter != 'all') {
                members = members.where((m) => m['status'] == _filter).toList();
              }

              // Search
              if (_search.isNotEmpty) {
                members = members
                    .where((m) =>
                        (m['name'] ?? '')
                            .toString()
                            .toLowerCase()
                            .contains(_search) ||
                        (m['email'] ?? '')
                            .toString()
                            .toLowerCase()
                            .contains(_search))
                    .toList();
              }

              if (members.isEmpty) {
                return const EmptyStateWidget(
                  icon: Icons.people_outline,
                  title: 'No members found',
                  subtitle: 'Try adjusting your search or filter',
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: members.length,
                itemBuilder: (context, i) {
                  final m = members[i];
                  return _MemberTile(
                    member: m,
                    groupId: widget.group.groupId,
                    isGroupAdmin: widget.group.adminUid == m['uid'],
                    onRemove: () async {
                      final confirm = await showConfirmationDialog(
                        context,
                        title: 'Remove Member',
                        message: 'Remove ${m['name']} from this group?',
                        confirmLabel: 'Remove',
                        isDestructive: true,
                      );
                      if (confirm && context.mounted) {
                        await context.read<GroupProvider>().removeMember(
                              widget.group.groupId,
                              m['uid'] ?? '',
                            );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${m['name']} removed'),
                            backgroundColor: AppColors.error,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                    onApprove: m['status'] == 'removed'
                        ? () async {
                            await _firestore.approveMember(
                                widget.group.groupId, m['uid'] ?? '');
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('${m['name']} approved'),
                                  backgroundColor: AppColors.success,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          }
                        : null,
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MemberTile extends StatelessWidget {
  final Map<String, dynamic> member;
  final String groupId;
  final bool isGroupAdmin;
  final VoidCallback onRemove;
  final VoidCallback? onApprove;

  const _MemberTile({
    required this.member,
    required this.groupId,
    required this.isGroupAdmin,
    required this.onRemove,
    this.onApprove,
  });

  @override
  Widget build(BuildContext context) {
    final name = member['name'] ?? 'Member';
    final email = member['email'] ?? '';
    final role = member['role'] ?? 'member';
    final status = member['status'] ?? 'active';
    final color = member['avatarColor'] ?? '#3B82F6';
    final score = member['creditScore'] ?? 650;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showMemberDetail(context),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              AvatarWidget(name: name, color: color, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(name,
                            style: GoogleFonts.poppins(
                                fontSize: 14, fontWeight: FontWeight.w600)),
                        const SizedBox(width: 6),
                        if (role == 'admin')
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.adminGold.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text('Admin',
                                style: GoogleFonts.poppins(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.adminGold)),
                          ),
                      ],
                    ),
                    if (email.isNotEmpty)
                      Text(email,
                          style: GoogleFonts.poppins(
                              fontSize: 11, color: AppColors.textSecondary)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        StatusBadge(status: status, small: true),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _scoreColor(score).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text('Score: $score',
                              style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: _scoreColor(score))),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!isGroupAdmin)
                PopupMenuButton<String>(
                  onSelected: (val) {
                    if (val == 'remove') onRemove();
                    if (val == 'approve' && onApprove != null) onApprove!();
                  },
                  itemBuilder: (_) => [
                    if (status == 'active')
                      const PopupMenuItem(
                          value: 'remove', child: Text('🚫 Remove')),
                    if (status == 'removed')
                      const PopupMenuItem(
                          value: 'approve', child: Text('✅ Re-approve')),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Color _scoreColor(int score) {
    if (score >= 750) return AppColors.success;
    if (score >= 400) return AppColors.warning;
    return AppColors.error;
  }

  void _showMemberDetail(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AvatarWidget(
                name: member['name'] ?? 'M',
                color: member['avatarColor'] ?? '#3B82F6',
                size: 64),
            const SizedBox(height: 12),
            Text(member['name'] ?? '',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            Text(member['email'] ?? '',
                style: GoogleFonts.poppins(
                    fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _DetailChip(label: 'Role', value: member['role'] ?? 'member'),
                _DetailChip(
                    label: 'Status', value: member['status'] ?? 'active'),
                _DetailChip(
                    label: 'Score', value: '${member['creditScore'] ?? 650}'),
              ],
            ),
            const SizedBox(height: 20),
            if (!isGroupAdmin) ...[
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  onRemove();
                },
                icon: const Icon(Icons.person_remove, color: AppColors.error),
                label: const Text('Remove Member'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  minimumSize: const Size(double.infinity, 44),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  final String label;
  final String value;
  const _DetailChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
        Text(label,
            style: GoogleFonts.poppins(
                fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }
}
