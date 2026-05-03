import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../config/app_colors.dart';
import '../../config/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/sub_group_provider.dart';
import '../../widgets/common_widgets.dart';

class CreateSubGroupScreen extends StatefulWidget {
  final String parentGroupId;
  const CreateSubGroupScreen({super.key, required this.parentGroupId});

  @override
  State<CreateSubGroupScreen> createState() => _CreateSubGroupScreenState();
}

class _CreateSubGroupScreenState extends State<CreateSubGroupScreen> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _contributionController = TextEditingController();

  String _fundType = 'auction';
  int _totalMembers = 10;
  int _cycleDuration = 12;
  int _auctionWindowHours = 24;
  DateTime _startDate = DateTime.now().add(const Duration(days: 7));
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _contributionController.dispose();
    super.dispose();
  }

  double get _monthlyContribution =>
      double.tryParse(_contributionController.text) ?? 0;

  double get _totalPool => _monthlyContribution * _totalMembers;
  double get _commission => _totalPool * AppConstants.commissionRate;
  double get _gst => _commission * AppConstants.gstRate;
  double get _netPayout => _totalPool - _commission - _gst;

  Future<void> _create() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() => _error = 'Please enter a sub-group name');
      return;
    }
    if (_monthlyContribution < AppConstants.minContribution) {
      setState(() => _error =
          'Minimum contribution is ₹${AppConstants.minContribution.toStringAsFixed(0)}');
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final subGroupProvider = context.read<SubGroupProvider>();
    final user = authProvider.currentUser;
    if (user == null) return;

    final success = await subGroupProvider.createSubGroup(
      parentGroupId: widget.parentGroupId,
      name: _nameController.text.trim(),
      description: _descController.text.trim(),
      fundType: _fundType,
      monthlyContribution: _monthlyContribution,
      totalMembers: _totalMembers,
      cycleDuration: _cycleDuration,
      auctionWindowHours: _auctionWindowHours,
      startDate: _startDate,
      adminUid: user.uid,
    );

    if (mounted) {
      if (success) {
        _showSuccessDialog();
      } else {
        setState(() =>
            _error = subGroupProvider.error ?? 'Failed to create sub-group');
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('🎉 Sub-Group Created!'),
        content: Text(
          '"${_nameController.text.trim()}" has been created successfully.',
          style: GoogleFonts.poppins(fontSize: 14),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // close dialog
              Navigator.pop(context); // go back to group dashboard
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
          'Create Chit Group',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      body: Consumer<SubGroupProvider>(
        builder: (context, provider, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.errorLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _error!,
                      style:
                          const TextStyle(color: AppColors.error, fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Fund Type Selector
                Text(
                  'Fund Type',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 2.2,
                  children: [
                    _FundTypeTile(
                      icon: '🔨',
                      title: 'Auction',
                      subtitle: 'Highest bid wins',
                      value: 'auction',
                      selected: _fundType == 'auction',
                      onTap: () => setState(() => _fundType = 'auction'),
                    ),
                    _FundTypeTile(
                      icon: '🎲',
                      title: 'Lottery',
                      subtitle: 'Random draw',
                      value: 'lottery',
                      selected: _fundType == 'lottery',
                      onTap: () => setState(() => _fundType = 'lottery'),
                    ),
                    _FundTypeTile(
                      icon: '📋',
                      title: 'On-request',
                      subtitle: 'First to request',
                      value: 'on_request',
                      selected: _fundType == 'on_request',
                      onTap: () => setState(() => _fundType = 'on_request'),
                    ),
                    _FundTypeTile(
                      icon: '🎉',
                      title: 'Festival',
                      subtitle: 'Fixed date',
                      value: 'festival',
                      selected: _fundType == 'festival',
                      onTap: () => setState(() => _fundType = 'festival'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                CPTextField(
                  controller: _nameController,
                  label: 'Sub-Group Name',
                  prefixIcon: Icons.group_outlined,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),
                CPTextField(
                  controller: _descController,
                  label: 'Description (optional)',
                  prefixIcon: Icons.description_outlined,
                  maxLines: 3,
                ),
                const SizedBox(height: 14),
                CPTextField(
                  controller: _contributionController,
                  label: 'Monthly Contribution (₹)',
                  prefixIcon: Icons.currency_rupee,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 20),

                // Total Members Slider
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Members',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$_totalMembers',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: _totalMembers.toDouble(),
                  min: AppConstants.minMembers.toDouble(),
                  max: AppConstants.maxMembers.toDouble(),
                  divisions: AppConstants.maxMembers - AppConstants.minMembers,
                  activeColor: AppColors.primary,
                  onChanged: (v) => setState(() => _totalMembers = v.round()),
                ),
                const SizedBox(height: 12),

                // Cycle Duration
                Text(
                  'Cycle Duration',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [6, 12, 18, 24, 36].map((months) {
                    final selected = _cycleDuration == months;
                    return ChoiceChip(
                      label: Text('$months mo'),
                      selected: selected,
                      onSelected: (_) =>
                          setState(() => _cycleDuration = months),
                      selectedColor: AppColors.primary,
                      labelStyle: GoogleFonts.poppins(
                        color: selected ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                // Auction Window
                if (_fundType == 'auction') ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Auction Window',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '$_auctionWindowHours hrs',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _auctionWindowHours.toDouble(),
                    min: 12,
                    max: 72,
                    divisions: 10,
                    activeColor: AppColors.primary,
                    onChanged: (v) =>
                        setState(() => _auctionWindowHours = v.round()),
                  ),
                  const SizedBox(height: 12),
                ],

                // Start Date
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today,
                      color: AppColors.primary),
                  title: Text(
                    'Start Date',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${_startDate.day}/${_startDate.month}/${_startDate.year}',
                    style: GoogleFonts.poppins(
                        fontSize: 13, color: AppColors.textSecondary),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _startDate,
                        firstDate: DateTime.now().add(const Duration(days: 1)),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) setState(() => _startDate = picked);
                    },
                    child: const Text('Change'),
                  ),
                ),
                const SizedBox(height: 20),

                // Financial Summary
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.infoLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.calculate_outlined,
                              color: AppColors.info, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            '💰 Financial Summary',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.info,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _SummaryRow('Total Pool per Cycle',
                          '₹${_totalPool.toStringAsFixed(0)}'),
                      _SummaryRow('Platform Commission (3%)',
                          '₹${_commission.toStringAsFixed(0)}'),
                      _SummaryRow('GST on Commission (18%)',
                          '₹${_gst.toStringAsFixed(0)}'),
                      const Divider(height: 16),
                      _SummaryRow(
                        'Net Payout per Winner',
                        '₹${_netPayout.toStringAsFixed(0)}',
                        bold: true,
                      ),
                      _SummaryRow(
                        'Full Duration Value',
                        '₹${(_netPayout * _cycleDuration).toStringAsFixed(0)}',
                        bold: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                CPButton.primary(
                  label: 'Create Sub-Group',
                  isLoading: provider.isLoading,
                  onPressed: provider.isLoading ? null : _create,
                  icon: Icons.add_circle_outline,
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FundTypeTile extends StatelessWidget {
  final String icon;
  final String title;
  final String subtitle;
  final String value;
  final bool selected;
  final VoidCallback onTap;

  const _FundTypeTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.divider,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Text(icon, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color:
                          selected ? AppColors.primary : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: AppColors.textSecondary,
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
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: bold ? AppColors.textPrimary : AppColors.textSecondary,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: bold ? AppColors.primary : AppColors.textPrimary,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
