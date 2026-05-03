import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../config/app_colors.dart';
import '../../../data/models/sub_group_data_models.dart';
import '../../../data/services/sub_group_service.dart';
import '../../../models/sub_group_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common_widgets.dart';

class AuctionTab extends StatefulWidget {
  final SubGroupModel subGroup;
  final bool isAdmin;
  const AuctionTab({super.key, required this.subGroup, required this.isAdmin});

  @override
  State<AuctionTab> createState() => _AuctionTabState();
}

class _AuctionTabState extends State<AuctionTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return StreamBuilder<List<SubGroupAuction>>(
      stream: SubGroupService.auctionsStream(widget.subGroup.subGroupId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: ShimmerLoader(height: 300),
          );
        }

        final auctions = snap.data ?? [];
        final active = auctions.where((a) => a.status == 'active').toList();
        final past = auctions.where((a) => a.status != 'active').toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.isAdmin)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: ElevatedButton.icon(
                  onPressed: () => _showCreateSheet(context),
                  icon: const Icon(Icons.gavel, size: 18),
                  label: const Text('Create Auction'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),
              ),
            if (active.isEmpty && past.isEmpty)
              EmptyStateWidget(
                icon: Icons.gavel_outlined,
                title: 'No auctions yet',
                subtitle: widget.isAdmin
                    ? 'Create an auction for this group'
                    : 'Admin will create auctions for this group',
                actionLabel: widget.isAdmin ? 'Create Auction' : null,
                onAction:
                    widget.isAdmin ? () => _showCreateSheet(context) : null,
              ),
            ...active.map((a) => _ActiveAuctionCard(
                  auction: a,
                  subGroup: widget.subGroup,
                  isAdmin: widget.isAdmin,
                )),
            if (past.isNotEmpty) ...[
              if (active.isNotEmpty) const SizedBox(height: 16),
              Text(
                'Past Auctions',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              ...past.map((a) => _PastAuctionCard(auction: a)),
            ],
          ],
        );
      },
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
          _CreateAuctionSheet(subGroupId: widget.subGroup.subGroupId),
    );
  }
}

class _ActiveAuctionCard extends StatefulWidget {
  final SubGroupAuction auction;
  final SubGroupModel subGroup;
  final bool isAdmin;
  const _ActiveAuctionCard({
    required this.auction,
    required this.subGroup,
    required this.isAdmin,
  });

  @override
  State<_ActiveAuctionCard> createState() => _ActiveAuctionCardState();
}

class _ActiveAuctionCardState extends State<_ActiveAuctionCard> {
  final _bidCtrl = TextEditingController();
  Timer? _timer;
  Duration _remaining = Duration.zero;
  bool _placing = false;

  @override
  void initState() {
    super.initState();
    _remaining = widget.auction.timeRemaining;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _remaining = widget.auction.timeRemaining);
      if (_remaining == Duration.zero) {
        _timer?.cancel();
        _closeAuction();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _bidCtrl.dispose();
    super.dispose();
  }

  Future<void> _closeAuction() async {
    await SubGroupService.closeAuction(
      widget.subGroup.subGroupId,
      widget.auction.auctionId,
      widget.subGroup.commissionRate,
      widget.subGroup.gstRate,
    );
  }

