import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/navigation_provider.dart';
import 'home_screen.dart';
import 'activity_screen.dart';
import 'reports_screen.dart';
import 'planning_screen.dart';
import 'settings_screen.dart';
import '../utils/constants.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late Image _logoImage;

  @override
  void initState() {
    super.initState();
    _logoImage = Image.asset('assets/images/app_logo.png', 
      width: 32, height: 32, fit: BoxFit.cover, gaplessPlayback: true);
  }

  final List<Widget> _screens = const [
    HomeScreen(), 
    ActivityScreen(), 
    ReportsScreen(), 
    PlanningScreen(),
    SettingsScreen(),
  ];

  final _labels = ['Home', 'Activity', 'Reports', 'Planning', 'Settings'];
  final _icons = [
    Icons.home, 
    Icons.history, 
    Icons.analytics, 
    Icons.grid_view,
    Icons.settings,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: context.kBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leadingWidth: 56,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Center(
            child: CircleAvatar(
              radius: 16,
              backgroundColor: context.kPrimary.withValues(alpha: 0.1),
              child: ClipOval(child: _logoImage),
            ),
          ),
        ),
        title: Consumer<NavigationProvider>(
          builder: (_, nav, __) => Text(_labels[nav.mainIndex], 
            style: TextStyle(color: context.kTextPrimary, fontWeight: FontWeight.w800)),
        ),
        actions: const [
          SizedBox(width: 8),
        ],
      ),
      body: Consumer<NavigationProvider>(
        builder: (_, nav, __) => IndexedStack(index: nav.mainIndex, children: _screens),
      ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: context.kTextPrimary);
            }
            return TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: context.kTextSecondary);
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return IconThemeData(color: context.kTextPrimary, size: 22);
            }
            return IconThemeData(color: context.kTextSecondary, size: 22);
          }),
        ),
        child: Consumer<NavigationProvider>(
          builder: (_, nav, __) => NavigationBar(
            selectedIndex: nav.mainIndex,
            onDestinationSelected: (i) => nav.setMainIndex(i),
            backgroundColor: context.kBg,
            elevation: 0,
            height: 64,
            indicatorColor: context.kPrimary.withValues(alpha: 0.15),
            destinations: List.generate(_labels.length, (i) => NavigationDestination(
              icon: Icon(_icons[i]), label: _labels[i])),
          ),
        ),
      ),
    );
  }
}
