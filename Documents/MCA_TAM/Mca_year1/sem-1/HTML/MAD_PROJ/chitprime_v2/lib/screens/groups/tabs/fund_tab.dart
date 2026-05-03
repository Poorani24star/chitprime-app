import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../config/app_colors.dart';
import '../../../data/models/sub_group_data_models.dart';
import '../../../data/services/sub_group_service.dart';
import '../../../models/sub_group_model.dart';
import '../../../providers/auth_provider.dart';
import '../../../widgets/common_widgets.dart';

class FundTab extends StatefulWidget {
  final SubGroupModel subGroup;
  final bool isAdmin;
  const FundTab({super.key, required this.subGroup, required this.isAdmin});

  @override
  State<FundTab> createState() => _FundTabState();
}

class _FundTabState extends State<FundTab> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return StreamBuilder<List<FundRequestModel>>(
      stream: SubGroupService.fundRequestsStream(widget.subGroup.subGroupId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: 3,
            itemBuilder: (_, __) => const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: ShimmerLoader(height: 180),
            ),
          );
        }

        final requests = snap.data ?? [];

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Header summary
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppColors.tealGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Monthly Contribution',
                    style: GoogleFonts.poppins(
                        fontSize: 13, color: Colors.white70),
                  ),
                  Text(
                    '₹${widget.subGroup.monthlyContribution.toStringAsFixed(0)}',
                    style: GoogleFonts.poppins(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: Colors.white, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        'You\'ve paid this month!',
                        style: GoogleFonts.poppins(
                            fontSize: 13, color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Fund Requests',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (widget.isAdmin)
                  IconButton(
                    icon: const Icon(Icons.add_circle, color: AppColors.accent),
                    onPressed: () => _showCreateSheet(context),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            if (requests.isEmpty)
              EmptyStateWidget(
                icon: Icons.account_balance_wallet_outlined,
                title: 'No fund requests',
                subtitle: widget.isAdmin
                    ? 'Create a fund request for the group'
                    : 'Admin can create fund requests',
                actionLabel: widget.isAdmin ? 'Create Request' : null,
                onAction:
                    widget.isAdmin ? () => _showCreateSheet(context) : null,
              )
            else
              ...requests.map((req) => _FundRequestCard(
                    request: req,
                    subGroup: widget.subGroup,
                    isAdmin: widget.isAdmin,
                  )),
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
      builder: (_) => _CreateFundSheet(subGroupId: widget.subGroup.subGroupId),
    );
  }
}

class _FundRequestCard extends StatefulWidget {
  final FundRequestModel request;
  final SubGroupModel subGroup;
  final bool isAdmin;
  const _FundRequestCard({
    required this.request,
    required this.subGroup,
    required this.isAdmin,
  });

  @override
  State<_FundRequestCard> createState() => _FundRequestCardState();
}

class _FundRequestCardState extends State<_FundRequestCard> {
  bool _voting = false;

  Future<void> _vote(bool approve) async {
    setState(() => _voting = true);
    await SubGroupService.voteFundRequest(
      subGroupId: widget.subGroup.subGroupId,
      requestId: widget.request.requestId,
      approve: approve,
      totalMembers: widget.subGroup.currentMembers,
    );
    setState(() => _voting = false);
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().currentUser?.uid ?? '';
    final hasVoted = widget.request.hasVoted(uid);
    final hasApproved = widget.request.hasApproved(uid);
    final progress = widget.request.progressPercent;
    final daysLeft = widget.request.deadline.difference(DateTime.now()).inDays;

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
                StatusBadge(status: widget.request.status),
                const Spacer(),
                Text(
                  daysLeft > 0 ? '$daysLeft days left' : 'Expired',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: daysLeft > 0
                        ? AppColors.textSecondary
                        : AppColors.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '💰 ${widget.request.title}',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (widget.request.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                widget.request.description,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Target: ₹${widget.request.targetAmount.toStringAsFixed(0)}',
                  style: GoogleFonts.poppins(
                      fontSize: 13, color: AppColors.textSecondary),
                ),
                Text(
                  'Collected: ₹${widget.request.collectedAmount.toStringAsFixed(0)}',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progress),
                duration: const Duration(milliseconds: 800),
                builder: (_, val, __) => LinearProgressIndicator(
                  value: val,
                  backgroundColor: AppColors.surface,
                  color:
                      progress >= 1.0 ? AppColors.success : AppColors.secondary,
                  minHeight: 8,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.check_circle_outline,
                    color: AppColors.success, size: 14),
                const SizedBox(width: 4),
                Text(
                  '${widget.request.approvalCount} Approved',
                  style: GoogleFonts.poppins(
                      fontSize: 11, color: AppColors.success),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.cancel_outlined,
                    color: AppColors.error, size: 14),
                const SizedBox(width: 4),
                Text(
                  '${widget.request.rejectionCount} Rejected',
                  style:
                      GoogleFonts.poppins(fontSize: 11, color: AppColors.error),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Voting buttons
            if (!hasVoted && widget.request.status == 'pending')
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _voting ? null : () => _vote(true),
                      icon: const Icon(Icons.check,
                          size: 16, color: AppColors.success),
                      label: const Text('Approve'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.success,
                        side: const BorderSide(color: AppColors.success),
                        minimumSize: const Size(0, 40),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _voting ? null : () => _vote(false),
                      icon: const Icon(Icons.close,
                          size: 16, color: AppColors.error),
                      label: const Text('Reject'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        minimumSize: const Size(0, 40),
                      ),
                    ),
                  ),
                ],
              ),

            if (hasVoted && widget.request.status == 'pending')
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: hasApproved
                      ? AppColors.successLight
                      : AppColors.errorLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  hasApproved
                      ? '✅ You approved this request'
                      : '❌ You rejected this request',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: hasApproved ? AppColors.success : AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

            if (widget.request.status == 'approved')
              ElevatedButton.icon(
                onPressed: () => _showContributeSheet(context),
                icon: const Icon(Icons.payment, size: 16),
                label: const Text('💳 Contribute'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 44),
                  backgroundColor: AppColors.secondary,
                ),
              ),

            if (widget.request.status == 'completed')
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_circle, color: AppColors.success),
                    const SizedBox(width: 8),
                    Text(
                      '✅ COMPLETED',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showContributeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _ContributeSheet(
        request: widget.request,
        subGroupId: widget.subGroup.subGroupId,
        suggestedAmount: widget.subGroup.monthlyContribution,
      ),
    );
  }
}

