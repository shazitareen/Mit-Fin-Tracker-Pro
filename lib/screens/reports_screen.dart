import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/transaction_provider.dart';
import '../utils/constants.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with TickerProviderStateMixin {
  late TabController _reportsTab;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  String _calType = 'expense';

  @override
  void initState() {
    super.initState();
    _reportsTab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _reportsTab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      TabBar(
        controller: _reportsTab,
        indicatorColor: context.kPrimary,
        labelColor: context.kPrimary,
        unselectedLabelColor: context.kTextSecondary,
        isScrollable: false,
        dividerColor: Colors.transparent,
        tabs: const [Tab(text: 'Daily View'), Tab(text: 'Trend Analysis')],
      ),
      Expanded(
          child: TabBarView(controller: _reportsTab, children: [
        _DailyTab(
          month: _month,
          focusedDay: _focusedDay,
          selectedDay: _selectedDay,
          calType: _calType,
          onMonthChanged: (m) => setState(() {
            _month = m;
            _focusedDay = m;
          }),
          onDaySelected: (sel) => setState(() => _selectedDay = sel),
          onFocusChanged: (foc) => setState(() => _focusedDay = foc),
          onTypeChanged: (t) => setState(() => _calType = t),
        ),
        _AnalysisTab(month: _month),
      ])),
    ]);
  }
}


class _DailyTab extends StatelessWidget {
  final DateTime month, focusedDay;
  final DateTime? selectedDay;
  final String calType;
  final void Function(DateTime) onMonthChanged;
  final void Function(DateTime) onDaySelected;
  final void Function(DateTime) onFocusChanged;
  final void Function(String) onTypeChanged;

