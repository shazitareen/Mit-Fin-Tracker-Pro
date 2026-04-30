import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/net_worth_provider.dart';
import '../providers/transaction_provider.dart';
import '../models/net_worth_entry.dart';
import '../utils/constants.dart';

class NetWorthScreen extends StatelessWidget {
  const NetWorthScreen({super.key});

  void _showEntrySheet(BuildContext context, NetWorthProvider prov, {NetWorthEntry? edit}) {
    final entry = edit ?? prov.newEntry();
    final cashCtrl = TextEditingController(text: entry.cashInHand > 0 ? entry.cashInHand.toStringAsFixed(0) : '');
    final savingsCtrl = TextEditingController(text: entry.savings > 0 ? entry.savings.toStringAsFixed(0) : '');
    final assetsCtrl = TextEditingController(text: entry.otherAssets > 0 ? entry.otherAssets.toStringAsFixed(0) : '');
    final loansCtrl = TextEditingController(text: entry.loans > 0 ? entry.loans.toStringAsFixed(0) : '');
    final liabCtrl = TextEditingController(text: entry.otherLiabilities > 0 ? entry.otherLiabilities.toStringAsFixed(0) : '');
    final notesCtrl = TextEditingController(text: entry.notes);
    
    // Local copy of maps for editing
    final Map<String, double> tempAssets = Map.from(entry.assetsMap);
    final Map<String, double> tempLiabilities = Map.from(entry.liabilitiesMap);

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: context.kSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        void addExtra(bool isAsset) {
          final nameCtrl = TextEditingController();
          final valCtrl = TextEditingController();
          showDialog(context: ctx, builder: (dCtx) => AlertDialog(
            title: Text(isAsset ? 'Add Asset' : 'Add Liability'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name', hintText: 'e.g. Gold, Crypto')),
              TextField(controller: valCtrl, decoration: InputDecoration(labelText: 'Value (${context.currency})'), keyboardType: TextInputType.number),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dCtx), child: const Text('Cancel')),
              TextButton(onPressed: () {
                final name = nameCtrl.text.trim();
                final val = double.tryParse(valCtrl.text) ?? 0;
                if (name.isNotEmpty && val > 0) {
                  setS(() => isAsset ? tempAssets[name] = val : tempLiabilities[name] = val);
                }
                Navigator.pop(dCtx);
              }, child: const Text('Add')),
            ],
          ));
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Net Worth Snapshot', style: kH2),
            const SizedBox(height: 16),
            
