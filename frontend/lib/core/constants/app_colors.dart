import 'package:flutter/material.dart';

class AppColors {
  // Brand colors (DCD Theme)
  static const Color primary = Color(0xFF1E293B); // #1E293B Dark Slate Navy
  static const Color primaryDark = Color(0xFF0F172A); // #0F172A Deep Slate
  static const Color primaryLight = Color(0xFF334155); // #334155 Slate
  static const Color accent = Color(0xFFF97316); // #F97316 Vibrant Orange Accent
  static const Color accentLight = Color(0xFFFFEDD5); // Soft Orange Light
  static const Color tertiary = Color(0xFF64748B); // #64748B Slate Gray

  // Background and surfaces
  static const Color background = Color(0xFFF1F5F9); // #F1F5F9 Clean Light Slate
  static const Color surface = Color(0xFFFFFFFF); // #FFFFFF Pure White
  static const Color surfaceElevated = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF8FAFC);

  // Text
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textOnPrimary = Colors.white;

  // Status & semantic colors
  static const Color success = Color(0xFF10B981); // Emerald Green
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFF59E0B); // Amber
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFEF4444); // Red
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color danger = error;
  static const Color dangerLight = errorLight;
  static const Color info = Color(0xFF0284C7); // Sky
  static const Color infoLight = Color(0xFFE0F2FE);

  // Borders & Dividers
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderLight = Color(0xFFF1F5F9);
  static const Color borderDark = Color(0xFFCBD5E1);

  // Badges & accents
  static const Color dcd01Badge = Color(0xFF2563EB); // Blue for Highway branch
  static const Color dcd02Badge = Color(0xFF7C3AED); // Purple for Ganj Bazaar branch
  static const Color allBranchesBadge = Color(0xFF0D9488); // Teal
}