  const _DailyTab(
      {required this.month,
      required this.focusedDay,
      this.selectedDay,
      required this.calType,
      required this.onMonthChanged,
      required this.onDaySelected,
      required this.onFocusChanged,
      required this.onTypeChanged});

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(builder: (_, prov, __) {
      final dailyExp = prov.dailyExpenses(month.year, month.month);
      final dailyInc = prov.dailyIncome(month.year, month.month);
      final dayData = calType == 'expense' ? dailyExp : dailyInc;
      final color =
          calType == 'expense' ? context.kExpenseText : context.kIncomeText;

      // Pie Data for current month/type
      final breakdown =
          prov.categoryBreakdown(month.year, month.month, calType);
      final total = breakdown.values.fold(0.0, (s, v) => s + v);
      final sorted = breakdown.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      // Transactions for selected day
      final selTxs = selectedDay == null
          ? <dynamic>[]
          : prov.forMonth(month.year, month.month).where((t) {
              final same = t.date.year == selectedDay!.year &&
                  t.date.month == selectedDay!.month &&
                  t.date.day == selectedDay!.day;
              return same && (t.type == calType);
            }).toList();

      return ListView(children: [
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _CTypeChip(
                label: 'Expenses',
                active: calType == 'expense',
                color: context.kExpenseText,
                onTap: () => onTypeChanged('expense')),
            const SizedBox(width: 8),
            _CTypeChip(
                label: 'Income',
                active: calType == 'income',
                color: context.kIncomeText,
                onTap: () => onTypeChanged('income')),
          ]),
        ),
        Container(
          margin: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: context.kSurface, borderRadius: BorderRadius.circular(14)),
          child: TableCalendar(
            firstDay: DateTime(2020),
            lastDay: DateTime(2030),
            focusedDay: focusedDay,
            selectedDayPredicate: (d) =>
                selectedDay != null && isSameDay(d, selectedDay),
            onDaySelected: (sel, foc) {
              onDaySelected(sel);
              onFocusChanged(foc);
              _showDayDetails(context, sel, prov, calType);
            },
            onPageChanged: (foc) {
              onFocusChanged(foc);
              onMonthChanged(DateTime(foc.year, foc.month));
            },
            calendarStyle: CalendarStyle(
              outsideDaysVisible: false,
              todayDecoration: BoxDecoration(
                  color: context.kPrimary.withValues(alpha: 0.6),
                  shape: BoxShape.circle),
              selectedDecoration: BoxDecoration(
                  color: context.kPrimary, shape: BoxShape.circle),
              defaultTextStyle: TextStyle(color: context.kTextPrimary),
              weekendTextStyle: TextStyle(color: context.kTextPrimary.withValues(alpha: 0.6)),
            ),
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              leftChevronIcon: Icon(Icons.chevron_left, color: context.kTextPrimary),
              rightChevronIcon: Icon(Icons.chevron_right, color: context.kTextPrimary),
              titleTextStyle: kH2.copyWith(color: context.kTextPrimary),
            ),
            calendarBuilders: CalendarBuilders(
              markerBuilder: (_, day, __) {
                final k = DateTime(day.year, day.month, day.day);
                final amt = dayData[k];
                if (amt == null || amt == 0) return null;
                return Positioned(
                  bottom: 2,
                  child: Text(context.formatPrice(amt),
                      style: TextStyle(
                          fontSize: 8,
                          color: color,
                          fontWeight: FontWeight.w700)),
                );
              },
            ),
          ),
        ),

        // Pie Chart Section
        if (sorted.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
                '${calType == 'expense' ? 'Expense' : 'Income'} Breakdown',
                style: kH3),
          ),
          SizedBox(
              height: 160,
              child: PieChart(PieChartData(
                sections: sorted.map((e) {
                  final pct = total > 0 ? e.value / total : 0.0;
                  return PieChartSectionData(
                    color: prov.getColorForCategory(e.key),
                    value: e.value,
                    title: '${(pct * 100).toStringAsFixed(0)}%',
                    radius: 60,
                    titleStyle: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  );
                }).toList(),
                sectionsSpace: 2,
                centerSpaceRadius: 30,
              ))),
          const SizedBox(height: 20),
          ...sorted.map((e) {
            final pct = total > 0 ? e.value / total * 100 : 0.0;
            final catTxs = prov.forMonth(month.year, month.month)
                .where((t) => t.type == calType && t.category == e.key)
                .toList()
              ..sort((a, b) => b.date.compareTo(a.date));

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                  color: context.kSurface,
                  borderRadius: BorderRadius.circular(12)),
              child: ExpansionTile(
                shape: const RoundedRectangleBorder(side: BorderSide.none),
                collapsedShape: const RoundedRectangleBorder(side: BorderSide.none),
                tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                leading: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                        color: prov.getColorForCategory(e.key),
                        borderRadius: BorderRadius.circular(3))),
                title: Text(e.key,
                    style: kBody.copyWith(fontWeight: FontWeight.w600)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('${pct.toStringAsFixed(1)}%',
                      style: kSmall.copyWith(color: context.kTextSecondary)),
                  const SizedBox(width: 12),
                  Text('${context.currency}${e.value.toStringAsFixed(0)}',
                      style: kBody.copyWith(
                          fontWeight: FontWeight.w700, color: color)),
                  const Icon(Icons.expand_more, size: 18),
                ]),
                children: [
                  ...catTxs.map((t) => Padding(
                    padding: const EdgeInsets.fromLTRB(40, 0, 16, 8),
                    child: Row(children: [
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t.title, style: kSmall.copyWith(fontWeight: FontWeight.w600)),
                          Text(DateFormat('MMM d').format(t.date), style: kSmall.copyWith(fontSize: 10, color: context.kTextSecondary)),
                        ],
                      )),
                      Text('${context.currency}${t.amount.toStringAsFixed(0)}', style: kSmall.copyWith(fontWeight: FontWeight.w600, color: color)),
                    ]),
                  )),
                  const SizedBox(height: 8),
                ],
              ),
            );
          }),
        ],

        if (selTxs.isNotEmpty) ...[
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Text(
                  '${DateFormat('MMM d').format(selectedDay!)} Transactions',
                  style: kH3)),
          ...selTxs.map((t) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _SmallTxTile(t: t),
              )),
        ],
        const SizedBox(height: 80),
      ]);
    });
  }
}

class _CTypeChip extends StatelessWidget {
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;
  const _CTypeChip(
      {required this.label,
      required this.active,
      required this.color,
      required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: active ? color.withValues(alpha: 0.2) : context.kSurface,
            borderRadius: BorderRadius.circular(20),
            border: active
                ? Border.all(color: color)
                : Border.all(color: Colors.transparent),
          ),
          child: Text(label,
              style: TextStyle(
                  color: active ? color : context.kTextSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13)),
        ),
      );
}

class _SmallTxTile extends StatelessWidget {
  final dynamic t;
  const _SmallTxTile({required this.t});
  @override
  Widget build(BuildContext context) {
    final isIncome = t.type == 'income';
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
          color: context.kSurface2, borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        Expanded(
            child: Text(t.title,
                style: kSmall.copyWith(fontWeight: FontWeight.w600))),
        Text('${context.currency}${t.amount.toStringAsFixed(0)}',
            style: TextStyle(
                color: isIncome ? context.kIncomeText : context.kExpenseText,
                fontWeight: FontWeight.w600,
                fontSize: 13)),
      ]),
    );
  }
}

