import 'package:flutter/material.dart';

/// Fixed developer rights and official Zero_One Company identity constants.
class AppIdentity {
  AppIdentity._();

  static const String appNameAr = 'أنيسي';
  static const String appNameEn = 'Aneesi';
  static const String appVersion = '1.0.0';

  static const String companyName = 'Zero_One Company';
  static const String companyTagline = 'Software & AI Solutions';
  static const String companyLogoAsset = 'assets/images/zero_one_logo.png';
  static String copyrightNotice([int? year]) =>
      '© ${year ?? DateTime.now().year} $companyName';

  static const String whatsappUrl = 'https://wa.me/967775652282';
  static const String telegramUrl = 'https://t.me/zero_one_loai';
  static const String instagramUrl = 'https://www.instagram.com/zero_one_loai/';
  static const String emailAddress = 'loaymoad1212@gmail.com';
  static const String emailUrl = 'mailto:loaymoad1212@gmail.com';
}

enum ReaderSurfaceTheme {
  light,
  sepia,
  dark,
}

class AppColors {
  AppColors._();

  // Light Palette (Studio Editorial Parchment & Deep Emerald)
  static const Color lightBg = Color(0xFFF7F5F0);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFEFECE4);
  static const Color lightBorder = Color(0xFFE5E0D5);
  static const Color lightPrimary = Color(0xFF1B5E46);
  static const Color lightPrimarySoft = Color(0xFFE8F1ED);
  static const Color lightAccent = Color(0xFFA67C37);
  static const Color lightTextPrimary = Color(0xFF1C2420);
  static const Color lightTextSecondary = Color(0xFF5B6560);

  // Dark Palette (Deep Calm Obsidian & Soft Sage)
  static const Color darkBg = Color(0xFF101412);
  static const Color darkSurface = Color(0xFF171D1A);
  static const Color darkSurfaceMuted = Color(0xFF1F2723);
  static const Color darkBorder = Color(0xFF26302B);
  static const Color darkPrimary = Color(0xFF4CA885);
  static const Color darkPrimarySoft = Color(0xFF1B2E26);
  static const Color darkAccent = Color(0xFFC9A45C);
  static const Color darkTextPrimary = Color(0xFFECEFEA);
  static const Color darkTextSecondary = Color(0xFF9CA6A0);

  // Sepia Reading Palette
  static const Color sepiaBg = Color(0xFFF3EAD6);
  static const Color sepiaSurface = Color(0xFFFAF3E3);
  static const Color sepiaBorder = Color(0xFFE2D5B8);
  static const Color sepiaText = Color(0xFF2B2318);
  static const Color sepiaAccent = Color(0xFF8A6228);

  // Semantic Colors
  static const Color success = Color(0xFF2E7D5B);
  static const Color warning = Color(0xFFB7791F);
  static const Color error = Color(0xFFB83A3A);
}
