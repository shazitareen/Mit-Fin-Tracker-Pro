import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction.dart';
import '../utils/constants.dart';

class AddTransactionScreen extends StatefulWidget {
  final String initialType;
  final Transaction? editTransaction;
  const AddTransactionScreen({super.key, this.initialType = 'expense', this.editTransaction});
  @override State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _uuid = const Uuid();
  late String _type;
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String? _category;
  DateTime _date = DateTime.now();
  bool _isSplit = false;
  final List<_SplitEntry> _splits = [];

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    if (widget.editTransaction != null) {
      final t = widget.editTransaction!;
      _titleCtrl.text = t.title;
      _amountCtrl.text = t.amount.toString();
      _descCtrl.text = t.description;
      _category = t.category;
      _date = t.date;
      _type = t.type;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose(); _amountCtrl.dispose(); _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(context: context,
      initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime(2030));
    if (d != null) setState(() => _date = d);
  }

  void _save(TransactionProvider prov) {
    final title = _titleCtrl.text.trim();
    final amount = double.tryParse(_amountCtrl.text.trim());
    if (title.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill title and valid amount')));
      return;
    }

    List<String>? splitCats;
    List<double>? splitAmts;
    if (_isSplit && _splits.isNotEmpty) {
      splitCats = _splits.map((s) => s.category).toList();
      splitAmts = _splits.map((s) => s.amount).toList();
    }

    final t = Transaction(
      id: widget.editTransaction?.id ?? _uuid.v4(),
      title: title, amount: amount, date: _date,
      description: _descCtrl.text.trim(), type: _type,
      category: _isSplit ? null : _category,
      splitCategories: splitCats, splitAmounts: splitAmts,
    );

    if (widget.editTransaction != null) {
      prov.updateTransaction(t);
    } else {
      prov.addTransaction(t);
    }
    Navigator.pop(context);
  }

