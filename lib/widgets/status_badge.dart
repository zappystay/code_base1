import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/constants/app_constants.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final bool isPayment;

  const StatusBadge({super.key, required this.status, this.isPayment = false});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final config = _getConfig(isDark);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: config['bg'] as Color,
        borderRadius: BorderRadius.circular(20),
        border: isDark
            ? Border.all(
                color: (config['text'] as Color).withValues(alpha: 0.3),
                width: 0.5,
              )
            : null,
      ),
      child: Text(
        config['label'] as String,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: config['text'] as Color,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Map<String, dynamic> _getConfig(bool isDark) {
    if (isPayment) {
      switch (status.toLowerCase()) {
        case 'paid':
          return {
            'label': 'Paid',
            'bg': isDark ? const Color(0xFF0D2E1F) : const Color(0xFFD1FAE5),
            'text': isDark ? const Color(0xFF34D399) : const Color(0xFF065F46),
          };
        case 'pending':
          return {
            'label': 'Pending',
            'bg': isDark ? const Color(0xFF2A1F0A) : const Color(0xFFFEF3C7),
            'text': isDark ? const Color(0xFFFBBF24) : const Color(0xFF92400E),
          };
        default:
          return {
            'label': status,
            'bg': isDark ? AppTheme.cardDark : const Color(0xFFF3F4F6),
            'text': isDark
                ? AppTheme.textMediumEmphasisDark
                : AppConstants.textSecondary,
          };
      }
    }
    switch (status.toLowerCase()) {
      case 'ordered':
        return {
          'label': 'Ordered',
          'bg': isDark ? const Color(0xFF0D1A3A) : const Color(0xFFEFF6FF),
          'text': isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8),
        };
      case 'in_progress':
        return {
          'label': 'In Progress',
          'bg': isDark ? const Color(0xFF2A1F0A) : const Color(0xFFFEF3C7),
          'text': isDark ? const Color(0xFFFBBF24) : const Color(0xFF92400E),
        };
      case 'delivered':
        return {
          'label': 'Delivered',
          'bg': isDark ? const Color(0xFF0D2E1F) : const Color(0xFFD1FAE5),
          'text': isDark ? const Color(0xFF34D399) : const Color(0xFF065F46),
        };
      case 'cancelled':
        return {
          'label': 'Cancelled',
          'bg': isDark ? const Color(0xFF2E0D0D) : const Color(0xFFFEE2E2),
          'text': isDark ? const Color(0xFFF87171) : const Color(0xFF991B1B),
        };
      default:
        return {
          'label': status,
          'bg': isDark ? AppTheme.cardDark : const Color(0xFFF3F4F6),
          'text': isDark
              ? AppTheme.textMediumEmphasisDark
              : AppConstants.textSecondary,
        };
    }
  }
}
