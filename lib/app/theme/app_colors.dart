import 'package:flutter/material.dart';

/// Premium Enterprise Color Palette for ValuPro Field
class AppColors {
  // Brand & Corporate Identity
  static const Color primary = Color(0xFF1E40AF); // Deep Corporate Navy-Blue
  static const Color primaryDark = Color(0xFF1E3A8A);
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color accent = Color(0xFF2563EB);
  static const Color accentIndigo = Color(0xFF4F46E5);

  // Backgrounds & Surfaces (Light Theme)
  static const Color scaffoldBackground = Color(0xFFF8FAFC); // Slate 50
  static const Color cardBackground = Colors.white;
  static const Color surface = Colors.white;
  static const Color surfaceMuted = Color(0xFFF1F5F9); // Slate 100

  // Backgrounds & Surfaces (Dark Theme)
  static const Color darkScaffold = Color(0xFF0F172A); // Slate 900
  static const Color darkCard = Color(0xFF1E293B); // Slate 800
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkSurfaceMuted = Color(0xFF334155); // Slate 700

  // Status & Metric Colors: 5 Core Stages
  // 1. New (Blue)
  static const Color newBlue = Color(0xFF2563EB);
  static const Color newBlueBg = Color(0xFFEFF6FF);
  static const Color newBlueBorder = Color(0xFFBFDBFE);

  // 2. Accepted (Teal)
  static const Color acceptedTeal = Color(0xFF0D9488);
  static const Color acceptedTealBg = Color(0xFFF0FDFA);
  static const Color acceptedTealBorder = Color(0xFF99F6E4);

  // 3. In Progress (Orange)
  static const Color inProgressOrange = Color(0xFFEA580C);
  static const Color inProgressOrangeBg = Color(0xFFFFF7ED);
  static const Color inProgressOrangeBorder = Color(0xFFFED7AA);

  // 4. Rework (Red)
  static const Color reworkRed = Color(0xFFDC2626);
  static const Color reworkRedBg = Color(0xFFFEF2F2);
  static const Color reworkRedBorder = Color(0xFFFECACA);

  // 5. Completed (Green)
  static const Color completedGreen = Color(0xFF16A34A);
  static const Color completedGreenBg = Color(0xFFF0FDF4);
  static const Color completedGreenBorder = Color(0xFFBBF7D0);

  // Overdue Indicator
  static const Color overdueRed = Color(0xFFDC2626);
  static const Color overdueRedBg = Color(0xFFFEE2E2);
  static const Color overdueRedBorder = Color(0xFFFCA5A5);

  // Neutral / Typography Colors (Slate Scale)
  static const Color textPrimary = Color(0xFF0F172A); // Slate 900
  static const Color textSecondary = Color(0xFF475569); // Slate 600
  static const Color textMuted = Color(0xFF64748B); // Slate 500
  static const Color textLight = Color(0xFF94A3B8); // Slate 400
  static const Color divider = Color(0xFFE2E8F0); // Slate 200
  static const Color border = Color(0xFFE2E8F0);

  // Dark Theme Typography & Borders
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextMuted = Color(0xFF94A3B8);
  static const Color darkBorder = Color(0xFF334155);

  // Bottom Navigation & Tabs
  static const Color bottomNavSelected = Color(0xFF1E40AF);
  static const Color bottomNavUnselected = Color(0xFF64748B);

  // Shadows
  static const List<BoxShadow> subtleCardShadow = [
    BoxShadow(
      color: Color.fromRGBO(15, 23, 42, 0.04),
      blurRadius: 10,
      offset: Offset(0, 4),
    ),
    BoxShadow(
      color: Color.fromRGBO(15, 23, 42, 0.02),
      blurRadius: 4,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> hoverCardShadow = [
    BoxShadow(
      color: Color.fromRGBO(30, 64, 175, 0.08),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];
}