  void _confirmDelete(TransactionProvider prov) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.kSurface,
        title: const Text('Delete Transaction?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: context.kDanger),
            onPressed: () {
              prov.deleteTransaction(widget.editTransaction!.id);
              Navigator.pop(ctx); // Close dialog
              Navigator.pop(context); // Close edit screen
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showMergeDialog(TransactionProvider prov) {
    final current = widget.editTransaction!;
    final others = prov.transactions.where((t) => 
      t.id != current.id && 
      t.type == current.type &&
      t.date.year == current.date.year &&
      t.date.month == current.date.month
    ).toList();
    others.sort((a, b) => b.date.compareTo(a.date));

    showModalBottomSheet(
      context: context,
      backgroundColor: context.kSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('Select Transaction to Merge with "${current.title}"', style: kH3),
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              itemCount: others.length,
              itemBuilder: (ctx, i) {
                final t = others[i];
                return ListTile(
                  title: Text(t.title),
                  subtitle: Text('${t.date.day}/${t.date.month} • ${context.currency}${t.amount.toStringAsFixed(0)}'),
                  trailing: const Icon(Icons.merge, size: 18),
                  onTap: () {
                    setState(() {
                      _titleCtrl.text = '${current.title} + ${t.title}';
                      final totalAmt = current.amount + t.amount;
                      _amountCtrl.text = totalAmt.toString();
                      _descCtrl.text = '${current.description}\nMerged with: ${t.description}'.trim();

                      // Collect all components for merging
                      Map<String, double> mergedParts = {};

                      void addParts(Transaction tx) {
                        if (tx.splitCategories != null && tx.splitCategories!.isNotEmpty) {
                          for (int i = 0; i < tx.splitCategories!.length; i++) {
                            final c = tx.splitCategories![i];
                            final a = tx.splitAmounts![i];
                            mergedParts[c] = (mergedParts[c] ?? 0) + a;
                          }
                        } else {
                          final c = tx.category ?? 'Other';
                          mergedParts[c] = (mergedParts[c] ?? 0) + tx.amount;
                        }
                      }

                      addParts(current);
                      addParts(t);

                      if (mergedParts.length > 1) {
                        // Different categories -> Split
                        _isSplit = true;
                        _splits.clear();
                        mergedParts.forEach((cat, amt) {
                          final entry = _SplitEntry();
                          entry.category = cat;
                          entry.amount = amt;
                          entry.amtCtrl.text = amt.toString();
                          _splits.add(entry);
                        });
                      } else {
                        // Same category
                        _isSplit = false;
                        _category = mergedParts.keys.first;
                      }
                    });
                    
                    // Save the updated 'current' transaction
                    _save(prov);
                    
                    // Delete the 'other' transaction
                    prov.deleteTransaction(t.id);
                    
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Transactions merged into splits successfully!')));
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(builder: (_, prov, __) {
      final cats = prov.categoryNames;
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.editTransaction != null ? 'Edit Transaction' : 'Add Transaction'),
          actions: widget.editTransaction != null ? [
            IconButton(
              icon: const Icon(Icons.merge, size: 20),
              tooltip: 'Merge with another',
              onPressed: () => _showMergeDialog(prov),
            ),
            IconButton(
              icon: Icon(Icons.delete_outline, color: context.kDanger),
              tooltip: 'Delete',
              onPressed: () => _confirmDelete(prov),
            ),
            const SizedBox(width: 8),
          ] : null,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Type Toggle
            Container(
              decoration: BoxDecoration(color: context.kSurface, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                _TypeBtn(label: 'Income', selected: _type == 'income', color: context.kIncomeText,
                  onTap: () => setState(() => _type = 'income')),
                _TypeBtn(label: 'Expense', selected: _type == 'expense', color: context.kExpenseText,
                  onTap: () => setState(() => _type = 'expense')),
              ]),
            ),
            const SizedBox(height: 16),
            _label('Title'),
            TextField(controller: _titleCtrl, decoration: const InputDecoration(hintText: 'e.g. Petrol, Salary')),
            const SizedBox(height: 12),
            _label('Amount (${context.currency})'),
            TextField(controller: _amountCtrl, keyboardType: TextInputType.number,
              decoration: InputDecoration(hintText: '0.00', prefixText: '${context.currency} ')),
            const SizedBox(height: 12),
            _label('Date'),
            GestureDetector(
              onTap: _pickDate,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(color: context.kSurface2, borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  Icon(Icons.calendar_today, size: 18, color: context.kTextSecondary),
                  const SizedBox(width: 10),
                  Text('${_date.day}/${_date.month}/${_date.year}', style: kBody),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            // Split Toggle
            Row(children: [
              _label('Split by category'),
              const Spacer(),
              Switch(value: _isSplit, onChanged: (v) => setState(() {
                _isSplit = v;
                if (v && _splits.isEmpty) _splits.add(_SplitEntry());
              }), activeTrackColor: context.kPrimary),
            ]),
            if (!_isSplit) ...[
              _label('Category'),
              DropdownButtonFormField<String>(
                initialValue: cats.contains(_category) ? _category : null,
                decoration: const InputDecoration(hintText: 'Select category'),
                items: cats.map((c) => DropdownMenuItem(value: c, child: Row(children: [
                  Container(width: 8, height: 8, 
                    decoration: BoxDecoration(color: prov.getColorForCategory(c), shape: BoxShape.circle)),
                  const SizedBox(width: 10),
                  Text(c),
                ]))).toList(),
                onChanged: (v) => setState(() => _category = v),
              ),
            ],
            if (_isSplit) ...[
              ..._splits.asMap().entries.map((e) => _SplitRow(
                entry: e.value, categories: cats,
                onRemove: () => setState(() => _splits.removeAt(e.key)),
                onUpdate: () => setState(() {}),
              )),
              TextButton.icon(
                onPressed: () => setState(() => _splits.add(_SplitEntry())),
                icon: const Icon(Icons.add), label: const Text('Add split'),
              ),
            ],
            const SizedBox(height: 12),
            _label('Notes (optional)'),
            TextField(controller: _descCtrl, maxLines: 2,
              decoration: const InputDecoration(hintText: 'Add a note...')),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: () => _save(prov),
              child: Text(widget.editTransaction != null ? 'Update' : 'Save Transaction')),
          ]),
        ),
      );
    });
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: kSmall.copyWith(color: context.kTextSecondary)));
}

class _TypeBtn extends StatelessWidget {
  final String label; final bool selected; final Color color; final VoidCallback onTap;
  const _TypeBtn({required this.label, required this.selected, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Expanded(child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: selected ? Border.all(color: color) : null,
        ),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(color: selected ? color : context.kTextSecondary,
          fontWeight: FontWeight.w600)),
      ),
    ));
  }
}

class _SplitEntry {
  String category = '';
  double amount = 0;
  final amtCtrl = TextEditingController();
}

class _SplitRow extends StatelessWidget {
  final _SplitEntry entry; final List<String> categories;
  final VoidCallback onRemove, onUpdate;
  const _SplitRow({required this.entry, required this.categories, required this.onRemove, required this.onUpdate});
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(child: DropdownButtonFormField<String>(
        initialValue: categories.contains(entry.category) ? entry.category : null,
        decoration: const InputDecoration(hintText: 'Category'),
        items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
        onChanged: (v) { entry.category = v ?? ''; onUpdate(); },
      )),
      const SizedBox(width: 8),
      Expanded(child: TextField(
        controller: entry.amtCtrl, keyboardType: TextInputType.number,
        decoration: const InputDecoration(hintText: 'Amount'),
        onChanged: (v) { entry.amount = double.tryParse(v) ?? 0; onUpdate(); },
      )),
      IconButton(icon: Icon(Icons.remove_circle, color: context.kDanger), onPressed: onRemove),
    ]);
  }
}
