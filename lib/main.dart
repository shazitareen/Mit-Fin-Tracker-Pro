import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/transaction.dart';
import 'models/financial_goal.dart';
import 'models/budget.dart';
import 'models/category.dart';
import 'models/bill.dart';
import 'models/net_worth_entry.dart';
import 'providers/transaction_provider.dart';
import 'providers/bill_provider.dart';
import 'providers/net_worth_provider.dart';
import 'providers/app_settings_provider.dart';
import 'providers/navigation_provider.dart';
import 'screens/main_screen.dart';
import 'utils/constants.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  Hive.registerAdapter(TransactionAdapter());
  Hive.registerAdapter(FinancialGoalAdapter());
  Hive.registerAdapter(BudgetAdapter());
  Hive.registerAdapter(AppCategoryAdapter());
  Hive.registerAdapter(BillAdapter());
  Hive.registerAdapter(NetWorthEntryAdapter());

  await Hive.openBox<Transaction>('transactions');
  await Hive.openBox<FinancialGoal>('goals');
  await Hive.openBox<Budget>('budgets');
  await Hive.openBox<AppCategory>('categories');
  await Hive.openBox<Bill>('bills');
  await Hive.openBox<NetWorthEntry>('net_worth');

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppSettingsProvider()),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(create: (_) => TransactionProvider()..load()),
        ChangeNotifierProvider(create: (_) => BillProvider()..load()),
        ChangeNotifierProvider(create: (_) => NetWorthProvider()..load()),
      ],
      child: const FinanceApp(),
    ),
  );
}

class FinanceApp extends StatelessWidget {
  const FinanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppSettingsProvider>(
      builder: (_, settings, __) => MaterialApp(
        title: 'Finance Tracker',
        debugShowCheckedModeBanner: false,
        themeMode: settings.isDark ? ThemeMode.dark : ThemeMode.light,
        theme: _buildTheme(false, settings),
        darkTheme: _buildTheme(true, settings),
        home: const MainScreen(),
      ),
    );
  }

  ThemeData _buildTheme(bool dark, AppSettingsProvider settings) {
    final bg = dark ? AppThemeColors.bgDark : AppThemeColors.bgLight;
    final surface = dark ? AppThemeColors.surfaceDark : AppThemeColors.surfaceLight;
    final primary = settings.accentColor;
    final accent = dark ? AppThemeColors.accentDark : AppThemeColors.accentLight;
    final danger = dark ? AppThemeColors.dangerDark : AppThemeColors.dangerLight;
    final surface2 = dark ? AppThemeColors.surface2Dark : AppThemeColors.surface2Light;

    return ThemeData(
      brightness: dark ? Brightness.dark : Brightness.light,
      primaryColor: primary,
      scaffoldBackgroundColor: bg,
      colorScheme: dark
        ? ColorScheme.dark(primary: primary, secondary: accent, surface: surface, error: danger)
        : ColorScheme.light(primary: primary, secondary: accent, surface: surface, error: danger),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: (dark ? Colors.white : Colors.black).withValues(alpha: 0.08)),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: dark ? AppThemeColors.textPrimaryDark : AppThemeColors.textPrimaryLight,
        surfaceTintColor: Colors.transparent,
        elevation: 0, centerTitle: false,
        iconTheme: IconThemeData(color: dark ? AppThemeColors.textPrimaryDark : AppThemeColors.textPrimaryLight),
        titleTextStyle: TextStyle(
          color: dark ? AppThemeColors.textPrimaryDark : AppThemeColors.textPrimaryLight,
          fontSize: 20, fontWeight: FontWeight.w800),
      ),
      textTheme: TextTheme(
        bodyLarge:  TextStyle(color: dark ? AppThemeColors.textPrimaryDark   : AppThemeColors.textPrimaryLight),
        bodyMedium: TextStyle(color: dark ? AppThemeColors.textPrimaryDark   : AppThemeColors.textPrimaryLight),
        bodySmall:  TextStyle(color: dark ? AppThemeColors.textSecondaryDark : AppThemeColors.textSecondaryLight),
        labelSmall: TextStyle(color: dark ? AppThemeColors.textSecondaryDark : AppThemeColors.textSecondaryLight),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: bg,
        elevation: 0,
        selectedItemColor: primary,
        unselectedItemColor: dark ? AppThemeColors.textSecondaryDark : AppThemeColors.textSecondaryLight,
        showSelectedLabels: true, showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
      ),
      dividerColor: (dark ? Colors.white : Colors.black).withValues(alpha: 0.08),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: surface2,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary, foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          minimumSize: const Size.fromHeight(48),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