class _ContributeSheet extends StatefulWidget {
  final FundRequestModel request;
  final String subGroupId;
  final double suggestedAmount;
  const _ContributeSheet({
    required this.request,
    required this.subGroupId,
    required this.suggestedAmount,
  });

  @override
  State<_ContributeSheet> createState() => _ContributeSheetState();
}

class _ContributeSheetState extends State<_ContributeSheet> {
  final _amountCtrl = TextEditingController();
  String _method = 'UPI';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _amountCtrl.text = widget.suggestedAmount.toStringAsFixed(0);
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    final amount = double.tryParse(_amountCtrl.text);
    if (amount == null || amount <= 0) return;
    final user = context.read<AuthProvider>().currentUser;
    setState(() => _loading = true);

    await Future.delayed(const Duration(milliseconds: 1500));

    await SubGroupService.contribute(
      subGroupId: widget.subGroupId,
      requestId: widget.request.requestId,
      amount: amount,
      method: _method,
      userName: user?.name ?? 'Member',
    );

    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Payment of ₹${amount.toStringAsFixed(0)} confirmed! 🎉'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final amount = double.tryParse(_amountCtrl.text) ?? 0;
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
            Text('Make Contribution',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(widget.request.title,
                style: GoogleFonts.poppins(
                    fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Amount (₹)',
                prefixIcon: const Icon(Icons.currency_rupee),
                hintStyle: GoogleFonts.poppins(color: AppColors.textHint),
              ),
            ),
            const SizedBox(height: 16),
            Text('Payment Method',
                style: GoogleFonts.poppins(
                    fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 2.5,
              children: [
                _MethodTile(
                    icon: '📱',
                    label: 'UPI',
                    selected: _method == 'UPI',
                    onTap: () => setState(() => _method = 'UPI')),
                _MethodTile(
                    icon: '💳',
                    label: 'Card',
                    selected: _method == 'Card',
                    onTap: () => setState(() => _method = 'Card')),
                _MethodTile(
                    icon: '🏦',
                    label: 'Net Banking',
                    selected: _method == 'Net Banking',
                    onTap: () => setState(() => _method = 'Net Banking')),
                _MethodTile(
                    icon: '💰',
                    label: 'Wallet',
                    selected: _method == 'Wallet',
                    onTap: () => setState(() => _method = 'Wallet')),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  _SummaryRow('Amount', '₹${amount.toStringAsFixed(0)}'),
                  const _SummaryRow('Processing Fee', 'Free'),
                  const Divider(height: 12),
                  _SummaryRow('Total', '₹${amount.toStringAsFixed(0)}',
                      bold: true),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loading ? null : _pay,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
                backgroundColor: AppColors.secondary,
              ),
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Text('Confirm & Pay ₹${amount.toStringAsFixed(0)}',
                      style: GoogleFonts.poppins(
                          fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _MethodTile(
      {required this.icon,
      required this.label,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.divider,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 6),
            Text(label,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.primary : AppColors.textPrimary,
                )),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _SummaryRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: bold ? AppColors.textPrimary : AppColors.textSecondary,
                fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
              )),
          Text(value,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: bold ? AppColors.primary : AppColors.textPrimary,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              )),
        ],
      ),
    );
  }
}

class _CreateFundSheet extends StatefulWidget {
  final String subGroupId;
  const _CreateFundSheet({required this.subGroupId});

  @override
  State<_CreateFundSheet> createState() => _CreateFundSheetState();
}

class _CreateFundSheetState extends State<_CreateFundSheet> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  DateTime _deadline = DateTime.now().add(const Duration(days: 7));
  bool _loading = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_titleCtrl.text.trim().isEmpty) return;
    final amount = double.tryParse(_amountCtrl.text);
    if (amount == null || amount <= 0) return;
    setState(() => _loading = true);
    final user = context.read<AuthProvider>().currentUser;
    await SubGroupService.createFundRequest(
      subGroupId: widget.subGroupId,
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      targetAmount: amount,
      deadline: _deadline,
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
            Text('Create Fund Request',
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
                controller: _descCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                    labelText: 'Description (optional)',
                    hintStyle: GoogleFonts.poppins(color: AppColors.textHint))),
            const SizedBox(height: 12),
            TextField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: 'Target Amount (₹)',
                    prefixIcon: const Icon(Icons.currency_rupee),
                    hintStyle: GoogleFonts.poppins(color: AppColors.textHint))),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading:
                  const Icon(Icons.calendar_today, color: AppColors.primary),
              title: Text(
                  'Deadline: ${_deadline.day}/${_deadline.month}/${_deadline.year}',
                  style: GoogleFonts.poppins(fontSize: 13)),
              trailing: TextButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _deadline,
                    firstDate: DateTime.now().add(const Duration(days: 1)),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) setState(() => _deadline = picked);
                },
                child: const Text('Change'),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loading ? null : _create,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Create Request'),
            ),
          ],
        ),
      ),
    );
  }
}
