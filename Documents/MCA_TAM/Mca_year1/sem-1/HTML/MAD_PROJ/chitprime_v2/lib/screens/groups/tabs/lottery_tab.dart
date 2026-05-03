import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../config/app_colors.dart';
import '../../../data/models/sub_group_data_models.dart';
import '../../../data/services/sub_group_service.dart';
import '../../../models/sub_group_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common_widgets.dart';

class LotteryTab extends StatefulWidget {
  final SubGroupModel subGroup;
  final bool isAdmin;
  const LotteryTab({super.key, required this.subGroup, required this.isAdmin});

  @override
  State<LotteryTab> createState() => _LotteryTabState();
}

class _LotteryTabState extends State<LotteryTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  late ConfettiController _confetti;

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(duration: const Duration(seconds: 5));
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Stack(
      children: [
        StreamBuilder<List<LotteryModel>>(
          stream: SubGroupService.lotteriesStream(widget.subGroup.subGroupId),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: ShimmerLoader(height: 300),
              );
            }

            final lotteries = snap.data ?? [];
            final open = lotteries.where((l) => l.status == 'open').toList();
            final past = lotteries.where((l) => l.status != 'open').toList();

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.isAdmin)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: ElevatedButton.icon(
                      onPressed: () => _showCreateSheet(context),
                      icon: const Icon(Icons.casino, size: 18),
                      label: const Text('Create Lottery'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.info,
                        minimumSize: const Size(double.infinity, 48),
                      ),
                    ),
                  ),
                if (open.isEmpty && past.isEmpty)
                  EmptyStateWidget(
                    icon: Icons.casino_outlined,
                    title: 'No lotteries yet',
                    subtitle: widget.isAdmin
                        ? 'Create a lottery for this group'
                        : 'Admin will create lotteries for this group',
                    actionLabel: widget.isAdmin ? 'Create Lottery' : null,
                    onAction:
                        widget.isAdmin ? () => _showCreateSheet(context) : null,
                  ),
                ...open.map((l) => _LotteryCard(
                      lottery: l,
                      subGroup: widget.subGroup,
                      isAdmin: widget.isAdmin,
                      onWinner: () => _confetti.play(),
                    )),
                if (past.isNotEmpty) ...[
                  if (open.isNotEmpty) const SizedBox(height: 16),
                  Text(
                    'Past Lotteries',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...past.map((l) => _PastLotteryCard(lottery: l)),
                ],
              ],
            );
          },
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confetti,
            blastDirectionality: BlastDirectionality.explosive,
            numberOfParticles: 30,
            colors: const [
              AppColors.accent,
              AppColors.primary,
              AppColors.secondary,
              AppColors.success,
            ],
          ),
        ),
      ],
    );
  }

  void _showCreateSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) =>
          _CreateLotterySheet(subGroupId: widget.subGroup.subGroupId),
    );
  }
}

class _LotteryCard extends StatefulWidget {
  final LotteryModel lottery;
  final SubGroupModel subGroup;
  final bool isAdmin;
  final VoidCallback onWinner;
  const _LotteryCard({
    required this.lottery,
    required this.subGroup,
    required this.isAdmin,
    required this.onWinner,
  });

  @override
  State<_LotteryCard> createState() => _LotteryCardState();
}

class _LotteryCardState extends State<_LotteryCard> {
  bool _joining = false;
  bool _drawing = false;

