import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../providers/transaction_provider.dart';
import '../models/financial_goal.dart';
import '../utils/constants.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  void _showAddGoal(BuildContext context, TransactionProvider prov, {FinancialGoal? edit}) {
    final titleCtrl = TextEditingController(text: edit?.title ?? '');
    final targetCtrl = TextEditingController(text: edit?.target.toStringAsFixed(0) ?? '');
    final currentCtrl = TextEditingController(text: edit?.current.toStringAsFixed(0) ?? '0');
    final descCtrl = TextEditingController(text: edit?.description ?? '');
    DateTime targetDate = edit?.targetDate ?? DateTime.now().add(const Duration(days: 90));

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: context.kSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(edit == null ? 'New Goal' : 'Edit Goal', style: kH2),
          const SizedBox(height: 16),
          TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Goal Title')),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: targetCtrl, keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Target (${context.currency})', prefixText: '${context.currency} '))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: currentCtrl, keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Saved so far', prefixText: '${context.currency} '))),
          ]),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () async {
              final d = await showDatePicker(context: ctx,
                initialDate: targetDate, firstDate: DateTime.now(), lastDate: DateTime(2035));
              if (d != null) setS(() => targetDate = d);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(color: context.kSurface2, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                Icon(Icons.flag, size: 18, color: context.kPrimary),
                const SizedBox(width: 10),
                Text('Target Date: ${targetDate.day}/${targetDate.month}/${targetDate.year}', style: kBody),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Notes (optional)'), maxLines: 2),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              final title = titleCtrl.text.trim();
              final target = double.tryParse(targetCtrl.text.trim()) ?? 0;
              final current = double.tryParse(currentCtrl.text.trim()) ?? 0;
              if (title.isEmpty || target <= 0) return;
              final g = FinancialGoal(
                id: edit?.id ?? const Uuid().v4(), title: title,
                target: target, current: current, targetDate: targetDate,
                description: descCtrl.text.trim());
              if (edit == null) {
                prov.addGoal(g);
              } else {
                prov.updateGoal(g);
              }
              Navigator.pop(ctx);
            },
            child: Text(edit == null ? 'Save Goal' : 'Update Goal'),
          ),
        ]),
      )),
    );
  }

  void _addToGoal(BuildContext context, TransactionProvider prov, FinancialGoal g) {
    final ctrl = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: context.kSurface,
      title: Text('Add to "${g.title}"'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, autofocus: true,
        decoration: InputDecoration(labelText: 'Amount (${context.currency})', prefixText: '${context.currency} ')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: () {
          final amt = double.tryParse(ctrl.text.trim());
          if (amt != null && amt > 0) prov.addToGoal(g.id, amt);
          Navigator.pop(context);
        }, child: const Text('Add')),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(builder: (_, prov, __) {
      final goals = prov.goals;
      return Material(
        color: context.kBg,
        child: Stack(children: [
        goals.isEmpty
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.flag_outlined, size: 56, color: Colors.grey),
              const SizedBox(height: 12),
              Text('No goals yet', style: kH3.copyWith(color: context.kTextSecondary)),
              const SizedBox(height: 6),
              const Text('Tap + to create your first financial goal', style: kMuted),
            ]))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
              itemCount: goals.length,
              itemBuilder: (_, i) => _GoalCard(
                goal: goals[i],
                onAdd: () => _addToGoal(context, prov, goals[i]),
                onEdit: () => _showAddGoal(context, prov, edit: goals[i]),
                onDelete: () => prov.deleteGoal(goals[i].id),
              ),
            ),
        Positioned(right: 16, bottom: 16, child: FloatingActionButton(
          heroTag: 'goals_fab', backgroundColor: context.kPrimary,
          child: const Icon(Icons.add, color: Colors.white),
          onPressed: () => _showAddGoal(context, prov),
        )),
        ]),
      );
    });
  }
}

