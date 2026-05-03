import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config/app_colors.dart';

// ────── CP BUTTON ──────
class CPButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final double height;
  final double? width;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool isOutlined;
  final bool isDanger;

  const CPButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.height = 52,
    this.width,
    this.backgroundColor = AppColors.primary,
    this.foregroundColor = Colors.white,
    this.isOutlined = false,
    this.isDanger = false,
  });

  factory CPButton.primary({
    required String label,
    VoidCallback? onPressed,
    bool isLoading = false,
    IconData? icon,
  }) =>
      CPButton(
        label: label,
        onPressed: onPressed,
        isLoading: isLoading,
        icon: icon,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      );

  factory CPButton.secondary({
    required String label,
    VoidCallback? onPressed,
    IconData? icon,
  }) =>
      CPButton(
        label: label,
        onPressed: onPressed,
        icon: icon,
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.primary,
        isOutlined: true,
      );

  factory CPButton.gold({
    required String label,
    VoidCallback? onPressed,
    bool isLoading = false,
    IconData? icon,
  }) =>
      CPButton(
        label: label,
        onPressed: onPressed,
        isLoading: isLoading,
        icon: icon,
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
      );

  factory CPButton.danger({
    required String label,
    VoidCallback? onPressed,
  }) =>
      CPButton(
        label: label,
        onPressed: onPressed,
        backgroundColor: AppColors.error,
        foregroundColor: Colors.white,
        isDanger: true,
      );

  @override
  Widget build(BuildContext context) {
    final child = isLoading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
            ),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: 8),
              ],
              Text(label),
            ],
          );

    if (isOutlined) {
      return SizedBox(
        height: height,
        width: width ?? double.infinity,
        child: OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          child: child,
        ),
      );
    }

    return SizedBox(
      height: height,
      width: width ?? double.infinity,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
        ),
        child: child,
      ),
    );
  }
}

// ────── CP TEXT FIELD ──────
class CPTextField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData? prefixIcon;
  final IconData? suffixIcon;
  final bool obscureText;
  final TextInputType keyboardType;
  final int maxLines;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  const CPTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint = '',
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.validator,
    this.onChanged,
    this.enabled = true,
  });

  @override
  State<CPTextField> createState() => _CPTextFieldState();
}

class _CPTextFieldState extends State<CPTextField> {
  late bool _obscure;

  @override
  void initState() {
    super.initState();
    _obscure = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      keyboardType: widget.keyboardType,
      maxLines: _obscure ? 1 : widget.maxLines,
      validator: widget.validator,
      onChanged: widget.onChanged,
      enabled: widget.enabled,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        prefixIcon: widget.prefixIcon != null ? Icon(widget.prefixIcon) : null,
        suffixIcon: widget.obscureText
            ? IconButton(
                icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _obscure = !_obscure),
              )
            : (widget.suffixIcon != null ? Icon(widget.suffixIcon) : null),
      ),
    );
  }
}

// ────── EMPTY STATE ──────
class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle = '',
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: AppColors.primary),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            if (subtitle.isNotEmpty)
            Text(
              subtitle,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              CPButton.secondary(label: actionLabel!, onPressed: onAction),
            ],
          ],
        ),
      ),
    );
  }
}

// ────── SHIMMER LOADER ──────
class ShimmerLoader extends StatelessWidget {
  final double width;
  final double height;
  final BorderRadius borderRadius;

  const ShimmerLoader({
    super.key,
    this.width = double.infinity,
    this.height = 100,
    BorderRadius? borderRadius,
  }) : borderRadius =
            borderRadius ?? const BorderRadius.all(Radius.circular(12));

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.divider,
        borderRadius: borderRadius,
      ),
    );
  }
}

// ────── AVATAR WIDGET ──────
class AvatarWidget extends StatelessWidget {
  final String name;
  final String color;
  final double size;
  final bool showOnline;

  const AvatarWidget({
    super.key,
    required this.name,
    required this.color,
    this.size = 40,
    this.showOnline = false,
  });

  String _getInitials() {
    if (name.isEmpty) return '?';
    final parts = name.trim().split(' ');
    if (parts.length >= 2 && parts[1].isNotEmpty) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CircleAvatar(
          radius: size / 2,
          backgroundColor:
              Color(int.parse('0xFF${color.replaceFirst('#', '')}')),
          child: Text(
            _getInitials(),
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: size * 0.4,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (showOnline)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.3,
              height: size * 0.3,
              decoration: BoxDecoration(
                color: AppColors.success,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

// ────── STATUS BADGE ──────
class StatusBadge extends StatelessWidget {
  final String status;
  final bool small;

  const StatusBadge({
    super.key,
    required this.status,
    this.small = false,
  });

  Map<String, Map<String, dynamic>> _getStatusStyle() {
    return {
      'active':    {'color': AppColors.success, 'label': 'Active'},
      'paused':    {'color': AppColors.warning, 'label': 'Paused'},
      'completed': {'color': AppColors.info,    'label': 'Completed'},
      'pending':   {'color': AppColors.warning, 'label': 'Pending'},
      'approved':  {'color': AppColors.success, 'label': 'Approved'},
      'rejected':  {'color': AppColors.error,   'label': 'Rejected'},
      'paid':      {'color': AppColors.success, 'label': 'Paid'},
      'due':       {'color': AppColors.warning, 'label': 'Due'},
      'overdue':   {'color': AppColors.error,   'label': 'Overdue'},
      'live':      {'color': AppColors.error,   'label': 'LIVE'},
      'held':      {'color': AppColors.primary, 'label': 'Held'},
      'released':  {'color': AppColors.success, 'label': 'Released'},
      'refunded':  {'color': AppColors.warning, 'label': 'Refunded'},
      'removed':   {'color': AppColors.error,   'label': 'Removed'},
      'open':      {'color': AppColors.info,    'label': 'Open'},
      'closed':    {'color': AppColors.textSecondary, 'label': 'Closed'},
    };
  }

  @override
  Widget build(BuildContext context) {
    final style = _getStatusStyle()[status] ?? _getStatusStyle()['pending']!;
    final size = small ? 11.0 : 13.0;

    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: small ? 8 : 12, vertical: small ? 4 : 6),
      decoration: BoxDecoration(
        color: (style['color'] as Color).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        style['label'] as String,
        style: GoogleFonts.poppins(
          fontSize: size,
          fontWeight: FontWeight.w600,
          color: style['color'] as Color,
        ),
      ),
    );
  }
}

// ────── CONFIRMATION DIALOG ──────
Future<bool> showConfirmationDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool isDestructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            confirmLabel,
            style: TextStyle(
              color: isDestructive ? AppColors.error : AppColors.primary,
            ),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}
