import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/bill_provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/net_worth_provider.dart';
import '../utils/constants.dart';
import 'bills_screen.dart';
import 'goals_screen.dart';
import 'net_worth_screen.dart';

class PlanningScreen extends StatefulWidget {
  const PlanningScreen({super.key});

  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen> with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    _tab.addListener(() {
      if (!_tab.indexIsChanging) {
        context.read<NavigationProvider>().setPlanningTab(_tab.index);
      }
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NavigationProvider>(
      builder: (_, nav, __) {
        if (_tab.index != nav.planningSubIndex && !_tab.indexIsChanging) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _tab.index = nav.planningSubIndex;
          });
        }

        return Column(
          children: [
            TabBar(
              controller: _tab,
              isScrollable: true,
              indicatorColor: context.kPrimary,
              labelColor: context.kPrimary,
              unselectedLabelColor: Colors.grey,
              labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              dividerColor: Colors.transparent,
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'Bills'),
                Tab(text: 'Goals'),
                Tab(text: 'Net Worth'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tab,
                children: const [
                  PlanningOverview(),
                  BillsScreen(),
                  GoalsScreen(),
                  NetWorthScreen(),
                ],
              ),
            ),
          ],
        );
      }
    );
  }
}

class PlanningOverview extends StatelessWidget {
  const PlanningOverview({super.key});

  @override
  Widget build(BuildContext context) {
    final billProv = context.watch<BillProvider>();
    final txProv = context.watch<TransactionProvider>();
    final nwProv = context.watch<NetWorthProvider>();

    final unpaidBills = billProv.unpaidThisMonth.length;
    final activeGoals = txProv.goals.where((g) => !g.isCompleted).toList();
    final topGoal = activeGoals.isNotEmpty ? activeGoals.first : null;
    final latestNw = nwProv.latest;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Planning Overview', style: kH2.copyWith(color: context.kTextPrimary)),
          const SizedBox(height: 8),
          Text('Your financial future at a glance', style: kSmall.copyWith(color: context.kTextSecondary)),
          const SizedBox(height: 24),

          // Net Worth Summary
          _OverviewCard(
            title: 'Current Net Worth',
            value: latestNw != null ? '${context.currency}${latestNw.netWorth.toStringAsFixed(0)}' : 'Not set',
            subtitle: latestNw != null ? '${latestNw.assetsMap.length + 3} Assets • ${latestNw.liabilitiesMap.length + 2} Liabilities' : 'Start tracking snapshots',
            icon: Icons.account_balance_rounded,
            color: Colors.teal,
            onTap: () => context.read<NavigationProvider>().setPlanningTab(3),
          ),
          const SizedBox(height: 16),

          // Goals Summary
          _OverviewCard(
            title: 'Top Goal Progress',
            value: topGoal != null ? '${(topGoal.progress * 100).toStringAsFixed(0)}%' : 'No active goals',
            subtitle: topGoal != null ? topGoal.title : 'Set a savings target',
            icon: Icons.flag_rounded,
            color: Colors.orange,
            progress: topGoal?.progress,
            onTap: () => context.read<NavigationProvider>().setPlanningTab(2),
          ),
          const SizedBox(height: 16),

          // Bills Summary
          _OverviewCard(
            title: 'Bills & Subscriptions',
            value: '$unpaidBills Unpaid',
            subtitle: unpaidBills == 0 ? 'Everything up to date' : 'Due this month',
            icon: Icons.receipt_long,
            color: Colors.blue,
            onTap: () => context.read<NavigationProvider>().setPlanningTab(1),
          ),
        ],
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final double? progress;
  final VoidCallback onTap;

  const _OverviewCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: context.kSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.kTextPrimary.withValues(alpha: 0.05)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: kSmall.copyWith(color: context.kTextSecondary)),
                      const SizedBox(height: 4),
                      Text(value, style: kH2.copyWith(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (progress != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: color.withValues(alpha: 0.1),
                  valueColor: AlwaysStoppedAnimation(color),
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Text(subtitle, style: kSmall.copyWith(color: context.kTextSecondary)),
                const Spacer(),
                Icon(Icons.chevron_right, color: context.kTextSecondary, size: 16),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
