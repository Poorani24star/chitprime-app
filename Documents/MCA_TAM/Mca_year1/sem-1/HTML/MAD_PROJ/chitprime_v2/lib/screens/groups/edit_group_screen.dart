import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../config/app_colors.dart';
import '../../models/group_model.dart';
import '../../providers/group_provider.dart';
import '../../widgets/common_widgets.dart';

class EditGroupScreen extends StatefulWidget {
  final GroupModel group;
  const EditGroupScreen({super.key, required this.group});

  @override
  State<EditGroupScreen> createState() => _EditGroupScreenState();
}

class _EditGroupScreenState extends State<EditGroupScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.group.groupName);
    _descCtrl = TextEditingController(text: widget.group.description);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Group name cannot be empty');
      return;
    }
    final provider = context.read<GroupProvider>();
    final success = await provider.updateGroup(
      widget.group.groupId,
      _nameCtrl.text.trim(),
      _descCtrl.text.trim(),
    );
    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Group updated successfully!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context);
      } else {
        setState(() => _error = provider.error ?? 'Failed to update group');
      }
    }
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
        title: Text('Edit Group',
            style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white)),
      ),
      body: Consumer<GroupProvider>(
        builder: (context, provider, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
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
                    child: Text(_error!,
                        style: const TextStyle(
                            color: AppColors.error, fontSize: 13)),
                  ),
                  const SizedBox(height: 16),
                ],
                CPTextField(
                  controller: _nameCtrl,
                  label: 'Group Name',
                  prefixIcon: Icons.group_outlined,
                  onChanged: (_) => setState(() => _error = null),
                ),
                const SizedBox(height: 16),
                CPTextField(
                  controller: _descCtrl,
                  label: 'Description (optional)',
                  prefixIcon: Icons.description_outlined,
                  maxLines: 3,
                ),
                const SizedBox(height: 32),
                CPButton.primary(
                  label: 'Save Changes',
                  isLoading: provider.isLoading,
                  onPressed: provider.isLoading ? null : _save,
                  icon: Icons.save_outlined,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
