import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../utils/constants.dart';
import '../widgets/transaction_shared_widgets.dart';
import 'add_transaction_screen.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});
  @override State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(builder: (_, prov, __) {
      final monthly = prov.monthlyExpenses(_month.year, _month.month);
      final yearly = prov.yearlyExpenses(_month.year);
      
      final now = DateTime.now();
      final isCurrentYear = _month.year == now.year;
      final firstTxDate = prov.firstTransactionDate(_month.year);
      
      int daysInYear;
      if (firstTxDate == null) {
        daysInYear = isCurrentYear ? now.difference(DateTime(now.year, 1, 1)).inDays + 1 : 365;
      } else {
        final start = DateTime(firstTxDate.year, firstTxDate.month, firstTxDate.day);
        final end = isCurrentYear ? DateTime(now.year, now.month, now.day) : DateTime(_month.year, 12, 31);
        daysInYear = end.difference(start).inDays + 1;
      }
      final yearlyAvg = daysInYear > 0 ? yearly / daysInYear : 0.0;

      final isCurrentMonth = _month.year == now.year && _month.month == now.month;
      final daysInMonth = isCurrentMonth ? now.day : DateUtils.getDaysInMonth(_month.year, _month.month);
      final monthlyAvg = daysInMonth > 0 ? monthly / daysInMonth : 0.0;

      final txs = prov.forMonth(_month.year, _month.month)
        .where((t) => t.type == 'expense').toList()
        ..sort((a, b) => b.date.compareTo(a.date));

      return Stack(children: [
        CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: StatBar(
                monthly: monthly, 
                yearly: yearly, 
                type: 'expense', 
                monthlyAvg: monthlyAvg,
                yearlyAvg: yearlyAvg,
              ),
            ),
            SliverToBoxAdapter(
              child: MonthPicker(month: _month, onChanged: (m) => setState(() => _month = m)),
            ),
            SliverTxList(
              transactions: txs, 
              onDelete: (id) => prov.deleteTransaction(id),
              onEdit: (t) => Navigator.push(context, MaterialPageRoute(builder: (_) => AddTransactionScreen(editTransaction: t))),
            ),
            const SliverPadding(padding: EdgeInsets.only(bottom: 80)),
          ],
        ),
        Positioned(right: 16, bottom: 16, child: FloatingActionButton(
          heroTag: 'expense_fab', backgroundColor: context.kPrimary,
          child: const Icon(Icons.add, color: Colors.white),
          onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AddTransactionScreen(initialType: 'expense'))),
        )),
      ]);
    });
  }
}
