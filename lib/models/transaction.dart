import 'package:hive/hive.dart';
part 'transaction.g.dart';

@HiveType(typeId: 0)
class Transaction extends HiveObject {
  @HiveField(0) final String id;
  @HiveField(1) String title;
  @HiveField(2) double amount;
  @HiveField(3) DateTime date;
  @HiveField(4) String description;
  @HiveField(5) String type; // 'income' | 'expense'
  @HiveField(6) String? category;
  @HiveField(7) bool isRecurring;
  @HiveField(8) String? recurringFrequency;
  @HiveField(9) String? receiptPath;
  @HiveField(10) List<String>? splitCategories;
  @HiveField(11) List<double>? splitAmounts;

  Transaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    this.description = '',
    required this.type,
    this.category,
    this.isRecurring = false,
    this.recurringFrequency,
    this.receiptPath,
    this.splitCategories,
    this.splitAmounts,
  });

  factory Transaction.fromJson(Map<String, dynamic> j) => Transaction(
    id: j['id'],
    title: j['title'],
    amount: (j['amount'] as num).toDouble(),
    date: DateTime.parse(j['date']),
    description: j['description'] ?? '',
    type: j['type'],
    category: j['category'],
    isRecurring: j['isRecurring'] ?? false,
    recurringFrequency: j['recurringFrequency'],
    receiptPath: j['receiptPath'],
    splitCategories: j['splitCategories'] != null ? List<String>.from(j['splitCategories']) : null,
    splitAmounts: j['splitAmounts'] != null ? (j['splitAmounts'] as List).map((e) => (e as num).toDouble()).toList() : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'amount': amount,
    'date': date.toIso8601String(), 'description': description,
    'type': type, 'category': category, 'isRecurring': isRecurring,
    'recurringFrequency': recurringFrequency, 'receiptPath': receiptPath,
    'splitCategories': splitCategories, 'splitAmounts': splitAmounts,
  };

  String formattedAmount([String c = 'Rs']) => '$c${amount.toStringAsFixed(0)}';
}
