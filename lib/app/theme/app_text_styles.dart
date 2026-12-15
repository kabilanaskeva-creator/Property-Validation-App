import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'app_colors.dart';
import 'app_theme.dart';

/// Professional Enterprise Typography System for YA Valuation & Reports
class AppTextStyles {
  static const String _fontFamily = AppTheme.defaultFontFamily;

  // App Bar & Header
  static TextStyle get headerTitle => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 18.sp,
        fontWeight: FontWeight.w800,
        color: Colors.white,
        letterSpacing: -0.3,
      );

  static TextStyle get headerSubtitle => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 12.5.sp,
        fontWeight: FontWeight.w500,
        color: const Color(0xD9FFFFFF),
        letterSpacing: 0.1,
      );

  // Greetings & Welcome Section
  static TextStyle get greeting => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 14.sp,
        fontWeight: FontWeight.w500,
        color: AppColors.textMuted,
        letterSpacing: 0.1,
      );

  static TextStyle get userName => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 26.sp,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
        letterSpacing: -0.6,
      );

  // Section Headers
  static TextStyle get sectionTitle => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 18.sp,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        letterSpacing: -0.3,
      );

  static TextStyle get screenTitle => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 22.sp,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
        letterSpacing: -0.4,
      );

  // Card Content
  static TextStyle get cardTitle => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 16.sp,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        letterSpacing: -0.2,
      );

  static TextStyle get propertyName => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 15.sp,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        letterSpacing: -0.2,
      );

  static TextStyle get bodyRegular => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 14.sp,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 1.4,
      );

  static TextStyle get metaText => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 12.5.sp,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      );

  static TextStyle get badgeText => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 11.5.sp,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      );

  // Dashboard Metrics & Statistics
  static TextStyle get countNumber => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 28.sp,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        height: 1.1,
      );

  static TextStyle get countLabel => TextStyle(
        fontFamily: _fontFamily,
        fontSize: 13.sp,
        fontWeight: FontWeight.w600,
        color: AppColors.textMuted,
        letterSpacing: 0.1,
      );
}
