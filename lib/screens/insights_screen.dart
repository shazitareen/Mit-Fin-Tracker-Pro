import 'package:flutter/material.dart';
import 'reports_screen.dart';
import 'goals_screen.dart';
import '../utils/constants.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TabBar(
          controller: _tab,
          isScrollable: false,
          indicatorColor: context.kPrimary,
          labelColor: context.kPrimary,
          unselectedLabelColor: Colors.grey,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          dividerColor: Colors.transparent,
          tabs: const [
            Tab(text: 'Reports'),
            Tab(text: 'Goals'),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: const [
              ReportsScreen(),
              GoalsScreen(),
            ],
          ),
        ),
      ],
    );
  }
}