            Text('ASSETS', style: kSmall.copyWith(color: context.kSuccess, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _FieldRow(icon: Icons.wallet, label: 'Cash in Hand', ctrl: cashCtrl, color: context.kSuccess)),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.sync, color: Colors.blue, size: 20),
                tooltip: 'Sync with Transactions',
                onPressed: () {
                  final txProv = context.read<TransactionProvider>();
                  setS(() => cashCtrl.text = txProv.totalBalance().toStringAsFixed(0));
                },
              ),
            ]),
            const SizedBox(height: 10),
            _FieldRow(icon: Icons.savings, label: 'Bank / Savings', ctrl: savingsCtrl, color: context.kSuccess),
            const SizedBox(height: 10),
            _FieldRow(icon: Icons.home, label: 'Other Assets', ctrl: assetsCtrl, color: context.kSuccess),
            
            // Extra assets
            ...tempAssets.entries.map((e) => Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(children: [
                Icon(Icons.add_circle_outline, size: 16, color: context.kSuccess.withValues(alpha: 0.5)),
                const SizedBox(width: 8),
                Expanded(child: Text(e.key, style: kBody)),
                Text('${context.currency}${e.value.toStringAsFixed(0)}', style: kBody.copyWith(fontWeight: FontWeight.bold)),
                IconButton(icon: const Icon(Icons.remove_circle_outline, size: 16, color: Colors.red), 
                  onPressed: () => setS(() => tempAssets.remove(e.key))),
              ]),
            )),
            TextButton.icon(onPressed: () => addExtra(true), icon: const Icon(Icons.add, size: 16), label: const Text('Add Specific Asset')),

            const SizedBox(height: 16),
            Text('LIABILITIES', style: kSmall.copyWith(color: context.kExpenseText, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _FieldRow(icon: Icons.account_balance, label: 'Loans / Debt', ctrl: loansCtrl, color: context.kExpenseText),
            const SizedBox(height: 10),
            _FieldRow(icon: Icons.credit_card, label: 'Other Liabilities', ctrl: liabCtrl, color: context.kExpenseText),
            
            // Extra liabilities
            ...tempLiabilities.entries.map((e) => Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(children: [
                Icon(Icons.remove_circle_outline, size: 16, color: context.kDanger.withValues(alpha: 0.5)),
                const SizedBox(width: 8),
                Expanded(child: Text(e.key, style: kBody)),
                Text('${context.currency}${e.value.toStringAsFixed(0)}', style: kBody.copyWith(fontWeight: FontWeight.bold)),
                IconButton(icon: const Icon(Icons.remove_circle_outline, size: 16, color: Colors.red), 
                  onPressed: () => setS(() => tempLiabilities.remove(e.key))),
              ]),
            )),
            TextButton.icon(onPressed: () => addExtra(false), icon: const Icon(Icons.add, size: 16), label: const Text('Add Specific Liability')),

            const SizedBox(height: 12),
            TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes (optional)'), maxLines: 2),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                entry.cashInHand = double.tryParse(cashCtrl.text) ?? 0;
                entry.savings = double.tryParse(savingsCtrl.text) ?? 0;
                entry.otherAssets = double.tryParse(assetsCtrl.text) ?? 0;
                entry.loans = double.tryParse(loansCtrl.text) ?? 0;
                entry.otherLiabilities = double.tryParse(liabCtrl.text) ?? 0;
                entry.notes = notesCtrl.text.trim();
                entry.assetsMap = tempAssets;
                entry.liabilitiesMap = tempLiabilities;
                prov.saveEntry(entry);
                Navigator.pop(ctx);
              },
              child: const Text('Save Snapshot'),
            ),
          ])),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NetWorthProvider>(builder: (_, prov, __) {
      final entries = prov.entries;
      final latest = prov.latest;

      return Material(
        color: context.kBg,
        child: Stack(children: [
        ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 80), children: [
          // Current net worth hero card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: latest != null && latest.netWorth >= 0
                  ? [context.kPrimary.withValues(alpha: 0.8), context.kPrimary]
                  : [context.kDanger.withValues(alpha: 0.8), context.kDanger],
                begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Current Net Worth', style: TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(height: 8),
              Text(
                latest != null ? '${context.currency}${latest.netWorth.toStringAsFixed(0)}' : 'Not set yet',
                style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
              if (latest != null) ...[
                const SizedBox(height: 12),
                Row(children: [
                  _MiniStat(label: 'Assets', value: latest.totalAssets, color: Colors.greenAccent),
                  const SizedBox(width: 24),
                  _MiniStat(label: 'Liabilities', value: latest.totalLiabilities, color: Colors.redAccent),
                ]),
              ],
            ]),
          ),

          const SizedBox(height: 16),

          // Net worth trend chart
          if (entries.length > 1) ...[
            const Text('Net Worth Trend', style: kH3),
            const SizedBox(height: 10),
            Container(
              height: 180, padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: context.kSurface, borderRadius: BorderRadius.circular(14)),
              child: LineChart(LineChartData(
                gridData: FlGridData(show: true, drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(color: Colors.grey.withValues(alpha: 0.15), strokeWidth: 1)),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 56,
                    getTitlesWidget: (v, _) => Text(context.formatPrice(v), style: TextStyle(fontSize: 9, color: context.kTextSecondary)))),
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true,
                    getTitlesWidget: (v, _) {
                      final idx = v.toInt();
                      if (idx < 0 || idx >= entries.length) return const SizedBox.shrink();
                      return Text(DateFormat('MMM').format(entries[idx].date),
                        style: TextStyle(fontSize: 9, color: context.kTextSecondary));
                    })),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                lineBarsData: [LineChartBarData(
                  spots: entries.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.netWorth)).toList(),
                  isCurved: true, color: context.kPrimary, barWidth: 2.5,
                  belowBarData: BarAreaData(show: true, color: context.kPrimary.withValues(alpha: 0.12)),
                  dotData: FlDotData(show: entries.length < 8),
                )],
              )),
            ),
            const SizedBox(height: 16),
          ],

          // Asset Breakdown Pie Chart
          if (latest != null) ...[
            const Text('Asset Breakdown', style: kH3),
            const SizedBox(height: 10),
            Container(
              height: 200, padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: context.kSurface, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  Expanded(
                    child: PieChart(PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                      sections: [
                        PieChartSectionData(value: latest.cashInHand, title: '', color: Colors.blue, radius: 20),
                        PieChartSectionData(value: latest.savings, title: '', color: Colors.green, radius: 20),
                        PieChartSectionData(value: latest.otherAssets, title: '', color: Colors.orange, radius: 20),
                        ...latest.assetsMap.entries.map((e) => PieChartSectionData(
                          value: e.value, title: '', color: Colors.primaries[latest.assetsMap.keys.toList().indexOf(e.key) % Colors.primaries.length], radius: 20)),
                      ],
                    )),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _ChartLegend(label: 'Cash', color: Colors.blue),
                      const _ChartLegend(label: 'Savings', color: Colors.green),
                      const _ChartLegend(label: 'Other', color: Colors.orange),
                      ...latest.assetsMap.keys.map((k) => _ChartLegend(label: k, color: Colors.primaries[latest.assetsMap.keys.toList().indexOf(k) % Colors.primaries.length])),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Monthly history list
          if (entries.isNotEmpty) ...[
            const Text('Monthly Snapshots', style: kH3),
            const SizedBox(height: 10),
            ...entries.reversed.map((e) => _EntryTile(
              entry: e,
              onEdit: () => _showEntrySheet(context, prov, edit: e),
              onDelete: () => prov.deleteEntry(e.id),
            )),
          ],

          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Column(children: [
                Icon(Icons.trending_up, size: 56, color: context.kTextSecondary),
                const SizedBox(height: 12),
                Text('No snapshots yet', style: kH3.copyWith(color: context.kTextSecondary)),
                const SizedBox(height: 6),
                const Text('Track your net worth month by month', style: kMuted, textAlign: TextAlign.center),
              ]),
            ),
        ]),
        Positioned(right: 16, bottom: 16, child: FloatingActionButton(
          backgroundColor: context.kPrimary,
          child: const Icon(Icons.add, color: Colors.white),
          onPressed: () => _showEntrySheet(context, prov),
        )),
        ]),
      );
    });
  }
}

