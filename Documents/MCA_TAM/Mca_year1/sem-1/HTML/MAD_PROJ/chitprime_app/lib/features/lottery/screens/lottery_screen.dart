import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/lottery_provider.dart';
import '../../../core/widgets/app_button.dart';

class LotteryScreen extends StatelessWidget {
  final String groupId;
  const LotteryScreen({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.pop()),
        title: const Text('Lottery'),
      ),
      body: StreamBuilder<List<LotteryModel>>(
        stream: context.read<LotteryProvider>().lotteriesStream(groupId),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return ListView.builder(padding: const EdgeInsets.all(16), itemCount: 3, itemBuilder: (_, __) => const ShimmerCard());
          final lotteries = snap.data ?? [];
          if (lotteries.isEmpty) return const AppEmptyState(icon: Icons.casino_outlined, title: 'No lotteries yet', subtitle: 'Admin will create a lottery for this group');
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: lotteries.length,
            itemBuilder: (_, i) => _LotteryCard(lottery: lotteries[i], groupId: groupId),
          );
        },
      ),
    );
  }
}

class _LotteryCard extends StatelessWidget {
  final LotteryModel lottery;
  final String groupId;
  const _LotteryCard({required this.lottery, required this.groupId});

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<AuthProvider>().user?.userId ?? '';
    final userName = context.watch<AuthProvider>().user?.fullName ?? '';
    final provider = context.watch<LotteryProvider>();
    final isParticipating = lottery.isParticipating(uid);
    final isCompleted = lottery.status == 'completed';
    final isDrawing = lottery.status == 'drawing' || provider.isDrawing;

    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Row(children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.casino_rounded, color: Colors.white, size: 24)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(lottery.groupName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary)),
            Text('${lottery.participants.length} participants', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ])),
          StatusBadge(label: lottery.status.toUpperCase(), color: isCompleted ? AppColors.success : isDrawing ? AppColors.warning : AppColors.primary),
        ]),
        const SizedBox(height: 16),

        // Prize
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            const Icon(Icons.emoji_events_rounded, color: AppColors.accent, size: 32),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Prize Amount', style: TextStyle(color: Colors.white70, fontSize: 12)),
              Text(AppUtils.formatCurrency(lottery.prizeAmount), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700)),
            ]),
          ]),
        ),
        const SizedBox(height: 16),

        // Winner display
        if (isCompleted && lottery.winnerName != null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.success.withValues(alpha: 0.3))),
            child: Row(children: [
              const Icon(Icons.emoji_events_rounded, color: AppColors.success, size: 28),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('🎉 Winner!', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.success)),
                Text(lottery.winnerName!, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18, color: AppColors.textPrimary)),
                if (lottery.drawTime != null) Text('Drawn on ${AppUtils.formatDate(lottery.drawTime!)}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ])),
              if (lottery.winnerUid == uid) Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: AppColors.success, borderRadius: BorderRadius.circular(8)), child: const Text('YOU WON!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12))),
            ]),
          ),
          const SizedBox(height: 12),
        ],

        // Drawing animation
        if (isDrawing) ...[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.warning.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
            child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.warning)),
              SizedBox(width: 12),
              Text('Drawing winner...', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.warning, fontSize: 16)),
            ]),
          ),
          const SizedBox(height: 12),
        ],

        // Participants
        if (lottery.participants.isNotEmpty) ...[
          Text('Participants (${lottery.participants.length})', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: lottery.participants.length,
              itemBuilder: (_, i) {
                final p = lottery.participants[i];
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Tooltip(
                    message: p.userName,
                    child: CircleAvatar(radius: 20, backgroundColor: AppColors.primary.withValues(alpha: 0.15), child: Text(AppUtils.getInitials(p.userName), style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700))),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Action buttons
        if (!isCompleted && !isDrawing) ...[
          if (!isParticipating)
            GradientButton(
              label: '🎲 Join Lottery',
              onPressed: () async {
                await context.read<LotteryProvider>().joinLottery(lotteryId: lottery.id, userName: userName);
                if (context.mounted) showSnack(context, 'You\'re in! Good luck 🍀');
              },
              gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)]),
              icon: Icons.casino_rounded,
            )
          else
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.success.withValues(alpha: 0.3))),
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
                SizedBox(width: 8),
                Text('You\'re participating! Good luck 🤞', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600)),
              ]),
            ),
        ],
      ]),
    );
  }
}
