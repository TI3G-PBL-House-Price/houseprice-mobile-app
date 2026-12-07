import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Definisi konstanta font & TextStyle aplikasi HousePrice.
/// Mengacu pada dokumen design-system.md § 2. Tipografi (Plus Jakarta Sans).
class AppFonts {
  AppFonts._();

  /// Nama family font resmi aplikasi
  static const String fontFamily = 'Plus Jakarta Sans';

  /// Display Nominal – 30sp / ExtraBold (w800) dengan tabular figures.
  /// Warna mengikuti Theme onSurface secara default agar kompatibel dengan Dark Mode.
  static TextStyle displayNominal = GoogleFonts.plusJakartaSans(
    fontSize: 30,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// Headline Bold – 22sp / Bold (w700)
  static TextStyle headlineBold = GoogleFonts.plusJakartaSans(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );

  /// Section Header – 16sp / Bold (w700)
  static TextStyle sectionHeader = GoogleFonts.plusJakartaSans(
    fontSize: 16,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.1,
  );

  /// Input Content – 15sp / SemiBold (w600)
  static TextStyle inputContent = GoogleFonts.plusJakartaSans(
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  /// Body Regular – 14sp / Regular (w400)
  static TextStyle bodyRegular = GoogleFonts.plusJakartaSans(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Body Small – 13sp / Regular (w400)
  static TextStyle bodySmall = GoogleFonts.plusJakartaSans(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// Caption & Units – 12sp / Medium (w500)
  static TextStyle caption = GoogleFonts.plusJakartaSans(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textHint,
  );

  /// Caption kecil – 11sp / Medium (w500)
  static TextStyle captionSmall = GoogleFonts.plusJakartaSans(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: AppColors.textHint,
  );
}