class _MiniStat extends StatelessWidget {
  final String label; final double value; final Color color;
  const _MiniStat({required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
    Text('${context.currency}${value.toStringAsFixed(0)}', style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 14)),
  ]);
}

class _FieldRow extends StatelessWidget {
  final IconData icon; final String label; final TextEditingController ctrl; final Color color;
  const _FieldRow({required this.icon, required this.label, required this.ctrl, required this.color});
  @override
  Widget build(BuildContext context) => TextField(
    controller: ctrl, keyboardType: TextInputType.number,
    decoration: InputDecoration(
      labelText: label, prefixText: '${context.currency} ',
      prefixIcon: Icon(icon, color: color, size: 18)),
  );
}

class _EntryTile extends StatelessWidget {
  final NetWorthEntry entry; final VoidCallback onEdit, onDelete;
  const _EntryTile({required this.entry, required this.onEdit, required this.onDelete});
  @override
  Widget build(BuildContext context) {
    final isPositive = entry.netWorth >= 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: context.kSurface, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(DateFormat('MMMM yyyy').format(entry.date), style: kBody.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('Assets: ${context.currency}${entry.totalAssets.toStringAsFixed(0)}  •  Liabilities: ${context.currency}${entry.totalLiabilities.toStringAsFixed(0)}', style: kMuted),
        ])),
        Text('${context.currency}${entry.netWorth.toStringAsFixed(0)}',
          style: TextStyle(color: isPositive ? context.kSuccess : context.kDanger, fontWeight: FontWeight.w700, fontSize: 16)),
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


class _ChartLegend extends StatelessWidget {
  final String label;
  final Color color;
  const _ChartLegend({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
