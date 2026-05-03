import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../config/app_colors.dart';
import '../../../data/models/sub_group_data_models.dart';
import '../../../data/services/sub_group_service.dart';
import '../../../models/sub_group_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common_widgets.dart';

class PollsTab extends StatefulWidget {
  final SubGroupModel subGroup;
  final bool isAdmin;
  const PollsTab({super.key, required this.subGroup, required this.isAdmin});

  @override
  State<PollsTab> createState() => _PollsTabState();
}

class _PollsTabState extends State<PollsTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _SegmentBtn(
                  label: 'Active Polls',
                  selected: _tabIndex == 0,
                  onTap: () => setState(() => _tabIndex = 0)),
              const SizedBox(width: 8),
              _SegmentBtn(
                  label: 'Past Polls',
                  selected: _tabIndex == 1,
                  onTap: () => setState(() => _tabIndex = 1)),
              const Spacer(),
              if (widget.isAdmin)
                IconButton(
                  icon: const Icon(Icons.add_circle, color: AppColors.accent),
                  onPressed: () => _showCreatePollSheet(context),
                ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<PollModel>>(
            stream: SubGroupService.pollsStream(widget.subGroup.subGroupId),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: 3,
                  itemBuilder: (_, __) => const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: ShimmerLoader(height: 160),
                  ),
                );
              }

              final all = snap.data ?? [];
              final polls = _tabIndex == 0
                  ? all.where((p) => p.isActive).toList()
                  : all.where((p) => !p.isActive).toList();

              if (polls.isEmpty) {
                return EmptyStateWidget(
                  icon: Icons.poll_outlined,
                  title: _tabIndex == 0 ? 'No active polls' : 'No past polls',
                  subtitle: widget.isAdmin
                      ? 'Create a poll to get everyone\'s opinion'
                      : 'Admin can create polls for the group',
                  actionLabel: widget.isAdmin ? 'Create Poll' : null,
                  onAction: widget.isAdmin
                      ? () => _showCreatePollSheet(context)
                      : null,
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: polls.length,
                itemBuilder: (context, i) => _PollCard(
                  poll: polls[i],
                  subGroupId: widget.subGroup.subGroupId,
                  isAdmin: widget.isAdmin,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showCreatePollSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CreatePollSheet(subGroupId: widget.subGroup.subGroupId),
    );
  }
}

