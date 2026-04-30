import 'package:hive/hive.dart';
part 'budget.g.dart';

@HiveType(typeId: 2)
class Budget extends HiveObject {
  @HiveField(0) final String id;
  @HiveField(1) double amount;
  @HiveField(2) DateTime month;
  @HiveField(3) bool rolloverEnabled;
  @HiveField(4) double rolledOverAmount;

  Budget({required this.id, required this.amount, required this.month,
    this.rolloverEnabled = false, this.rolledOverAmount = 0});

  double get effectiveBudget => amount + rolledOverAmount;
  String formattedAmount([String c = 'Rs']) => '$c${amount.toStringAsFixed(0)}';

  factory Budget.fromJson(Map<String, dynamic> j) => Budget(
    id: j['id'], amount: (j['amount'] as num).toDouble(),
    month: DateTime.parse(j['month']),
    rolloverEnabled: j['rolloverEnabled'] ?? false,
    rolledOverAmount: (j['rolledOverAmount'] as num?)?.toDouble() ?? 0,
  );
  Map<String, dynamic> toJson() => {'id': id, 'amount': amount,
    'month': month.toIso8601String(), 'rolloverEnabled': rolloverEnabled,
    'rolledOverAmount': rolledOverAmount};
}