class _AnalysisTab extends StatefulWidget {
  final DateTime month;
  const _AnalysisTab({required this.month});
  @override
  State<_AnalysisTab> createState() => _AnalysisTabState();
}

class _AnalysisTabState extends State<_AnalysisTab> {
  final Set<String> _hiddenExp = {};
  final Set<String> _hiddenInc = {};

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(builder: (_, prov, __) {
      // Aggregation window: 6 months ending at the selected month
      final months = List.generate(
          6, (i) => DateTime(widget.month.year, widget.month.month - 5 + i));

      final incomes =
          months.map((m) => prov.monthlyIncome(m.year, m.month)).toList();
      final expenses =
          months.map((m) => prov.monthlyExpenses(m.year, m.month)).toList();
      final overviewMaxY =
          [...incomes, ...expenses].fold(0.0, (a, b) => a > b ? a : b);

      // Aggregate category data over the 6-month window for accurate trend analysis
      final expTotals = <String, double>{};
      final incTotals = <String, double>{};
      for (final m in months) {
        prov
            .categoryBreakdown(m.year, m.month, 'expense')
            .forEach((k, v) => expTotals[k] = (expTotals[k] ?? 0) + v);
        prov
            .categoryBreakdown(m.year, m.month, 'income')
            .forEach((k, v) => incTotals[k] = (incTotals[k] ?? 0) + v);
      }
      final sortedExpCats = expTotals.keys.toList()
        ..sort((a, b) => expTotals[b]!.compareTo(expTotals[a]!));
      final sortedIncCats = incTotals.keys.toList()
        ..sort((a, b) => incTotals[b]!.compareTo(incTotals[a]!));

      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Financial Overview (6 Months)', style: kH3),
          const SizedBox(height: 12),
          Container(
            height: 160,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: context.kSurface,
                borderRadius: BorderRadius.circular(14)),
            child: BarChart(BarChartData(
              maxY: overviewMaxY * 1.2 + 1,
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (v, _) => Text(context.formatPrice(v),
                            style: const TextStyle(fontSize: 8)))),
                bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) {
                          final idx = v.toInt();
                          if (idx < 0 || idx >= months.length) {
                            return const SizedBox.shrink();
                          }
                          return Text(DateFormat('MMM').format(months[idx]),
                              style: const TextStyle(fontSize: 8));
                        })),
                topTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                    const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(
                      color: Colors.white10,
                      strokeWidth: 1,
                      dashArray: [4, 4])),
              borderData: FlBorderData(show: false),
              barGroups: List.generate(
                  months.length,
                  (i) => BarChartGroupData(x: i, barRods: [
                        BarChartRodData(
                            toY: incomes[i],
                            color: context.kIncomeText,
                            width: 8),
                        BarChartRodData(
                            toY: expenses[i],
                            color: context.kExpenseText,
                            width: 8),
                      ])),
            )),
          ),
          const SizedBox(height: 12),
          Row(children: [
            _Legend(color: context.kIncomeText, label: 'Income'),
            const SizedBox(width: 16),
            _Legend(color: context.kExpenseText, label: 'Expenses'),
          ]),
          const SizedBox(height: 32),
          const Text('Monthly Expenses by Category', style: kH3),
          const SizedBox(height: 16),
          _InteractiveTrendChart(
            months: months,
            categories: sortedExpCats,
            hiddenSet: _hiddenExp,
            type: 'expense',
            onToggle: (cat) => setState(() => _hiddenExp.contains(cat)
                ? _hiddenExp.remove(cat)
                : _hiddenExp.add(cat)),
          ),
          const SizedBox(height: 32),
          const Text('Monthly Income by Category', style: kH3),
          const SizedBox(height: 16),
          _InteractiveTrendChart(
            months: months,
            categories: sortedIncCats,
            hiddenSet: _hiddenInc,
            type: 'income',
            onToggle: (cat) => setState(() => _hiddenInc.contains(cat)
                ? _hiddenInc.remove(cat)
                : _hiddenInc.add(cat)),
          ),
          const SizedBox(height: 80),
        ]),
      );
    });
  }
}

class _InteractiveTrendChart extends StatelessWidget {
  final List<DateTime> months;
  final List<String> categories;
  final Set<String> hiddenSet;
  final String type;
  final void Function(String) onToggle;