class _SegmentBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _SegmentBtn(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _PollCard extends StatefulWidget {
  final PollModel poll;
  final String subGroupId;
  final bool isAdmin;
  const _PollCard(
      {required this.poll, required this.subGroupId, required this.isAdmin});

  @override
  State<_PollCard> createState() => _PollCardState();
}

class _PollCardState extends State<_PollCard> {
  bool _voting = false;

  Future<void> _vote(String optionId) async {
    final uid = context.read<AuthProvider>().currentUser?.uid;
    if (uid == null) return;
    setState(() => _voting = true);
    await SubGroupService.votePoll(
      subGroupId: widget.subGroupId,
      pollId: widget.poll.pollId,
      optionId: optionId,
      uid: uid,
    );
    setState(() => _voting = false);
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().currentUser?.uid ?? '';
    final hasVoted = widget.poll.hasVoted(uid);
    final votedId = widget.poll.votedOptionId(uid);
    final timeLeft = widget.poll.endsAt.difference(DateTime.now());
    final isExpired = timeLeft.isNegative;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.poll_outlined,
                    color: AppColors.primary, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.poll.question,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  'By ${widget.poll.createdByName}',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge(
                    status: widget.poll.isActive && !isExpired
                        ? 'active'
                        : 'completed'),
                if (widget.poll.isActive && !isExpired) ...[
                  const SizedBox(width: 8),
                  Text(
                    'Ends in ${_formatDuration(timeLeft)}',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            ...widget.poll.options.map((opt) {
              final pct = widget.poll.totalVotes > 0
                  ? opt.voteCount / widget.poll.totalVotes
                  : 0.0;
              final isVoted = votedId == opt.optionId;

              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (isVoted)
                          const Icon(Icons.check_circle,
                              color: AppColors.primary, size: 14),
                        if (isVoted) const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            opt.text,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight:
                                  isVoted ? FontWeight.w600 : FontWeight.w400,
                              color: isVoted
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${(pct * 100).toStringAsFixed(0)}% (${opt.voteCount})',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: pct),
                        duration: const Duration(milliseconds: 600),
                        builder: (_, val, __) => LinearProgressIndicator(
                          value: val,
                          backgroundColor: AppColors.surface,
                          color:
                              isVoted ? AppColors.primary : AppColors.secondary,
                          minHeight: 8,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
            Text(
              '${widget.poll.totalVotes} total votes',
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
            if (!hasVoted && widget.poll.isActive && !isExpired) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.poll.options
                    .map((opt) => OutlinedButton(
                          onPressed: _voting ? null : () => _vote(opt.optionId),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          child: Text(
                            'Vote: ${opt.text}',
                            style: GoogleFonts.poppins(fontSize: 12),
                          ),
                        ))
                    .toList(),
              ),
            ],
            if (widget.isAdmin && widget.poll.isActive) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () async {
                  await SubGroupService.closePoll(
                    widget.subGroupId,
                    widget.poll.pollId,
                  );
                },
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
                child: const Text('Close Poll'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    if (d.inDays > 0) return '${d.inDays}d ${d.inHours.remainder(24)}h';
    if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes.remainder(60)}m';
    return '${d.inMinutes}m';
  }
}

class _CreatePollSheet extends StatefulWidget {
  final String subGroupId;
  const _CreatePollSheet({required this.subGroupId});

  @override
  State<_CreatePollSheet> createState() => _CreatePollSheetState();
}

class _CreatePollSheetState extends State<_CreatePollSheet> {
  final _questionCtrl = TextEditingController();
  final List<TextEditingController> _optionCtrls = [
    TextEditingController(),
    TextEditingController(),
  ];
  int _durationDays = 1;
  bool _loading = false;

  @override
  void dispose() {
    _questionCtrl.dispose();
    for (final c in _optionCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _create() async {
    if (_questionCtrl.text.trim().isEmpty) return;
    final options = _optionCtrls
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    if (options.length < 2) return;

    setState(() => _loading = true);
    final user = context.read<AuthProvider>().currentUser;
    await SubGroupService.createPoll(
      subGroupId: widget.subGroupId,
      question: _questionCtrl.text.trim(),
      options: options,
      endsAt: DateTime.now().add(Duration(days: _durationDays)),
      creatorName: user?.name ?? 'Admin',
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
            Text('Create New Poll',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            TextField(
              controller: _questionCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Ask your group something...',
                hintStyle: GoogleFonts.poppins(color: AppColors.textHint),
              ),
            ),
            const SizedBox(height: 16),
            Text('Options',
                style: GoogleFonts.poppins(
                    fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ...List.generate(
                _optionCtrls.length,
                (i) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _optionCtrls[i],
                              decoration: InputDecoration(
                                hintText: 'Option ${i + 1}',
                                hintStyle: GoogleFonts.poppins(
                                    color: AppColors.textHint),
                              ),
                            ),
                          ),
                          if (_optionCtrls.length > 2)
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline,
                                  color: AppColors.error),
                              onPressed: () => setState(() {
                                _optionCtrls[i].dispose();
                                _optionCtrls.removeAt(i);
                              }),
                            ),
                        ],
                      ),
                    )),
            if (_optionCtrls.length < 6)
              TextButton.icon(
                onPressed: () =>
                    setState(() => _optionCtrls.add(TextEditingController())),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Option'),
              ),
            const SizedBox(height: 12),
            Text('Duration',
                style: GoogleFonts.poppins(
                    fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _DurationChip(
                    label: '1 Day',
                    days: 1,
                    selected: _durationDays == 1,
                    onTap: () => setState(() => _durationDays = 1)),
                _DurationChip(
                    label: '3 Days',
                    days: 3,
                    selected: _durationDays == 3,
                    onTap: () => setState(() => _durationDays = 3)),
                _DurationChip(
                    label: '1 Week',
                    days: 7,
                    selected: _durationDays == 7,
                    onTap: () => setState(() => _durationDays = 7)),
              ],
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loading ? null : _create,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Create Poll'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DurationChip extends StatelessWidget {
  final String label;
  final int days;
  final bool selected;
  final VoidCallback onTap;
  const _DurationChip(
      {required this.label,
      required this.days,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary,
      labelStyle: GoogleFonts.poppins(
        color: selected ? Colors.white : AppColors.textPrimary,
        fontSize: 12,
      ),
    );
  }
}