  Future<void> _placeBid() async {
    final amount = double.tryParse(_bidCtrl.text);
    if (amount == null) return;
    final minBid = widget.auction.effectiveHighest + 1;
    if (amount < minBid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Minimum bid is ₹${minBid.toStringAsFixed(0)}'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final confirm = await showConfirmationDialog(
      context,
      title: 'Confirm Bid',
      message: 'Place a bid of ₹${amount.toStringAsFixed(0)}?',
      confirmLabel: 'Confirm Bid',
    );
    if (!mounted) return;
    if (!confirm) return;

    setState(() => _placing = true);
    final user = context.read<AuthProvider>().currentUser;
    final success = await SubGroupService.placeBid(
      subGroupId: widget.subGroup.subGroupId,
      auctionId: widget.auction.auctionId,
      amount: amount,
      bidderName: user?.name ?? 'Bidder',
      avatarColor: user?.avatarColor ?? '#3B82F6',
    );
    if (!mounted) return;
    setState(() => _placing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? '🔨 Bid of ₹${amount.toStringAsFixed(0)} placed!'
            : 'Failed to place bid. Try a higher amount.'),
        backgroundColor: success ? AppColors.success : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
    if (success) _bidCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().currentUser?.uid ?? '';
    final isWinning = widget.auction.currentHighestBidderUid == uid;
    final isRed = _remaining.inHours < 1;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 3,
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text('LIVE',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              )),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _formatCountdown(_remaining),
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: isRed ? AppColors.error : Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  widget.auction.itemName,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                if (widget.auction.description.isNotEmpty)
                  Text(
                    widget.auction.description,
                    style: GoogleFonts.poppins(
                        fontSize: 13, color: Colors.white70),
                    maxLines: 2,
                  ),
              ],
            ),
          ),

          // Bid info
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Starting Bid',
                              style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: AppColors.textSecondary)),
                          Text(
                              '₹${widget.auction.startingBid.toStringAsFixed(0)}',
                              style: GoogleFonts.poppins(
                                  fontSize: 14, fontWeight: FontWeight.w600)),
                        ]),
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Current Bid',
                              style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: AppColors.textSecondary)),
                          Text(
                            '₹${widget.auction.effectiveHighest.toStringAsFixed(0)}',
                            style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accent,
                            ),
                          ),
                        ]),
                  ],
                ),
                if (widget.auction.currentHighestBidderName.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        isWinning
                            ? '🏆 You are winning!'
                            : 'Highest: ${_anonymise(widget.auction.currentHighestBidderName)}',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: isWinning
                              ? AppColors.success
                              : AppColors.textSecondary,
                          fontWeight:
                              isWinning ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  '${widget.auction.totalBids} bids placed',
                  style: GoogleFonts.poppins(
                      fontSize: 11, color: AppColors.textSecondary),
                ),
                const Divider(height: 20),

                // Bid input
                Text('Place Your Bid',
                    style: GoogleFonts.poppins(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextField(
                  controller: _bidCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: 'Enter bid amount',
                    prefixIcon: const Icon(Icons.currency_rupee,
                        color: AppColors.primary),
                    helperText:
                        'Min bid: ₹${(widget.auction.effectiveHighest + 1).toStringAsFixed(0)}',
                    hintStyle: GoogleFonts.poppins(color: AppColors.textHint),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [1000, 5000, 10000].map((inc) {
                    final val = widget.auction.effectiveHighest + inc;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: OutlinedButton(
                          onPressed: () => setState(
                              () => _bidCtrl.text = val.toStringAsFixed(0)),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            padding: EdgeInsets.zero,
                          ),
                          child: Text('+₹${inc ~/ 1000}K',
                              style: GoogleFonts.poppins(fontSize: 11)),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _placing ? null : _placeBid,
                  icon: const Icon(Icons.gavel, size: 18),
                  label: _placing
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('🔨 Place Bid'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    minimumSize: const Size(double.infinity, 48),
                  ),
                ),

                if (widget.isAdmin) ...[
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () async {
                      final confirm = await showConfirmationDialog(
                        context,
                        title: 'Close Auction',
                        message:
                            'This will select the winner. Cannot be undone.',
                        confirmLabel: 'Close Auction',
                        isDestructive: true,
                      );
                      if (confirm) await _closeAuction();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      minimumSize: const Size(double.infinity, 44),
                    ),
                    child: const Text('Close Auction'),
                  ),
                ],
              ],
            ),
          ),

          // Bid history
          _BidHistory(
            subGroupId: widget.subGroup.subGroupId,
            auctionId: widget.auction.auctionId,
            currentUid: context.read<AuthProvider>().currentUser?.uid ?? '',
          ),
        ],
      ),
    );
  }

  String _formatCountdown(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  String _anonymise(String name) {
    if (name.isEmpty) return '***';
    final parts = name.split(' ');
    final first = parts.first;
    final last = parts.length > 1 ? parts.last : '';
    return '${first.isNotEmpty ? first[0] : ''}***${last.isNotEmpty ? last[last.length - 1] : ''}';
  }
}