class _GoalCard extends StatelessWidget {
  final FinancialGoal goal;
  final VoidCallback onAdd, onEdit, onDelete;
  const _GoalCard({required this.goal, required this.onAdd, required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final daysLeft = goal.targetDate.difference(DateTime.now()).inDays;
    final progressColor = goal.progress > 0.9 ? context.kSuccess : goal.progress > 0.5 ? context.kPrimary : context.kWarning;

    // Projection calculation
    final daysSinceStart = DateTime.now().difference(goal.startDate).inDays.clamp(1, 10000);
    final dailyRate = goal.current / daysSinceStart;
    final monthlyRate = dailyRate * 30;
    
    String? projectionText;
    if (goal.current > 0 && !goal.isCompleted) {
      final monthsRemaining = goal.remaining / (monthlyRate > 0 ? monthlyRate : 1);
      final estimatedDate = DateTime.now().add(Duration(days: (monthsRemaining * 30).toInt()));
      final isEarly = estimatedDate.isBefore(goal.targetDate);
      final monthDiff = (goal.targetDate.difference(estimatedDate).inDays / 30).abs().toStringAsFixed(1);
      
      projectionText = isEarly 
        ? 'On track to finish $monthDiff months early'
        : 'Currently tracking to finish $monthDiff months late';
      if (monthlyRate < 10) projectionText = 'Keep adding to reach your target!';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: context.kSurface, borderRadius: BorderRadius.circular(14),
        border: goal.isCompleted ? Border.all(color: context.kSuccess.withValues(alpha: 0.5)) : null),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(goal.title, style: kH3, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (goal.isCompleted)
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: context.kSuccess.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
              child: Text('✓ Completed', style: TextStyle(color: context.kSuccess, fontSize: 12, fontWeight: FontWeight.w600))),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, size: 18, color: context.kTextSecondary),
            onSelected: (v) { if (v == 'edit') onEdit(); if (v == 'delete') onDelete(); },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 16), SizedBox(width: 8), Text('Edit')])),
              PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, color: context.kDanger, size: 16), const SizedBox(width: 8), Text('Delete', style: TextStyle(color: context.kDanger))])),
            ],
          ),
        ]),
        if (goal.description.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(goal.description, style: kMuted),
        ],
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(child: Text(goal.formattedCurrent(context.currency), style: TextStyle(color: progressColor, fontWeight: FontWeight.w700, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 8),
          Flexible(child: Text('of ${goal.formattedTarget(context.currency)}', style: kMuted, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right)),
        ]),
        const SizedBox(height: 8),
        
        // Progress bar with Milestones
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: goal.progress, minHeight: 12, backgroundColor: Colors.grey.withValues(alpha: 0.1),
                valueColor: AlwaysStoppedAnimation(progressColor)),
            ),
            // Milestone markers
            ...[0.25, 0.5, 0.75].map((m) => Positioned(
              left: m * (MediaQuery.of(context).size.width - 64), // Approximate width calculation
              top: 0, bottom: 0,
              child: Container(width: 1.5, color: Colors.white.withValues(alpha: 0.3)),
            )),
          ],
        ),
        
        const SizedBox(height: 10),
        Row(children: [
          Icon(Icons.access_time, size: 13, color: context.kTextSecondary),
          const SizedBox(width: 4),
          Text(daysLeft > 0 ? '$daysLeft days left' : 'Overdue',
            style: kSmall.copyWith(color: daysLeft > 0 ? context.kTextSecondary : context.kDanger)),
          const Spacer(),
          Text('${(goal.progress * 100).toStringAsFixed(0)}%', style: kSmall.copyWith(color: progressColor, fontWeight: FontWeight.w600)),
        ]),
        
        if (projectionText != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: progressColor.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(8)),
            child: Row(children: [
              Icon(Icons.trending_up, size: 12, color: progressColor),
              const SizedBox(width: 6),
              Expanded(child: Text(projectionText, style: kSmall.copyWith(color: progressColor, fontStyle: FontStyle.italic))),
            ]),
          ),
        ],

        const SizedBox(height: 12),
        if (!goal.isCompleted)
          SizedBox(
            width: double.infinity, height: 38,
            child: OutlinedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Money'),
              style: OutlinedButton.styleFrom(foregroundColor: progressColor,
                side: BorderSide(color: progressColor.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            ),
          ),
      ]),
    );
  }
}
