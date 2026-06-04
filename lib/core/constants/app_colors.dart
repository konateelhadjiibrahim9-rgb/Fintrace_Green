import 'package:flutter/material.dart';

class AppColors {
  // =============================================
  // IDENTITÉ CÔTE D'IVOIRE — Vert / Orange / Blanc
  // =============================================

  // Primary — Vert (écologie, finance durable, confiance)
  static const Color primaryColor = Color(0xFF00875A);
  static const Color primaryLight = Color(0xFF23A26D);
  static const Color primaryDark = Color(0xFF006B47);
  static const Color primarySurface = Color(0xFFE8F5EE);
  static const Color primarySurfaceLight = Color(0xFFF0FAF4);

  // Secondary — Orange Côte d'Ivoire (énergie, action, chaleur)
  static const Color secondaryColor = Color(0xFFEF7D1A);
  static const Color secondaryLight = Color(0xFFF5A623);
  static const Color secondaryDark = Color(0xFFD4690E);
  static const Color secondarySurface = Color(0xFFFFF3E0);

  // Accent — Or (premium, prestige)
  static const Color accentColor = Color(0xFFD4A017);
  static const Color accentLight = Color(0xFFE8C34A);
  static const Color accentDark = Color(0xFFB8860B);

  // Neutral Colors
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF111827);
  static const Color grey50 = Color(0xFFF9FAFB);
  static const Color grey100 = Color(0xFFF3F4F6);
  static const Color grey200 = Color(0xFFE5E7EB);
  static const Color grey300 = Color(0xFFD1D5DB);
  static const Color grey400 = Color(0xFF9CA3AF);
  static const Color grey500 = Color(0xFF6B7280);
  static const Color grey600 = Color(0xFF4B5563);
  static const Color grey700 = Color(0xFF374151);
  static const Color grey800 = Color(0xFF1F2937);
  static const Color grey900 = Color(0xFF111827);

  // Dark Mode Surfaces
  static const Color darkSurface = Color(0xFF1A1A2E);
  static const Color darkCard = Color(0xFF222240);
  static const Color darkElevated = Color(0xFF2A2A4A);

  // Status Colors
  static const Color successColor = Color(0xFF10B981);
  static const Color warningColor = Color(0xFFF59E0B);
  static const Color errorColor = Color(0xFFEF4444);
  static const Color infoColor = Color(0xFF0EA5E9);

  // Transparent
  static const Color transparent = Colors.transparent;

  // =============================================
  // GRADIENTS PRÉDÉFINIS
  // =============================================

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF00875A), Color(0xFF006B47)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF00875A), Color(0xFF004D34), Color(0xFF003826)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient orangeGradient = LinearGradient(
    colors: [Color(0xFFEF7D1A), Color(0xFFD4690E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient warmGradient = LinearGradient(
    colors: [Color(0xFF00875A), Color(0xFFEF7D1A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF1A1A2E), Color(0xFF222240)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
