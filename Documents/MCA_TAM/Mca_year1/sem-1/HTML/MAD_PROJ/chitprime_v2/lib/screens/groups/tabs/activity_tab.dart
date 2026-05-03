import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../config/app_colors.dart';
import '../../../data/models/sub_group_data_models.dart';
import '../../../data/services/sub_group_service.dart';
import '../../../models/sub_group_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common_widgets.dart';

class ActivityTab extends StatefulWidget {
  final SubGroupModel subGroup;
  final bool isAdmin;
  const ActivityTab({super.key, required this.subGroup, required this.isAdmin});

  @override
  State<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends State<ActivityTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return StreamBuilder<List<AnnouncementModel>>(
      stream: SubGroupService.announcementsStream(widget.subGroup.subGroupId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: 5,
            itemBuilder: (_, __) => const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: ShimmerLoader(height: 80),
            ),
          );
        }

        final events = snap.data ?? [];
        final pinned = events.where((e) => e.isPinned).toList();
        final rest = events.where((e) => !e.isPinned).toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.isAdmin)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: ElevatedButton.icon(
                  onPressed: () => _showPostSheet(context),
                  icon: const Icon(Icons.campaign, size: 18),
                  label: const Text('Post Announcement'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),
              ),
            if (pinned.isNotEmpty) ...[
              Text(
                '📌 Pinned',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 8),
              ...pinned.map((e) => _ActivityTile(
                    event: e,
                    isAdmin: widget.isAdmin,
                    subGroupId: widget.subGroup.subGroupId,
                  )),
              const SizedBox(height: 16),
            ],
            if (rest.isEmpty && pinned.isEmpty)
              EmptyStateWidget(
                icon: Icons.campaign_outlined,
                title: 'No activity yet',
                subtitle: widget.isAdmin
                    ? 'Post an announcement to keep members informed'
                    : 'Activity will appear here as events happen',
                actionLabel: widget.isAdmin ? 'Post Announcement' : null,
                onAction: widget.isAdmin ? () => _showPostSheet(context) : null,
              )
            else ...[
              if (rest.isNotEmpty)
                Text(
                  'Timeline',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              const SizedBox(height: 8),
              ...rest.asMap().entries.map((entry) {
                final i = entry.key;
                final e = entry.value;
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 32,
                        child: Column(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: _eventColor(e.type),
                                shape: BoxShape.circle,
                              ),
                            ),
                            if (i < rest.length - 1)
                              Expanded(
                                child: Container(
                                  width: 2,
                                  color: AppColors.divider,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _ActivityTile(
                            event: e,
                            isAdmin: widget.isAdmin,
                            subGroupId: widget.subGroup.subGroupId,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        );
      },
    );
  }

  Color _eventColor(String type) {
    switch (type) {
      case 'fund_complete':
        return AppColors.secondary;
      case 'auction_winner':
        return AppColors.accent;
      case 'lottery_winner':
        return AppColors.info;
      case 'announcement':
        return AppColors.primary;
      case 'poll':
        return AppColors.warning;
      default:
        return AppColors.textSecondary;
    }
  }

  void _showPostSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) =>
          _PostAnnouncementSheet(subGroupId: widget.subGroup.subGroupId),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final AnnouncementModel event;
  final bool isAdmin;
  final String subGroupId;
  const _ActivityTile({
    required this.event,
    required this.isAdmin,
    required this.subGroupId,
  });

  @override
  Widget build(BuildContext context) {
    final isAnnouncement = event.type == 'announcement';

    return GestureDetector(
      onLongPress: isAdmin ? () => _showContextMenu(context) : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: isAnnouncement
              ? const Border(
                  left: BorderSide(color: AppColors.accent, width: 4))
              : null,
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _typeColor(event.type).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_typeIcon(event.type),
                          size: 12, color: _typeColor(event.type)),
                      const SizedBox(width: 4),
                      Text(
                        _typeLabel(event.type),
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: _typeColor(event.type),
                        ),
                      ),
                    ],
                  ),
                ),
                if (event.isPinned) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.push_pin, size: 12, color: AppColors.accent),
                ],
                const Spacer(),
                Text(
                  _timeAgo(event.createdAt),
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              event.title,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            if (event.body.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                event.body,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 4),
            Text(
              'By ${event.createdByName}',
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: AppColors.textHint,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showContextMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: Icon(
              event.isPinned ? Icons.push_pin_outlined : Icons.push_pin,
              color: AppColors.accent,
            ),
            title: Text(event.isPinned ? 'Unpin' : 'Pin to top'),
            onTap: () async {
              Navigator.pop(context);
              await SubGroupService.togglePin(
                subGroupId,
                event.announcementId,
                !event.isPinned,
              );
            },
          ),
        ],
      ),
    );
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'fund_complete':
        return AppColors.secondary;
      case 'auction_winner':
        return AppColors.accent;
      case 'lottery_winner':
        return AppColors.info;
      case 'announcement':
        return AppColors.primary;
      case 'poll':
        return AppColors.warning;
      default:
        return AppColors.textSecondary;
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'fund_complete':
        return Icons.account_balance_wallet;
      case 'auction_winner':
        return Icons.gavel;
      case 'lottery_winner':
        return Icons.casino;
      case 'announcement':
        return Icons.campaign;
      case 'poll':
        return Icons.poll;
      default:
        return Icons.info_outline;
    }
  }

  String _typeLabel(String type) {
    switch (type) {
      case 'fund_complete':
        return 'Fund';
      case 'auction_winner':
        return 'Auction';
      case 'lottery_winner':
        return 'Lottery';
      case 'announcement':
        return 'Announcement';
      case 'poll':
        return 'Poll';
      default:
        return 'System';
    }
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}

class _PostAnnouncementSheet extends StatefulWidget {
  final String subGroupId;
  const _PostAnnouncementSheet({required this.subGroupId});

  @override
  State<_PostAnnouncementSheet> createState() => _PostAnnouncementSheetState();
}

class _PostAnnouncementSheetState extends State<_PostAnnouncementSheet> {
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  bool _pinned = false;
  bool _loading = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    if (_titleCtrl.text.trim().isEmpty) return;
    setState(() => _loading = true);
    final user = context.read<AuthProvider>().currentUser;
    await SubGroupService.postAnnouncement(
      subGroupId: widget.subGroupId,
      title: _titleCtrl.text.trim(),
      body: _bodyCtrl.text.trim(),
      creatorName: user?.name ?? 'Admin',
      isPinned: _pinned,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Post Announcement',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            TextField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                    labelText: 'Title',
                    hintStyle: GoogleFonts.poppins(color: AppColors.textHint))),
            const SizedBox(height: 12),
            TextField(
                controller: _bodyCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                    labelText: 'Message',
                    hintStyle: GoogleFonts.poppins(color: AppColors.textHint))),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('📌 Pin to top',
                  style: GoogleFonts.poppins(
                      fontSize: 14, fontWeight: FontWeight.w500)),
              value: _pinned,
              onChanged: (v) => setState(() => _pinned = v),
              activeThumbColor: AppColors.accent,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loading ? null : _post,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Post Announcement'),
            ),
          ],
        ),
      ),
    );
  }
}