class _BidHistory extends StatelessWidget {
  final String subGroupId;
  final String auctionId;
  final String currentUid;
  const _BidHistory({
    required this.subGroupId,
    required this.auctionId,
    required this.currentUid,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<BidModel>>(
      stream: SubGroupService.bidsStream(subGroupId, auctionId),
      builder: (context, snap) {
        final bids = snap.data ?? [];
        if (bids.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                'Live Bids (${bids.length})',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            ...bids.take(5).map((bid) => ListTile(
                  leading: AvatarWidget(
                    name: bid.bidderName,
                    color: bid.bidderAvatarColor,
                    size: 36,
                  ),
                  title: Row(
                    children: [
                      Text(
                        bid.anonymisedName,
                        style: GoogleFonts.poppins(
                            fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      if (bid.bidderId == currentUid) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text('You',
                              style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ],
                  ),
                  subtitle: Text(
                    _timeAgo(bid.bidTime),
                    style: GoogleFonts.poppins(
                        fontSize: 11, color: AppColors.textSecondary),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '₹${bid.bidAmount.toStringAsFixed(0)}',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: bid.isWinning
                              ? AppColors.accent
                              : AppColors.textPrimary,
                        ),
                      ),
                      if (bid.isWinning) ...[
                        const SizedBox(width: 4),
                        const Text('🏆', style: TextStyle(fontSize: 14)),
                      ],
                    ],
                  ),
                )),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _PastAuctionCard extends StatelessWidget {
  final SubGroupAuction auction;
  const _PastAuctionCard({required this.auction});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0,
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
          ),
          child:
              const Icon(Icons.gavel, color: AppColors.textSecondary, size: 20),
        ),
        title: Text(auction.itemName,
            style:
                GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600)),
        subtitle: Text(
          auction.winnerName.isNotEmpty
              ? 'Winner: ${auction.winnerName} · ₹${auction.currentHighestBid.toStringAsFixed(0)}'
              : 'No bids placed',
          style:
              GoogleFonts.poppins(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing: StatusBadge(status: auction.status),
      ),
    );
  }
}

class _CreateAuctionSheet extends StatefulWidget {
  final String subGroupId;
  const _CreateAuctionSheet({required this.subGroupId});

  @override
  State<_CreateAuctionSheet> createState() => _CreateAuctionSheetState();
}

class _CreateAuctionSheetState extends State<_CreateAuctionSheet> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _bidCtrl = TextEditingController();
  final DateTime _startTime = DateTime.now().add(const Duration(hours: 1));
  final DateTime _endTime = DateTime.now().add(const Duration(hours: 25));
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _bidCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    final bid = double.tryParse(_bidCtrl.text);
    if (bid == null || bid <= 0) return;
    setState(() => _loading = true);
    await SubGroupService.createAuction(
      subGroupId: widget.subGroupId,
      itemName: _nameCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      startingBid: bid,
      startTime: _startTime,
      endTime: _endTime,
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
            Text('Create Auction',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                    labelText: 'Item Name',
                    hintStyle: GoogleFonts.poppins(color: AppColors.textHint))),
            const SizedBox(height: 12),
            TextField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                    labelText: 'Description (optional)',
                    hintStyle: GoogleFonts.poppins(color: AppColors.textHint))),
            const SizedBox(height: 12),
            TextField(
                controller: _bidCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: 'Starting Bid (₹)',
                    prefixIcon: const Icon(Icons.currency_rupee),
                    hintStyle: GoogleFonts.poppins(color: AppColors.textHint))),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loading ? null : _create,
              style:
                  ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Create Auction'),
            ),
          ],
        ),
      ),
    );
  }
}
