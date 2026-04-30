import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction.dart';
import '../utils/constants.dart';

class StatBar extends StatelessWidget {
  final double monthly, yearly; 
  final String type; 
  final double? monthlyAvg;
  final double? yearlyAvg;

  const StatBar({
    super.key, 
    required this.monthly, 
    required this.yearly, 
    required this.type, 
    this.monthlyAvg,
    this.yearlyAvg,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = type == 'income';
    final color = isIncome ? context.kIncomeText : context.kExpenseText;
    
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(children: [
            Expanded(child: StatCard(label: 'Monthly Total', amount: monthly, color: color,
              icon: isIncome ? Icons.account_balance_wallet : Icons.grid_view)),
            const SizedBox(width: 12),
            Expanded(child: StatCard(label: 'Yearly Total', amount: yearly, color: context.kPrimary,
              icon: Icons.calendar_today)),
          ]),
          if (monthlyAvg != null || yearlyAvg != null) ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: StatCard(label: 'Monthly AVG/day', amount: monthlyAvg ?? 0, color: context.kWarning,
                icon: Icons.trending_up)),
              const SizedBox(width: 12),
              Expanded(child: StatCard(label: 'Yearly AVG/day', amount: yearlyAvg ?? 0, color: Colors.blue,
                icon: Icons.analytics)),
            ]),
          ],
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String label; final double amount; final Color color; final IconData icon;
  const StatCard({super.key, required this.label, required this.amount, required this.color, required this.icon});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: context.kSurface, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color, size: 16)),
        const SizedBox(height: 8),
        Text(label, style: kMuted),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text('${context.currency}${amount.toStringAsFixed(0)}', 
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color)),
        ),
      ]),
    );
  }
}

class MonthPicker extends StatelessWidget {
  final DateTime month; final ValueChanged<DateTime> onChanged;
  const MonthPicker({super.key, required this.month, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: context.kSurface, borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(icon: const Icon(Icons.chevron_left), onPressed: () =>
            onChanged(DateTime(month.year, month.month - 1))),
          Text(DateFormat('MMMM yyyy').format(month),
            style: kH3.copyWith(fontWeight: FontWeight.w700)),
          IconButton(icon: const Icon(Icons.chevron_right), onPressed: () =>
            onChanged(DateTime(month.year, month.month + 1))),
        ]),
      ),
    );
  }
}

class SliverTxList extends StatelessWidget {
  final List<Transaction> transactions;
  final void Function(String) onDelete;
  final void Function(Transaction) onEdit;
  
  const SliverTxList({super.key, required this.transactions, required this.onDelete, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: Text('No transactions this month', style: kMuted)),
      );
    }

    final grouped = <String, List<Transaction>>{};
    for (final t in transactions) {
      final key = DateFormat('EEEE, MMM d').format(t.date);
      (grouped[key] ??= []).add(t);
    }
    final keys = grouped.keys.toList();

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final dateKey = keys[index];
          final txs = grouped[dateKey]!;
          final dayTotal = txs.fold(0.0, (s, t) => s + t.amount);
          final isIncome = txs.first.type == 'income';

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(dateKey, style: kSmall.copyWith(color: context.kPrimary, fontWeight: FontWeight.w600)),
                      Text('${context.currency}${dayTotal.toStringAsFixed(0)}',
                        style: TextStyle(
                          color: isIncome ? context.kIncomeText : context.kExpenseText,
                          fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                ...txs.map((t) {
                  final colorIdx = Provider.of<TransactionProvider>(context, listen: false)
                    .getCategoryIndex(t.category ?? 'Other');
                  return TxCard(t: t, colorIndex: colorIdx, onDelete: () => onDelete(t.id), onEdit: () => onEdit(t));
                }),
              ],
            ),
          );
        },
        childCount: keys.length,
      ),
    );
  }
}

class TxCard extends StatelessWidget {
  final Transaction t; 
  final int colorIndex;
  final VoidCallback onDelete; 
  final VoidCallback onEdit;

  const TxCard({super.key, required this.t, required this.colorIndex, required this.onDelete, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final isIncome = t.type == 'income';
    return Consumer<TransactionProvider>(builder: (context, prov, _) {
      final color = prov.getColorForCategory(t.category ?? 'Other');
      return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: context.kSurface, 
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Small indicator bar instead of the big circle
              Container(
                width: 4, height: 32,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.title, 
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (t.category != null) ...[
                          Text(t.category!, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
                          const SizedBox(width: 6),
                          const Text('•', style: kMuted),
                          const SizedBox(width: 6),
                        ],
                        Text(DateFormat('MMM d').format(t.date), style: kSmall.copyWith(color: context.kTextSecondary)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${isIncome ? '+' : '-'}${context.currency}${t.amount.toStringAsFixed(0)}',
                    style: TextStyle(
                      color: color, 
                      fontWeight: FontWeight.w800, 
                      fontSize: 16,
                    ),
                  ),
                  if (t.isRecurring)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Icon(Icons.repeat, size: 12, color: context.kTextSecondary),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  });
}
}
