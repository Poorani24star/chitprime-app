import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/common_widgets.dart';
import '../providers/kyc_provider.dart';
import '../../../core/widgets/app_button.dart';

class KycScreen extends StatefulWidget {
  const KycScreen({super.key});
  @override
  State<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends State<KycScreen> {
  final _formKey = GlobalKey<FormState>();
  final _aadhaarCtrl = TextEditingController();
  final _panCtrl = TextEditingController();
  final _bankCtrl = TextEditingController();
  final _ifscCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController();
  int _step = 0;

  @override
  void initState() {
    super.initState();
    context.read<KycProvider>().loadKycStatus();
  }

  @override
  void dispose() {
    _aadhaarCtrl.dispose(); _panCtrl.dispose(); _bankCtrl.dispose();
    _ifscCtrl.dispose(); _bankNameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KycProvider>();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.pop()),
        title: const Text('KYC Verification'),
      ),
      body: provider.isSubmitted || provider.kycStatus == 'under_review' || provider.kycStatus == 'verified'
          ? _buildStatusScreen(provider.kycStatus)
          : _buildForm(provider),
    );
  }

  Widget _buildStatusScreen(String status) {
    final isVerified = status == 'verified';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 100, height: 100,
            decoration: BoxDecoration(color: (isVerified ? AppColors.success : AppColors.warning).withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(isVerified ? Icons.verified_rounded : Icons.pending_rounded, size: 56, color: isVerified ? AppColors.success : AppColors.warning),
          ),
          const SizedBox(height: 24),
          Text(isVerified ? 'KYC Verified!' : 'Under Review', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 12),
          Text(isVerified ? 'Your KYC has been verified. You have full access to all features.' : 'Your KYC documents are under review. This usually takes 24-48 hours.', style: const TextStyle(fontSize: 14, color: AppColors.textSecondary), textAlign: TextAlign.center),
          const SizedBox(height: 32),
          StatusBadge(label: status.toUpperCase().replaceAll('_', ' '), color: isVerified ? AppColors.success : AppColors.warning),
        ]),
      ),
    );
  }

  Widget _buildForm(KycProvider provider) {
    return Column(children: [
      // Progress steps
      Padding(
        padding: const EdgeInsets.all(20),
        child: Row(children: List.generate(3, (i) => Expanded(child: Row(children: [
          Expanded(child: Container(height: 4, decoration: BoxDecoration(color: i <= _step ? AppColors.primary : AppColors.divider, borderRadius: BorderRadius.circular(2)))),
          if (i < 2) const SizedBox(width: 4),
        ])))),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Form(
            key: _formKey,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(['Identity Documents', 'Bank Details', 'Review & Submit'][_step], style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              Text(['Enter your Aadhaar and PAN details', 'Link your bank account for payouts', 'Review your information before submitting'][_step], style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
              const SizedBox(height: 24),
              if (_step == 0) ...[
                _field('Aadhaar Number', _aadhaarCtrl, Icons.credit_card_rounded, TextInputType.number, maxLen: 12, hint: '12-digit Aadhaar number', validator: (v) => (v?.length ?? 0) < 12 ? 'Enter valid 12-digit Aadhaar' : null),
                const SizedBox(height: 16),
                _field('PAN Number', _panCtrl, Icons.badge_rounded, TextInputType.text, maxLen: 10, hint: 'e.g. ABCDE1234F', validator: (v) => (v?.length ?? 0) < 10 ? 'Enter valid 10-character PAN' : null),
                const SizedBox(height: 20),
                Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.infoLight, borderRadius: BorderRadius.circular(12)), child: const Row(children: [
                  Icon(Icons.lock_rounded, color: AppColors.info, size: 18),
                  SizedBox(width: 10),
                  Expanded(child: Text('Your documents are encrypted and stored securely. We never share your data.', style: TextStyle(fontSize: 12, color: AppColors.info))),
                ])),
              ],
              if (_step == 1) ...[
                _field('Bank Account Number', _bankCtrl, Icons.account_balance_rounded, TextInputType.number, hint: 'Enter account number', validator: (v) => (v?.isEmpty ?? true) ? 'Required' : null),
                const SizedBox(height: 16),
                _field('IFSC Code', _ifscCtrl, Icons.code_rounded, TextInputType.text, hint: 'e.g. SBIN0001234', validator: (v) => (v?.isEmpty ?? true) ? 'Required' : null),
                const SizedBox(height: 16),
                _field('Bank Name', _bankNameCtrl, Icons.business_rounded, TextInputType.text, hint: 'e.g. State Bank of India', validator: (v) => (v?.isEmpty ?? true) ? 'Required' : null),
              ],
              if (_step == 2) ...[
                _reviewRow('Aadhaar', '****${_aadhaarCtrl.text.length >= 4 ? _aadhaarCtrl.text.substring(_aadhaarCtrl.text.length - 4) : _aadhaarCtrl.text}'),
                _reviewRow('PAN', _panCtrl.text.length >= 4 ? '${_panCtrl.text.substring(0, 2)}****${_panCtrl.text.substring(_panCtrl.text.length - 2)}' : _panCtrl.text),
                _reviewRow('Bank Account', 'XXXX${_bankCtrl.text.length >= 4 ? _bankCtrl.text.substring(_bankCtrl.text.length - 4) : _bankCtrl.text}'),
                _reviewRow('IFSC', _ifscCtrl.text),
                _reviewRow('Bank Name', _bankNameCtrl.text),
                const SizedBox(height: 16),
                Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AppColors.warningLight, borderRadius: BorderRadius.circular(12)), child: const Row(children: [
                  Icon(Icons.info_outline_rounded, color: AppColors.warning, size: 18),
                  SizedBox(width: 10),
                  Expanded(child: Text('By submitting, you confirm all details are accurate. False information may result in account suspension.', style: TextStyle(fontSize: 12, color: AppColors.warning))),
                ])),
              ],
            ]),
          ),
        ),
      ),
      // Navigation buttons
      Padding(
        padding: const EdgeInsets.all(20),
        child: Row(children: [
          if (_step > 0) ...[
            Expanded(child: OutlinedButton(onPressed: () => setState(() => _step--), child: const Text('Back'))),
            const SizedBox(width: 12),
          ],
          Expanded(
            flex: 2,
            child: Consumer<KycProvider>(
              builder: (_, prov, __) => GradientButton(
                label: _step < 2 ? 'Continue' : 'Submit KYC',
                isLoading: prov.isLoading,
                icon: _step < 2 ? Icons.arrow_forward_rounded : Icons.check_circle_rounded,
                onPressed: () async {
                  if (_step < 2) {
                    if (_formKey.currentState!.validate()) setState(() => _step++);
                  } else {
                    final success = await prov.submitKyc(aadhaarNumber: _aadhaarCtrl.text, panNumber: _panCtrl.text, bankAccount: _bankCtrl.text, ifscCode: _ifscCtrl.text, bankName: _bankNameCtrl.text);
                    if (success && context.mounted) {
                      showSnack(context, 'KYC submitted successfully! Under review.');
                    } else if (context.mounted && prov.error != null) showSnack(context, prov.error!, isError: true);
                  }
                },
              ),
            ),
          ),
        ]),
      ),
    ]);
  }

  Widget _field(String label, TextEditingController ctrl, IconData icon, TextInputType type, {String? hint, int? maxLen, String? Function(String?)? validator}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: type,
      maxLength: maxLen,
      inputFormatters: type == TextInputType.number ? [FilteringTextInputFormatter.digitsOnly] : null,
      validator: validator,
      decoration: InputDecoration(hintText: hint ?? label, prefixIcon: Icon(icon, size: 20), counterText: '', labelText: label),
    );
  }

  Widget _reviewRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(children: [
      SizedBox(width: 120, child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
      Expanded(child: Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
    ]),
  );
}

// Color constants are in AppColors class
