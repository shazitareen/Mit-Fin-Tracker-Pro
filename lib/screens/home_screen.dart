import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/transaction_provider.dart';
import '../providers/navigation_provider.dart';
import '../utils/constants.dart';
import 'add_transaction_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Consumer<TransactionProvider>(
      builder: (_, prov, __) {
        final income = prov.monthlyIncome(now.year, now.month);
        final expenses = prov.monthlyExpenses(now.year, now.month);
        final balance = prov.totalBalance();
        final remaining = income - expenses;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Financial Overview', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(DateFormat('MMMM yyyy').format(now),
                style: TextStyle(fontSize: 14, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
              const SizedBox(height: 24),
              _OverviewCards(income: income, expenses: expenses, balance: balance, remaining: remaining),
              const SizedBox(height: 16),
              _QuickActions(),
              const SizedBox(height: 16),
              _DailySafeSpend(),
              const SizedBox(height: 16),
              _MiniTrendChart(),
            ],
          ),
        );
      },
    );
  }
}

class _OverviewCards extends StatelessWidget {
  final double income, expenses, balance, remaining;
  const _OverviewCards({required this.income, required this.expenses, required this.balance, required this.remaining});

  @override
  Widget build(BuildContext context) {
    final nav = context.read<NavigationProvider>();
    return Column(children: [
      _BigCard(
        label: 'Monthly Income', amount: income,
        bg: context.kIncome, textColor: context.kIncomeText, icon: Icons.arrow_upward,
        onTap: () => nav.setActivityTab(0), // Income tab
      ),
      const SizedBox(height: 12),
      _BigCard(
        label: 'Monthly Expenses', amount: expenses,
        bg: context.kExpenseBg, textColor: context.kExpenseText, icon: Icons.arrow_downward,
        onTap: () => nav.setActivityTab(1), // Expenses tab
      ),
      const SizedBox(height: 12),
      _BigCard(
        label: "This Month's Remaining Balance", amount: remaining,
        bg: context.kRemainingBg, textColor: context.kPrimary, icon: Icons.account_balance_wallet,
        onTap: () => nav.setActivityTab(1), // Also Expenses for tracking what's left to spend
      ),
      const SizedBox(height: 12),
      _BigCard(
        label: 'Total Balance', amount: balance,
        bg: context.kBalanceBg, textColor: context.kBalanceText, icon: Icons.account_balance,
        onTap: () => nav.setMainIndex(4), // Net Worth tab
      ),
    ]);
  }
}

class _BigCard extends StatelessWidget {
  final String label; final double amount; final Color bg, textColor; final IconData icon;
  final VoidCallback onTap;
  const _BigCard({required this.label, required this.amount, required this.bg,
    required this.textColor, required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Container(padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: textColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: textColor, size: 20)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: kSmall.copyWith(color: context.kTextSecondary, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(context.formatPrice(amount), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: textColor)),
            ]),
          ),
          Icon(Icons.chevron_right, color: textColor.withValues(alpha: 0.6), size: 20),
        ]),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(child: _QBtn(label: 'Add Income', icon: Icons.arrow_upward, color: context.kIncomeText,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) =>
          const AddTransactionScreen(initialType: 'income'))))),
      const SizedBox(width: 10),
      Expanded(child: _QBtn(label: 'Add Expense', icon: Icons.arrow_downward, color: context.kExpenseText,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) =>
          const AddTransactionScreen(initialType: 'expense'))))),
    ]);
  }
}

class _QBtn extends StatelessWidget {
  final String label; final IconData icon; final Color color; final VoidCallback onTap;
  const _QBtn({required this.label, required this.icon, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 14)),
        ]),
      ),
    );
  }
}

class _DailySafeSpend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(
      builder: (context, prov, child) {
        final now = DateTime.now();
        final endOfMonth = DateTime(now.year, now.month + 1, 0);
        final daysRemaining = endOfMonth.day - now.day + 1; // Include today

        final budget = prov.budgetForMonth(now.year, now.month);
        final income = prov.monthlyIncome(now.year, now.month);
        final hasBudget = budget != null;
        final effectiveBudget = hasBudget ? budget.effectiveBudget : income;

        final remainingBudget = effectiveBudget - prov.monthlyExpenses(now.year, now.month);
        final dailyBudget = (effectiveBudget > 0 && daysRemaining > 0) ? remainingBudget / daysRemaining : 0.0;
        final color = dailyBudget < 0 ? context.kDanger : Colors.blue;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.kSurface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.calendar_today, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Daily Safe Spend', style: kSmall.copyWith(color: Colors.grey)),
                    const SizedBox(height: 4),
                    Text((!hasBudget && income <= 0) ? 'No budget set' : '${context.currency} ${dailyBudget.toStringAsFixed(0)} / day',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700,
                        color: (!hasBudget && income <= 0) ? Colors.grey : color)),
                    const SizedBox(height: 4),
                    Text('$daysRemaining days remaining', style: kSmall.copyWith(color: Colors.grey)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniTrendChart extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(
      builder: (context, prov, child) {
        final last7DaysExpenses = prov.recentWeeklySpending;

        if (last7DaysExpenses.isEmpty || last7DaysExpenses.every((e) => e <= 0)) {
          return const SizedBox.shrink();
        }

        final maxExpense = last7DaysExpenses.reduce((a, b) => a > b ? a : b);

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.kSurface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('7-Day Spending Trend', style: kH3),
                  Icon(Icons.trending_up, color: Colors.grey.shade400, size: 20),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 100,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(last7DaysExpenses.length, (index) {
                    final expense = last7DaysExpenses[index];
                    final height = maxExpense > 0 ? (expense / maxExpense) * 60 : 0.0;
                    final day = DateTime.now().subtract(Duration(days: 6 - index));

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (expense > 0)
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  expense.toStringAsFixed(0),
                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: context.kExpenseText),
                                ),
                              ),
                            const SizedBox(height: 4),
                            Container(
                              height: height.clamp(4.0, 60.0),
                              decoration: BoxDecoration(
                                color: context.kExpenseText,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat('E').format(day).substring(0, 1),
                              style: const TextStyle(fontSize: 10, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
