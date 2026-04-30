import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_settings_provider.dart';

class AppThemeColors {
  // Light Mode
  static const Color primaryLight    = Color(0xFF0F172A);
  static const Color bgLight         = Color(0xFFFFFFFF);
  static const Color surfaceLight    = Color(0xFFF9FAFB);
  static const Color surface2Light   = Color(0xFFE5E7EB);
  static const Color successLight    = Color(0xFF1F6F54);
  static const Color dangerLight     = Color(0xFFEF4444);
  static const Color warningLight    = Color(0xFFF59E0B);
  static const Color accentLight     = Color(0xFF14B8A6);
  static const Color textPrimaryLight   = Color(0xFF111827);  // Near-Black
  static const Color textSecondaryLight = Color(0xFF4B5563);  // Darker Slate Gray for better contrast
  static const Color remainingBgLight   = Color(0xFFEFF6FF);  // soft blue tint
  static const Color balanceBgLight     = Color(0xFFF5F3FF);  // soft violet tint
  static const Color balanceTextLight   = Color(0xFF7C3AED);  // violet

  // Dark Mode
  static const Color primaryDark    = Color(0xFF3B82F6);
  static const Color bgDark         = Color(0xFF121212);
  static const Color surfaceDark    = Color(0xFF1E1E1E);
  static const Color surface2Dark   = Color(0xFF2C2C2E);
  static const Color successDark    = Color(0xFF34D399);
  static const Color dangerDark     = Color(0xFFF87171);
  static const Color warningDark    = Color(0xFFFBBF24);
  static const Color accentDark     = Color(0xFF14B8A6);
  static const Color textPrimaryDark   = Color(0xFFF9FAFB);  // Off-White
  static const Color textSecondaryDark = Color(0xFF9CA3AF);  // Slate Gray
  static const Color remainingBgDark   = Color(0xFF1A2B4A);  // deep navy card
  static const Color balanceBgDark     = Color(0xFF2A1A4A);  // deep violet card
  static const Color balanceTextDark   = Color(0xFFBF5AF2);  // purple
}

extension AppColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  Color get kPrimary       => Theme.of(this).primaryColor;
  Color get kAccent        => isDark ? AppThemeColors.accentDark     : AppThemeColors.accentLight;
  Color get kBg            => isDark ? AppThemeColors.bgDark         : AppThemeColors.bgLight;
  Color get kSurface       => isDark ? AppThemeColors.surfaceDark    : AppThemeColors.surfaceLight;
  Color get kSurface2      => isDark ? AppThemeColors.surface2Dark   : AppThemeColors.surface2Light;
  Color get kSuccess       => isDark ? AppThemeColors.successDark    : AppThemeColors.successLight;
  Color get kDanger        => isDark ? AppThemeColors.dangerDark     : AppThemeColors.dangerLight;
  Color get kWarning       => isDark ? AppThemeColors.warningDark    : AppThemeColors.warningLight;

  // Text hierarchy
  Color get kTextPrimary   => isDark ? AppThemeColors.textPrimaryDark   : AppThemeColors.textPrimaryLight;
  Color get kTextSecondary => isDark ? AppThemeColors.textSecondaryDark : AppThemeColors.textSecondaryLight;

  // Income / Expense semantic
  Color get kIncome      => isDark ? AppThemeColors.successDark.withValues(alpha: 0.15) : AppThemeColors.successLight.withValues(alpha: 0.15);
  Color get kIncomeText  => isDark ? AppThemeColors.successDark : AppThemeColors.successLight;
  Color get kExpenseBg   => isDark ? AppThemeColors.dangerDark.withValues(alpha: 0.15)  : AppThemeColors.dangerLight.withValues(alpha: 0.15);
  Color get kExpenseText => isDark ? AppThemeColors.dangerDark  : AppThemeColors.dangerLight;

  // Overview card backgrounds (Remaining / Total Balance)
  Color get kRemainingBg   => isDark ? AppThemeColors.remainingBgDark : AppThemeColors.remainingBgLight;
  Color get kBalanceBg     => isDark ? AppThemeColors.balanceBgDark   : AppThemeColors.balanceBgLight;
  Color get kBalanceText   => isDark ? AppThemeColors.balanceTextDark  : AppThemeColors.balanceTextLight;

  // Dynamic Currency
  String get currency => Provider.of<AppSettingsProvider>(this).currency;

  String formatPrice(double amount, {bool showFull = false}) {
    final c = currency;
    if (showFull) return '$c${amount.toStringAsFixed(2)}';
    if (amount >= 10000000) return '$c${(amount / 10000000).toStringAsFixed(1)}Cr';
    if (amount >= 100000) return '$c${(amount / 100000).toStringAsFixed(1)}L';
    if (amount >= 1000) return '$c${(amount / 1000).toStringAsFixed(1)}K';
    return '$c${amount.toStringAsFixed(0)}';
  }
}

// Text styles — colours resolved at render time via context
const TextStyle kH1    = TextStyle(fontSize: 24, fontWeight: FontWeight.w700);
const TextStyle kH2    = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);
const TextStyle kH3    = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);
const TextStyle kBody  = TextStyle(fontSize: 15, fontWeight: FontWeight.w400);
const TextStyle kSmall = TextStyle(fontSize: 13, fontWeight: FontWeight.w400);
// kMuted intentionally keeps Colors.grey for compatibility; use context.kTextSecondary for full theme-awareness
const TextStyle kMuted = TextStyle(fontSize: 13, color: Color(0xFF4B5563));

String gCurrencySymbol = 'Rs';

String formatRs(double amount, [String? currency]) {
  final c = currency ?? gCurrencySymbol;
  if (amount >= 100000) return '$c${(amount / 100000).toStringAsFixed(1)}L';
  if (amount >= 1000) return '$c${(amount / 1000).toStringAsFixed(1)}K';
  return '$c${amount.toStringAsFixed(0)}';
}

String formatRsFull(double amount, [String? currency]) => '${currency ?? gCurrencySymbol}${amount.toStringAsFixed(2)}';

// ── Category Color Palette ──────────────────────────────────
const List<Color> kCategoryPalette = [
  Color(0xFF3B82F6), Color(0xFFEF4444), Color(0xFF10B981), Color(0xFFF59E0B),
  Color(0xFF6366F1), Color(0xFFEC4899), Color(0xFF8B5CF6), Color(0xFF14B8A6),
  Color(0xFFF97316), Color(0xFF06B6D4), Color(0xFF84CC16), Color(0xFFFFB01F),
  Color(0xFF7C3AED), Color(0xFFD946EF), Color(0xFF0EA5E9), Color(0xFF22C55E),
  Color(0xFFF43F5E), Color(0xFF475569), Color(0xFF9333EA), Color(0xFF2DD4BF),
  Color(0xFFEAB308), Color(0xFFFB7185), Color(0xFF818CF8), Color(0xFF38BDF8),
  Color(0xFF4ADE80), Color(0xFFFB923C), Color(0xFFC084FC), Color(0xFFF472B6),
];

Color getCategoryColor(String name, {int? index, Color? override}) {
  if (override != null) return override;
  if (name.isEmpty) return Colors.grey;
  if (index != null) return kCategoryPalette[index % kCategoryPalette.length];
  
  int hash = 0;
  for (int i = 0; i < name.length; i++) {
    hash = name.codeUnitAt(i) + ((hash << 5) - hash);
  }
  return kCategoryPalette[hash.abs() % kCategoryPalette.length];
}
