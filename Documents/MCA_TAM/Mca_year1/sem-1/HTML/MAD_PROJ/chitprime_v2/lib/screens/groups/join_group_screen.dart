import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../config/app_colors.dart';
import '../../models/group_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/group_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/common_widgets.dart';

class JoinGroupScreen extends StatefulWidget {
  const JoinGroupScreen({super.key});

  @override
  State<JoinGroupScreen> createState() => _JoinGroupScreenState();
}

class _JoinGroupScreenState extends State<JoinGroupScreen> {
  final _codeController = TextEditingController();
  String? _error;
  bool _searching = false;
  GroupModel? _foundGroup;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final code = _codeController.text.trim().toUpperCase();
    if (code.length != 6) {
      setState(() {
        _error = 'Please enter a valid 6-character code';
        _foundGroup = null;
      });
      return;
    }
    setState(() {
      _searching = true;
      _error = null;
      _foundGroup = null;
    });
    try {
      final group = await FirestoreService().getGroupByCode(code);
      setState(() {
        _searching = false;
        if (group == null) {
          _error =
              'No group found with code "$code". Check the code and try again.';
        } else {
          _foundGroup = group;
        }
      });
    } catch (e) {
      setState(() {
        _searching = false;
        _error = 'Something went wrong. Try again.';
      });
    }
  }

  Future<void> _join() async {
    if (_foundGroup == null) return;
    final user = context.read<AuthProvider>().currentUser;
    if (user == null) return;

    final groupProvider = context.read<GroupProvider>();
    final success = await groupProvider.joinGroupByCode(
      _foundGroup!.groupCode,
      user,
    );

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Joined "${_foundGroup!.groupName}"! 🎉'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
        Navigator.pop(context);
      } else {
        setState(() => _error = groupProvider.error ?? 'Failed to join group');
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
        title: Text('Join a Group',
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
                const SizedBox(height: 16),

                // Info card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.infoLight,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.vpn_key_outlined,
                          color: AppColors.info, size: 40),
                      const SizedBox(height: 12),
                      Text('Enter Group Code',
                          style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary)),
                      const SizedBox(height: 6),
                      Text(
                        'Ask the group admin for the 6-character code to join their group',
                        style: GoogleFonts.poppins(
                            fontSize: 13, color: AppColors.textSecondary),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Error
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.errorLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline,
                            color: AppColors.error, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_error!,
                              style: const TextStyle(
                                  color: AppColors.error, fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Code input
                CPTextField(
                  controller: _codeController,
                  label: 'Group Code',
                  hint: 'e.g. CP4X2K',
                  prefixIcon: Icons.tag,
                  onChanged: (_) => setState(() {
                    _error = null;
                    _foundGroup = null;
                  }),
                ),
                const SizedBox(height: 16),

                // Search button
                CPButton.primary(
                  label: 'Find Group',
                  isLoading: _searching,
                  onPressed: _searching ? null : _search,
                  icon: Icons.search,
                ),

                // Found group preview
                if (_foundGroup != null) ...[
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: AppColors.success.withValues(alpha: 0.4)),
                      boxShadow: const [
                        BoxShadow(color: AppColors.shadow, blurRadius: 8)
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGradient,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(
                                  _foundGroup!.groupName.isNotEmpty
                                      ? _foundGroup!.groupName[0].toUpperCase()
                                      : 'G',
                                  style: GoogleFonts.poppins(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_foundGroup!.groupName,
                                      style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary)),
                                  Text('Admin: ${_foundGroup!.adminName}',
                                      style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          color: AppColors.textSecondary)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.successLight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text('Found ✓',
                                  style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.success)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (_foundGroup!.description.isNotEmpty) ...[
                          Text(_foundGroup!.description,
                              style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: AppColors.textSecondary)),
                          const SizedBox(height: 10),
                        ],
                        Row(
                          children: [
                            _InfoPill(
                                icon: Icons.people_outline,
                                label: '${_foundGroup!.memberCount} members'),
                            const SizedBox(width: 8),
                            _InfoPill(
                                icon: Icons.folder_outlined,
                                label:
                                    '${_foundGroup!.subGroupCount} sub-groups'),
                            const SizedBox(width: 8),
                            _InfoPill(
                                icon: Icons.circle,
                                label:
                                    _foundGroup!.isActive ? 'Active' : 'Paused',
                                color: _foundGroup!.isActive
                                    ? AppColors.success
                                    : AppColors.warning),
                          ],
                        ),
                        const SizedBox(height: 16),
                        CPButton.primary(
                          label: 'Confirm & Join Group',
                          isLoading: provider.isLoading,
                          onPressed: provider.isLoading ? null : _join,
                          icon: Icons.group_add,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _InfoPill(
      {required this.icon,
      required this.label,
      this.color = AppColors.textSecondary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label, style: GoogleFonts.poppins(fontSize: 11, color: color)),
        ],
      ),
    );
  }
}
