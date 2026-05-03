import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/common_widgets.dart';
import '../providers/group_provider.dart';

class JoinByCodeScreen extends StatefulWidget {
  const JoinByCodeScreen({super.key});
  @override
  State<JoinByCodeScreen> createState() => _JoinByCodeScreenState();
}

class _JoinByCodeScreenState extends State<JoinByCodeScreen> {
  final _codeCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() { _codeCtrl.dispose(); super.dispose(); }

  Future<void> _join() async {
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.length != 6) {
      setState(() => _error = 'Please enter a valid 6-character group code');
      return;
    }
    setState(() { _loading = true; _error = null; });
    final result = await context.read<GroupProvider>().joinGroupByCode(code);
    if (!mounted) return;
    setState(() => _loading = false);
    if (result['success'] == true) {
      showSnack(context, result['message'] ?? 'Successfully joined!');
      context.pop();
    } else {
      setState(() => _error = result['message'] ?? 'Failed to join group');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.pop()),
        title: const Text('Join Group by Code'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Illustration
          Center(
            child: Container(
              width: 100, height: 100,
              decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(24)),
              child: const Icon(Icons.group_add_rounded, color: Colors.white, size: 52),
            ),
          ),
          const SizedBox(height: 24),
          const Center(child: Text('Enter Group Code', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
          const SizedBox(height: 8),
          const Center(child: Text('Ask your admin for the 6-character group code', style: TextStyle(fontSize: 14, color: AppColors.textSecondary), textAlign: TextAlign.center)),
          const SizedBox(height: 32),
          // Code input
          TextFormField(
            controller: _codeCtrl,
            textCapitalization: TextCapitalization.characters,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]'))],
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: 8, color: AppColors.textPrimary),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: 'XXXXXX',
              hintStyle: const TextStyle(fontSize: 24, letterSpacing: 8, color: AppColors.textHint),
              counterText: '',
              errorText: _error,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.divider, width: 2)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.primary, width: 2)),
              errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.error, width: 2)),
              contentPadding: const EdgeInsets.symmetric(vertical: 20),
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: 32),
          GradientButton(
            label: 'Join Group',
            isLoading: _loading,
            onPressed: _join,
            icon: Icons.login_rounded,
          ),
          const SizedBox(height: 16),
          // Info box
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.infoLight, borderRadius: BorderRadius.circular(12)),
            child: const Row(children: [
              Icon(Icons.info_outline_rounded, color: AppColors.info, size: 18),
              SizedBox(width: 10),
              Expanded(child: Text('The group code is provided by your admin. It is a 6-character alphanumeric code (e.g. AB12CD).', style: TextStyle(fontSize: 12, color: AppColors.info))),
            ]),
          ),
        ]),
      ),
    );
  }
}
