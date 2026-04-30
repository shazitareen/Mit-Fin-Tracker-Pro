import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/bill_provider.dart';
import '../models/bill.dart';
import '../utils/constants.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction.dart';
import 'package:uuid/uuid.dart';
import 'package:collection/collection.dart';
import 'package:intl/intl.dart';

class BillsScreen extends StatelessWidget {
  const BillsScreen({super.key});

  void _showAddBill(BuildContext context, BillProvider prov, {Bill? edit}) {
    final titleCtrl = TextEditingController(text: edit?.title ?? '');
    final amountCtrl = TextEditingController(text: edit?.amount.toStringAsFixed(0) ?? '');
    final notesCtrl = TextEditingController(text: edit?.notes ?? '');
    int dayOfMonth = edit?.dayOfMonth ?? 1;
    String category = edit?.category ?? 'Bills';
    String recurrence = edit?.recurrence ?? 'monthly';
    bool autoTrack = edit?.autoTrack ?? false;

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: context.kSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(edit == null ? 'Add Bill / Subscription' : 'Edit Bill', style: kH2),
          const SizedBox(height: 16),
          TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Bill Name', hintText: 'e.g. Electricity, Netflix')),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: amountCtrl, keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Amount (${context.currency})', prefixText: '${context.currency} '))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Due Day of Month', style: kSmall.copyWith(color: context.kTextSecondary)),
              const SizedBox(height: 6),
              Row(children: [
                IconButton(icon: Icon(Icons.remove_circle_outline, color: context.kPrimary),
                  onPressed: () => setS(() => dayOfMonth = (dayOfMonth - 1).clamp(1, 28))),
                Text('$dayOfMonth', style: kH3),
                IconButton(icon: Icon(Icons.add_circle_outline, color: context.kPrimary),
                  onPressed: () => setS(() => dayOfMonth = (dayOfMonth + 1).clamp(1, 28))),
              ]),
            ])),
          ]),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: recurrence,
            decoration: const InputDecoration(labelText: 'Recurrence'),
            items: const [
              DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
              DropdownMenuItem(value: 'yearly', child: Text('Yearly')),
            ],
            onChanged: (v) => setS(() => recurrence = v ?? 'monthly'),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Auto-detect from transactions'),
            subtitle: const Text('Suggest marking paid if a matching expense is found'),
            value: autoTrack,
            onChanged: (v) => setS(() => autoTrack = v),
          ),
          const SizedBox(height: 12),
          TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes (optional)'), maxLines: 2),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              final title = titleCtrl.text.trim();
              final amount = double.tryParse(amountCtrl.text.trim());
              if (title.isEmpty || amount == null || amount <= 0) return;
              if (edit == null) {
                prov.addBill(prov.newBill(title: title, amount: amount,
                  dayOfMonth: dayOfMonth, category: category, notes: notesCtrl.text.trim(), autoTrack: autoTrack));
              } else {
                edit.title = title; edit.amount = amount;
                edit.dayOfMonth = dayOfMonth; edit.notes = notesCtrl.text.trim();
                edit.recurrence = recurrence; edit.autoTrack = autoTrack;
                prov.updateBill(edit);
              }
              Navigator.pop(ctx);
            },
            child: Text(edit == null ? 'Add Bill' : 'Save Changes'),
          ),
        ])),
      )),
    );
  }

  void _markBillPaid(BuildContext context, BillProvider prov, Bill b) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.kSurface,
        title: const Text('Log as Expense?'),
        content: Text('Do you want to log "${b.title}" (${context.currency}${b.amount.toStringAsFixed(0)}) as an expense in your transactions?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              prov.markPaid(b.id);
            },
            child: Text('No, just mark paid', style: TextStyle(color: context.kTextSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              final txProv = Provider.of<TransactionProvider>(context, listen: false);
              txProv.addTransaction(Transaction(
                id: const Uuid().v4(),
                title: b.title,
                amount: b.amount,
                date: DateTime.now(),
                type: 'expense',
                category: b.category,
                description: 'Paid bill: ${b.title}',
              ));
              prov.markPaid(b.id);
            },
            child: const Text('Yes, log it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final txProv = context.watch<TransactionProvider>();
    return Consumer<BillProvider>(builder: (_, prov, __) {
      final dueThisWeek = prov.dueThisWeek;
      final active = prov.activeBills;
      final unpaid = prov.unpaidThisMonth;

      // Find suggestions
      final suggestions = <Bill, Transaction>{};
      for (final bill in unpaid.where((b) => b.autoTrack)) {
        final match = txProv.transactions.firstWhereOrNull((tx) {
          if (tx.type != 'expense') return false;
          final isSameMonth = tx.date.year == DateTime.now().year && tx.date.month == DateTime.now().month;
          if (!isSameMonth) return false;
          
          final titleMatch = tx.title.toLowerCase().contains(bill.title.toLowerCase()) || 
                             bill.title.toLowerCase().contains(tx.title.toLowerCase());
          final amountMatch = (tx.amount - bill.amount).abs() < (bill.amount * 0.05); // 5% tolerance
          
          return titleMatch && amountMatch;
        });
        if (match != null) suggestions[bill] = match;
      }

      return Material(
        color: context.kBg,
        child: Stack(children: [
          ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 80), children: [
          
          if (suggestions.isNotEmpty) ...[
            ...suggestions.entries.map((e) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.kPrimary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.kPrimary.withValues(alpha: 0.3)),
              ),
              child: Row(children: [
                Icon(Icons.auto_awesome, color: context.kPrimary, size: 20),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Detected payment for ${e.key.title}?', style: kSmall.copyWith(fontWeight: FontWeight.bold)),
                  Text('Found ${context.currency}${e.value.amount.toStringAsFixed(0)} on ${DateFormat('MMM dd').format(e.value.date)}', style: kSmall),
                ])),
                TextButton(
                  onPressed: () => prov.markPaid(e.key.id),
                  child: const Text('Mark Paid'),
                ),
              ]),
            )),
          ],
          // Summary card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: context.kSurface, borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Monthly Bills Total', style: kMuted),
                const SizedBox(height: 4),
                Text('${context.currency}${prov.monthlyTotal.toStringAsFixed(0)}',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: context.kExpenseText)),
              ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${active.length} active', style: kSmall.copyWith(color: context.kPrimary)),
                Text('${prov.unpaidThisMonth.length} unpaid', style: kSmall.copyWith(color: context.kWarning)),
              ]),
            ]),
          ),

          // Due this week alert
          if (dueThisWeek.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.kWarning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: context.kWarning.withValues(alpha: 0.4))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(Icons.warning_amber, color: context.kWarning, size: 18),
                  const SizedBox(width: 8),
                  Text('Due This Week', style: kSmall.copyWith(color: context.kWarning, fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 8),
                ...dueThisWeek.map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(b.title, style: kSmall.copyWith(color: context.kTextPrimary)),
                    Text('${context.currency}${b.amount.toStringAsFixed(0)} — Day ${b.dayOfMonth}',
                      style: kSmall.copyWith(color: context.kWarning)),
                  ]),
                )),
              ]),
            ),
          ],

          const SizedBox(height: 16),
          const Text('All Bills', style: kH3),
          const SizedBox(height: 10),

          if (active.isEmpty)
            Center(child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(children: [
                Icon(Icons.receipt_long, size: 48, color: context.kTextSecondary),
                const SizedBox(height: 12),
                const Text('No bills added yet', style: kMuted),
              ]),
            )),
          ...active.map((b) => _BillCard(
            bill: b,
            onMarkPaid: () => _markBillPaid(context, prov, b),
            onMarkUnpaid: () => prov.markUnpaid(b.id),
            onEdit: () => _showAddBill(context, prov, edit: b),
            onDelete: () => prov.deleteBill(b.id),
          )),
        ]),
        Positioned(right: 16, bottom: 16, child: FloatingActionButton(
          backgroundColor: context.kPrimary,
          child: const Icon(Icons.add, color: Colors.white),
          onPressed: () => _showAddBill(context, prov),
        )),
        ]),
      );
    });
  }
}

