import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/app_utils.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../fraud_detection/providers/fraud_provider.dart';

class FraudTab extends StatelessWidget {
  const FraudTab({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FraudProvider>();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSummary(provider),
        const SizedBox(height: 16),
        const SectionHeader(title: 'Active Alerts'),
        const SizedBox(height: 12),
        ...provider.alerts.map((a) => _AlertCard(alert: a)),
        const SizedBox(height: 16),
        _buildPreventionTools(),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSummary(FraudProvider provider) {
    return Row(
      children: [
        Expanded(
          child: _summaryCard('High', '${provider.highAlerts}',
              AppColors.error, Icons.warning_rounded),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _summaryCard('Medium', '${provider.mediumAlerts}',
              AppColors.warning, Icons.info_rounded),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _summaryCard('Low', '${provider.lowAlerts}',
              AppColors.accent, Icons.notifications_rounded),
        ),
      ],
    );
  }

  Widget _summaryCard(
      String label, String count, Color color, IconData icon) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(count,
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: color)),
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildPreventionTools() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Fraud Prevention Tools',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 12),
          ...[
            ('AI Detection Model', Icons.psychology_rounded, AppColors.primary),
            ('Velocity Checks', Icons.speed_rounded, AppColors.secondary),
            ('Document Verification', Icons.verified_rounded, AppColors.success),
            ('Blacklist Management', Icons.block_rounded, AppColors.error),
          ].map((t) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: t.$3.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(t.$2, color: t.$3, size: 18),
                ),
                title: Text(t.$1,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary)),
                trailing: const Icon(Icons.arrow_forward_ios_rounded,
                    size: 14, color: AppColors.textSecondary),
                onTap: () {},
              )),
        ],
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  final dynamic alert;
  const _AlertCard({required this.alert});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<FraudProvider>();
    final severityColor = alert.severity == 'high'
        ? AppColors.error
        : alert.severity == 'medium'
            ? AppColors.warning
            : AppColors.accent;

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: severityColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.warning_rounded,
                    color: severityColor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(alert.alertType,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: AppColors.textPrimary)),
                    Text(alert.userName,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusBadge(
                      label: alert.severity.toUpperCase(),
                      color: severityColor),
                  const SizedBox(height: 4),
                  StatusBadge(
                    label: alert.status.toUpperCase(),
                    color: alert.status == 'open'
                        ? AppColors.error
                        : alert.status == 'investigating'
                            ? AppColors.warning
                            : AppColors.success,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(alert.description,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded,
                    size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(alert.evidence,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textSecondary)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Risk Score: ${alert.riskScore.toInt()} • ${AppUtils.timeAgo(alert.detectedAt)}',
            style: const TextStyle(
                fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (alert.status == 'open')
                Expanded(
                  child: _btn('Investigate', Icons.search_rounded,
                      AppColors.warning,
                      () => provider.investigateAlert(alert.alertId)),
                ),
              if (alert.status == 'open') const SizedBox(width: 8),
              if (alert.status != 'resolved')
                Expanded(
                  child: _btn('Resolve', Icons.check_circle_rounded,
                      AppColors.success,
                      () => provider.resolveAlert(alert.alertId)),
                ),
              if (alert.status == 'resolved')
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle_rounded,
                            size: 14, color: AppColors.success),
                        SizedBox(width: 4),
                        Text('Resolved',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppColors.success,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _btn(String label, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 12, color: color, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