  const _InteractiveTrendChart(
      {required this.months,
      required this.categories,
      required this.hiddenSet,
      required this.type,
      required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(builder: (_, prov, __) {
      final topCats = categories.take(6).toList();
      double maxY = 100;

      final List<LineChartBarData> barData = [];
      for (final cat in topCats) {
        if (hiddenSet.contains(cat)) continue;

        final color = prov.getColorForCategory(cat);
        final spots = List.generate(months.length, (i) {
          final m = months[i];
          final b = prov.categoryBreakdown(m.year, m.month, type);
          final val = b[cat] ?? 0.0;
          if (val > maxY) maxY = val;
          return FlSpot(i.toDouble(), val);
        });

        barData.add(LineChartBarData(
          spots: spots,
          color: color,
          barWidth: 2.5,
          isCurved: false,
          dashArray: [5, 5],
          dotData: FlDotData(
              show: true,
              getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                  radius: 3.5,
                  color: color,
                  strokeWidth: 1.5,
                  strokeColor: Colors.white)),
        ));
      }

      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          height: 220,
          padding: const EdgeInsets.fromLTRB(10, 20, 20, 10),
          decoration: BoxDecoration(
              color: context.kSurface, borderRadius: BorderRadius.circular(14)),
          child: barData.isEmpty
              ? const Center(
                  child: Text('No categories selected', style: kMuted))
              : LineChart(LineChartData(
                  maxY: maxY * 1.2 + 1,
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            getTitlesWidget: (v, _) => Text(context.formatPrice(v),
                                style: const TextStyle(fontSize: 8)))),
                    bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, _) {
                              final idx = v.toInt();
                              if (idx < 0 || idx >= months.length) {
                                return const SizedBox.shrink();
                              }
                              return Text(DateFormat('MMM').format(months[idx]),
                                  style: const TextStyle(fontSize: 8));
                            })),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(
                      show: true,
                      drawVerticalLine: true,
                      getDrawingHorizontalLine: (_) => FlLine(
                          color: Colors.white.withValues(alpha: 0.05),
                          strokeWidth: 1,
                          dashArray: [4, 4]),
                      getDrawingVerticalLine: (_) => FlLine(
                          color: Colors.white.withValues(alpha: 0.05),
                          strokeWidth: 1,
                          dashArray: [4, 4])),
                  borderData: FlBorderData(show: false),
                  lineBarsData: barData,
                )),
        ),
        const SizedBox(height: 16),
        Wrap(
            spacing: 8,
            runSpacing: 8,
            children: topCats.map((cat) {
              final isHidden = hiddenSet.contains(cat);
              final color = prov.getColorForCategory(cat);
              return GestureDetector(
                onTap: () => onToggle(cat),
                child: Opacity(
                  opacity: isHidden ? 0.4 : 1.0,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isHidden
                          ? Colors.transparent
                          : color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: color.withValues(alpha: 0.3)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                              color: color, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Text(cat,
                          style: kSmall.copyWith(
                              fontWeight: isHidden
                                  ? FontWeight.w400
                                  : FontWeight.w600)),
                    ]),
                  ),
                ),
              );
            }).toList()),
      ]);
    });
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label, style: kSmall.copyWith(color: context.kTextSecondary)),
      ]);
}

void _showDayDetails(BuildContext context, DateTime day, TransactionProvider prov, String type) {
  final txs = prov.transactions.where((t) {
    final same = t.date.year == day.year && t.date.month == day.month && t.date.day == day.day;
    return same && t.type == type;
  }).toList();

  showModalBottomSheet(
    context: context,
    backgroundColor: context.kSurface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(DateFormat('EEEE, MMM d, yyyy').format(day), style: kH3),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
            ],
          ),
        ),
        if (txs.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 40),
            child: Text('No ${type}s on this day', style: kMuted),
          )
        else
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
              itemCount: txs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final t = txs[i];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: context.kSurface2, borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: prov.getColorForCategory(t.category ?? '').withValues(alpha: 0.1), shape: BoxShape.circle),
                      child: Icon(Icons.receipt_long, size: 16, color: prov.getColorForCategory(t.category ?? '')),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.title, style: kBody.copyWith(fontWeight: FontWeight.w600)),
                        Text(t.category ?? 'Other', style: kSmall.copyWith(color: context.kTextSecondary)),
                      ],
                    )),
                    Text('${context.currency}${t.amount.toStringAsFixed(0)}', 
                      style: kBody.copyWith(fontWeight: FontWeight.bold, color: type == 'expense' ? context.kExpenseText : context.kIncomeText)),
                  ]),
                );
              },
            ),
          ),
      ],
    ),
  );
}