  Future<void> _join() async {
    setState(() => _joining = true);
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;
    await SubGroupService.joinLottery(
      subGroupId: widget.subGroup.subGroupId,
      lotteryId: widget.lottery.lotteryId,
      name: user.name,
      avatarColor: user.avatarColor,
    );
    setState(() => _joining = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You\'re in the lottery! Good luck 🤞'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _draw() async {
    final confirm = await showConfirmationDialog(
      context,
      title: 'Draw Winner',
      message: 'This will randomly select a winner. This cannot be undone.',
      confirmLabel: 'Draw Now',
    );
    if (!confirm) return;
    setState(() => _drawing = true);
    await SubGroupService.drawLotteryWinner(
      widget.subGroup.subGroupId,
      widget.lottery.lotteryId,
    );
    setState(() => _drawing = false);
    widget.onWinner();
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().currentUser?.uid ?? '';
    final isParticipating = widget.lottery.isParticipating(uid);
    final timeLeft = widget.lottery.drawTime.difference(DateTime.now());
    final isDrawing = widget.lottery.status == 'drawing';
    final isCompleted = widget.lottery.status == 'completed';

    if (isCompleted) {
      return _WinnerCard(lottery: widget.lottery);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('🎲', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.lottery.title,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Prize: ₹${widget.lottery.prizeAmount.toStringAsFixed(0)}',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
            if (widget.lottery.prizeDescription.isNotEmpty)
              Text(
                widget.lottery.prizeDescription,
                style: GoogleFonts.poppins(
                    fontSize: 13, color: AppColors.textSecondary),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(
                  'Draw: ${_formatDate(widget.lottery.drawTime)}',
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(width: 12),
                if (!timeLeft.isNegative) ...[
                  const Icon(Icons.timer_outlined,
                      size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    _formatDuration(timeLeft),
                    style: GoogleFonts.poppins(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),

            // Participants
            Text(
              'Participants (${widget.lottery.participantUids.length})',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            if (widget.lottery.participantUids.isEmpty)
              Text(
                'No participants yet',
                style: GoogleFonts.poppins(
                    fontSize: 12, color: AppColors.textSecondary),
              )
            else
              SizedBox(
                height: 40,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.lottery.participantUids.length,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: AvatarWidget(
                      name: widget.lottery.participantNames.length > i
                          ? widget.lottery.participantNames[i]
                          : '?',
                      color: widget.lottery.participantAvatarColors.length > i
                          ? widget.lottery.participantAvatarColors[i]
                          : '#3B82F6',
                      size: 36,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 16),

            if (isDrawing)
              const Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 8),
                    Text('Drawing winner...'),
                  ],
                ),
              )
            else if (!isParticipating)
              ElevatedButton.icon(
                onPressed: _joining ? null : _join,
                icon: const Icon(Icons.casino, size: 18),
                label: _joining
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text('🎲 Join Lottery'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.secondary,
                  minimumSize: const Size(double.infinity, 48),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: AppColors.success),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '✅ You\'re Participating!',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.success,
                            ),
                          ),
                          Text(
                            'Good luck! Results on ${_formatDate(widget.lottery.drawTime)} 🤞',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            if (widget.isAdmin &&
                widget.lottery.participantUids.isNotEmpty) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _drawing ? null : _draw,
                icon: const Icon(Icons.casino, size: 16),
                label: const Text('Draw Winner 🎲'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 44),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) =>
      '${dt.day}/${dt.month}/${dt.year} at ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  String _formatDuration(Duration d) {
    if (d.inDays > 0) return '${d.inDays}d ${d.inHours.remainder(24)}h';
    if (d.inHours > 0) return '${d.inHours}h ${d.inMinutes.remainder(60)}m';
    return '${d.inMinutes}m';
  }
}

class _WinnerCard extends StatelessWidget {
  final LotteryModel lottery;
  const _WinnerCard({required this.lottery});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 3,
      child: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.accentGradient,
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text('🏆 Lottery Winner!',
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                )),
            const SizedBox(height: 16),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.accent, width: 3),
                color: Colors.white.withValues(alpha: 0.2),
              ),
              child: Center(
                child: Text(
                  lottery.winnerName.isNotEmpty
                      ? lottery.winnerName.substring(0, 2).toUpperCase()
                      : '??',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              lottery.winnerName,
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              'Prize: ₹${lottery.prizeAmount.toStringAsFixed(0)}',
              style: GoogleFonts.poppins(fontSize: 18, color: AppColors.accent),
            ),
          ],
        ),
      ),
    );
  }
}

class _PastLotteryCard extends StatelessWidget {
  final LotteryModel lottery;
  const _PastLotteryCard({required this.lottery});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0,
      child: ListTile(
        leading: const Text('🎲', style: TextStyle(fontSize: 24)),
        title: Text(lottery.title,
            style:
                GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600)),
        subtitle: Text(
          lottery.winnerName.isNotEmpty
              ? 'Winner: ${lottery.winnerName} · ₹${lottery.prizeAmount.toStringAsFixed(0)}'
              : 'No winner selected',
          style:
              GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing: StatusBadge(status: lottery.status),
      ),
    );
  }
}

class _CreateLotterySheet extends StatefulWidget {
  final String subGroupId;
  const _CreateLotterySheet({required this.subGroupId});

  @override
  State<_CreateLotterySheet> createState() => _CreateLotterySheetState();
}

class _CreateLotterySheetState extends State<_CreateLotterySheet> {
  final _titleCtrl = TextEditingController();
  final _prizeDescCtrl = TextEditingController();
  final _prizeAmountCtrl = TextEditingController();
  DateTime _drawTime = DateTime.now().add(const Duration(days: 7));
  bool _loading = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _prizeDescCtrl.dispose();
    _prizeAmountCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_titleCtrl.text.trim().isEmpty) return;
    final amount = double.tryParse(_prizeAmountCtrl.text) ?? 0;
    setState(() => _loading = true);
    final user = context.read<AuthProvider>().currentUser;
    await SubGroupService.createLottery(
      subGroupId: widget.subGroupId,
      title: _titleCtrl.text.trim(),
      prizeDescription: _prizeDescCtrl.text.trim(),
      prizeAmount: amount,
      drawTime: _drawTime,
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
            Text('Create Lottery',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            TextField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                    labelText: 'Lottery Title',
                    hintStyle: GoogleFonts.poppins(color: AppColors.textHint))),
            const SizedBox(height: 12),
            TextField(
                controller: _prizeDescCtrl,
                decoration: InputDecoration(
                    labelText: 'Prize Description',
                    hintStyle: GoogleFonts.poppins(color: AppColors.textHint))),
            const SizedBox(height: 12),
            TextField(
                controller: _prizeAmountCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: 'Prize Amount (₹)',
                    prefixIcon: const Icon(Icons.currency_rupee),
                    hintStyle: GoogleFonts.poppins(color: AppColors.textHint))),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading:
                  const Icon(Icons.calendar_today, color: AppColors.primary),
              title: Text(
                  'Draw Date: ${_drawTime.day}/${_drawTime.month}/${_drawTime.year}',
                  style: GoogleFonts.poppins(fontSize: 13)),
              trailing: TextButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _drawTime,
                    firstDate: DateTime.now().add(const Duration(days: 1)),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) setState(() => _drawTime = picked);
                },
                child: const Text('Change'),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loading ? null : _create,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.info),
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Create Lottery'),
            ),
          ],
        ),
      ),
    );
  }
}
