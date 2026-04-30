import 'package:hive/hive.dart';
part 'financial_goal.g.dart';

@HiveType(typeId: 1)
class FinancialGoal extends HiveObject {
  @HiveField(0) final String id;
  @HiveField(1) String title;
  @HiveField(2) double target;
  @HiveField(3) double current;
  @HiveField(4) DateTime targetDate;
  @HiveField(5) String description;
  @HiveField(6) String color; // hex string for goal color accent
  @HiveField(7) DateTime startDate;

  FinancialGoal({required this.id, required this.title, required this.target,
    required this.current, required this.targetDate, this.description = '', this.color = '#4E5AE8',
    DateTime? startDate}) : startDate = startDate ?? DateTime.now();

  double get progress => target > 0 ? (current / target).clamp(0.0, 1.0) : 0;
  double get remaining => target - current;
  bool get isCompleted => current >= target;
  String formattedTarget([String c = 'Rs']) => '$c${target.toStringAsFixed(0)}';
  String formattedCurrent([String c = 'Rs']) => '$c${current.toStringAsFixed(0)}';

  factory FinancialGoal.fromJson(Map<String, dynamic> j) => FinancialGoal(
    id: j['id'], title: j['title'],
    target: (j['target'] as num).toDouble(), current: (j['current'] as num).toDouble(),
    targetDate: DateTime.parse(j['targetDate']),
    description: j['description'] ?? '', color: j['color'] ?? '#4E5AE8',
    startDate: j['startDate'] != null ? DateTime.parse(j['startDate']) : DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'target': target, 'current': current,
    'targetDate': targetDate.toIso8601String(), 'description': description, 'color': color,
    'startDate': startDate.toIso8601String(),
  };
}