class _BillCard extends StatelessWidget {
  final Bill bill;
  final VoidCallback onMarkPaid, onMarkUnpaid, onEdit, onDelete;
  const _BillCard({required this.bill, required this.onMarkPaid,
    required this.onMarkUnpaid, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final isPaid = bill.isPaidThisMonth;
    final isDue = bill.isDueThisWeek && !isPaid;
    final statusColor = isPaid ? context.kSuccess : isDue ? context.kWarning : context.kTextSecondary;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.kSurface, borderRadius: BorderRadius.circular(12),
        border: isDue ? Border.all(color: context.kWarning.withValues(alpha: 0.4)) : null),
      child: Row(children: [
        // Status indicator
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
          child: Icon(isPaid ? Icons.check_circle : isDue ? Icons.alarm : Icons.receipt,
            color: statusColor, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(bill.title, style: kBody.copyWith(fontWeight: FontWeight.w600),
            maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Row(children: [
            Text('Day ${bill.dayOfMonth} • ${bill.recurrence}', style: kMuted),
            if (isPaid) ...[
              const SizedBox(width: 8),
              Text('Paid', style: kSmall.copyWith(color: context.kSuccess, fontWeight: FontWeight.w600)),
            ],
          ]),
        ])),
        Flexible(
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${context.currency}${bill.amount.toStringAsFixed(0)}',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15,
                color: isPaid ? context.kTextSecondary : context.kExpenseText),
              maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
          GestureDetector(
            onTap: isPaid ? onMarkUnpaid : onMarkPaid,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: (isPaid ? context.kTextSecondary : context.kSuccess).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8)),
              child: Text(isPaid ? 'Undo' : 'Mark Paid',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                  color: isPaid ? context.kTextSecondary : context.kSuccess)),
            ),
          ),
        ]),
        ),
        PopupMenuButton<String>(
          icon: Icon(Icons.more_vert, size: 18, color: context.kTextSecondary),
          onSelected: (v) { if (v == 'edit') onEdit(); if (v == 'delete') onDelete(); },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 16), SizedBox(width: 8), Text('Edit')])),
            PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, color: context.kDanger, size: 16), const SizedBox(width: 8), Text('Delete', style: TextStyle(color: context.kDanger))])),
          ],
        ),
      ]),
    );
  }
}
