import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../config/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../widgets/common_widgets.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _entryAmountController = TextEditingController();
  final _maxMembersController = TextEditingController(text: '20');

  int _gradientIndex = 0;
  String? _error;

  static const List<LinearGradient> _gradients = [
    AppColors.cardGradient1,
    AppColors.cardGradient2,
    AppColors.cardGradient3,
    AppColors.primaryGradient,
    AppColors.successGradient,
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _entryAmountController.dispose();
    _maxMembersController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _nameController.text.trim();
    final description = _descController.text.trim();
    final entryAmount = double.tryParse(_entryAmountController.text.trim());
    final maxMembers = int.tryParse(_maxMembersController.text.trim());

    if (name.isEmpty) {
      setState(() => _error = 'Please enter a group name');
      return;
    }
    if (entryAmount == null || entryAmount <= 0) {
      setState(() => _error = 'Please enter a valid entry amount');
      return;
    }
    if (maxMembers == null || maxMembers < 2) {
      setState(() => _error = 'Max members must be at least 2');
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final groupProvider = context.read<GroupProvider>();
    final user = authProvider.currentUser;
    if (user == null) {
      setState(() => _error = 'Please sign in again before creating a group');
      return;
    }

    final success = await groupProvider.createGroup(
      name,
      description,
      user.uid,
      user.name,
      entryAmount: entryAmount,
      maxMembers: maxMembers,
      coverGradientIndex: _gradientIndex,
    );

    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Group created successfully'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.pop(context);
    } else {
      setState(() => _error = groupProvider.error ?? 'Failed to create group');
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _nameController.text.trim();
    final entryText = _entryAmountController.text.trim();
    final maxMembersText = _maxMembersController.text.trim();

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
          'Create Group',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      body: Consumer<GroupProvider>(
        builder: (context, provider, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PreviewCard(
                  name: name.isEmpty ? 'Group Name' : name,
                  entryAmount:
                      entryText.isEmpty ? 'Entry amount' : 'Rs. $entryText',
                  maxMembers: maxMembersText.isEmpty
                      ? 'Members'
                      : '$maxMembersText members',
                  gradient: _gradients[_gradientIndex],
                ),
                const SizedBox(height: 20),
                const _SectionTitle(
                  title: 'Group Details',
                  subtitle: 'Only admins can create and manage groups.',
                ),
                const SizedBox(height: 12),
                CPTextField(
                  controller: _nameController,
                  label: 'Group Name',
                  prefixIcon: Icons.group_outlined,
                  onChanged: (_) => setState(() => _error = null),
                ),
                const SizedBox(height: 14),
                CPTextField(
                  controller: _descController,
                  label: 'Description (optional)',
                  prefixIcon: Icons.description_outlined,
                  maxLines: 3,
                  onChanged: (_) => setState(() => _error = null),
                ),
                const SizedBox(height: 20),
                const _SectionTitle(
                  title: 'Contribution Rules',
                  subtitle:
                      'Set the entry amount and member limit for this group.',
                ),
                const SizedBox(height: 12),
                CPTextField(
                  controller: _entryAmountController,
                  label: 'Entry Amount',
                  hint: 'Example: 5000',
                  prefixIcon: Icons.currency_rupee,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() => _error = null),
                ),
                const SizedBox(height: 14),
                CPTextField(
                  controller: _maxMembersController,
                  label: 'Max Members',
                  hint: 'Example: 20',
                  prefixIcon: Icons.groups_outlined,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() => _error = null),
                ),
                const SizedBox(height: 20),
                const _SectionTitle(title: 'Cover Color'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: List.generate(
                    _gradients.length,
                    (index) => _GradientChoice(
                      gradient: _gradients[index],
                      selected: _gradientIndex == index,
                      onTap: () => setState(() => _gradientIndex = index),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 20),
                  _ErrorBox(message: _error!),
                ],
                const SizedBox(height: 28),
                CPButton.primary(
                  label: 'Create Group',
                  isLoading: provider.isLoading,
                  onPressed: provider.isLoading ? null : _create,
                  icon: Icons.add_circle_outline,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  final String name;
  final String entryAmount;
  final String maxMembers;
  final LinearGradient gradient;

  const _PreviewCard({
    required this.name,
    required this.entryAmount,
    required this.maxMembers,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'G';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                initial,
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _PreviewPill(
                        icon: Icons.payments_outlined, label: entryAmount),
                    _PreviewPill(
                        icon: Icons.groups_outlined, label: maxMembers),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _PreviewPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _GradientChoice extends StatelessWidget {
  final LinearGradient gradient;
  final bool selected;
  final VoidCallback onTap;

  const _GradientChoice({
    required this.gradient,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          gradient: gradient,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? AppColors.textPrimary : Colors.transparent,
            width: 3,
          ),
        ),
        child: selected
            ? const Icon(Icons.check, color: Colors.white, size: 20)
            : null,
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;

  const _SectionTitle({required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: GoogleFonts.poppins(
                fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;

  const _ErrorBox({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.poppins(fontSize: 13, color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
