import 'package:flutter/material.dart';

class AppConstants {
  // Colors — Netflix-inspired dark palette
  static const Color primaryColor = Color(0xFFE50914);
  static const Color secondaryColor = Color(0xFFE5A00D);
  static const Color backgroundColor = Color(0xFF0A0A0A);
  static const Color surfaceColor = Color(0xFF141414);
  static const Color errorColor = Color(0xFFFF6B6B);
  static const Color successColor = Color(0xFF4ADE80);
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF999999);
  static const Color borderColor = Color(0xFF2A2A2A);
  static const Color goldLight = Color(0xFF2A2010);

  // Spacing
  static const double paddingXS = 4.0;
  static const double paddingSM = 8.0;
  static const double paddingMD = 16.0;
  static const double paddingLG = 24.0;
  static const double paddingXL = 32.0;

  // Border radius
  static const double radiusSM = 8.0;
  static const double radiusMD = 12.0;
  static const double radiusLG = 16.0;
  static const double radiusXL = 20.0;
  static const double radiusXXL = 24.0;

  // App info
  static const String appName = 'Zappy Stay';
  static const String appTagline = 'Luxury at your fingertips';

  // Demo user ID (for orders/invoices when no auth)
  static const String demoUserId = '00000000-0000-0000-0000-000000000001';
  static const String demoStayId = '00000000-0000-0000-0000-000000000002';
  static const String demoRoomId = '00000000-0000-0000-0000-000000000003';
}
