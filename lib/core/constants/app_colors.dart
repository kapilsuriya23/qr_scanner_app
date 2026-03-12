import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary palette
  static const Color primary = Color(0xFF00E5FF);
  static const Color primaryDark = Color(0xFF0097A7);
  static const Color accent = Color(0xFF69F0AE);

  // Background
  static const Color background = Color(0xFF0A0E1A);
  static const Color surface = Color(0xFF131929);
  static const Color cardBackground = Color(0xFF1C2438);

  // Scanner overlay
  static const Color scannerBorder = Color(0xFF00E5FF);
  static const Color scannerCorner = Color(0xFF69F0AE);
  static const Color scannerLine = Color(0xFF00E5FF);
  static const Color overlayDark = Color(0xCC000000);

  // Text
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF8892A4);
  static const Color textAccent = Color(0xFF00E5FF);

  // Status
  static const Color success = Color(0xFF69F0AE);
  static const Color error = Color(0xFFFF5252);
  static const Color warning = Color(0xFFFFD740);

  // Button
  static const Color buttonPrimary = Color(0xFF00E5FF);
  static const Color buttonDisabled = Color(0xFF2A3347);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF00E5FF), Color(0xFF69F0AE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFF0A0E1A), Color(0xFF131929)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
