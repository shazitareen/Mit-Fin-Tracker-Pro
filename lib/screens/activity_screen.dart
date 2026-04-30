import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/navigation_provider.dart';
import 'income_screen.dart';
import 'expenses_screen.dart';
import 'categories_screen.dart';
import '../utils/constants.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});
  @override State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
    // Sync tab back to provider if user swipes
    _tab.addListener(() {
      if (!_tab.indexIsChanging) {
        context.read<NavigationProvider>().setActivityTab(_tab.index);
      }
    });
  }

  @override
  void dispose() { _tab.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Consumer<NavigationProvider>(
      builder: (_, nav, __) {
        // Safe sync: Only update if the provider changed AND we are not currently animating/dragging
        if (_tab.index != nav.activitySubIndex && !_tab.indexIsChanging) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _tab.index = nav.activitySubIndex;
          });
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TabBar(
              controller: _tab,
              isScrollable: true,
              indicatorColor: context.kPrimary,
              labelColor: context.kPrimary,
              unselectedLabelColor: Colors.grey,
              labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              dividerColor: Colors.transparent,
              tabs: const [
                Tab(text: 'Income'), Tab(text: 'Expenses'), Tab(text: 'Categories'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tab,
                children: const [
                  IncomeScreen(), ExpensesScreen(), CategoriesScreen(),
                ],
              ),
            ),
          ],
        );
      }
    );
  }
}
