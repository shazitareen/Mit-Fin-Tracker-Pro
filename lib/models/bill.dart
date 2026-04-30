import 'package:hive/hive.dart';
part 'bill.g.dart';

@HiveType(typeId: 4)
class Bill extends HiveObject {
  @HiveField(0) final String id;
  @HiveField(1) String title;
  @HiveField(2) double amount;
  @HiveField(3) int dayOfMonth; // 1-31 — day it's due each month
  @HiveField(4) String category;
  @HiveField(5) bool isActive;
  @HiveField(6) DateTime? lastPaidDate;
  @HiveField(7) String notes;
  @HiveField(8) String recurrence; // 'monthly' | 'yearly'

  @HiveField(9) bool autoTrack; // suggest marking paid if transaction matches

  Bill({required this.id, required this.title, required this.amount,
    required this.dayOfMonth, this.category = 'Bills',
    this.isActive = true, this.lastPaidDate, this.notes = '', this.recurrence = 'monthly',
    this.autoTrack = false});

  DateTime get nextDueDate {
    final now = DateTime.now();
    var due = DateTime(now.year, now.month, dayOfMonth.clamp(1, 28));
    if (due.isBefore(now)) due = DateTime(now.year, now.month + 1, dayOfMonth.clamp(1, 28));
    return due;
  }

  int get daysUntilDue => nextDueDate.difference(DateTime.now()).inDays;
  bool get isDueThisWeek => daysUntilDue <= 7 && daysUntilDue >= 0;
  bool get isPaidThisMonth {
    if (lastPaidDate == null) return false;
    final now = DateTime.now();
    return lastPaidDate!.year == now.year && lastPaidDate!.month == now.month;
  }

  String formattedAmount([String c = 'Rs']) => '$c${amount.toStringAsFixed(0)}';

  factory Bill.fromJson(Map<String, dynamic> j) => Bill(
    id: j['id'], title: j['title'], amount: (j['amount'] as num).toDouble(),
    dayOfMonth: j['dayOfMonth'], category: j['category'] ?? 'Bills',
    isActive: j['isActive'] ?? true,
    lastPaidDate: j['lastPaidDate'] != null ? DateTime.parse(j['lastPaidDate']) : null,
    notes: j['notes'] ?? '', recurrence: j['recurrence'] ?? 'monthly',
    autoTrack: j['autoTrack'] ?? false);
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'amount': amount,
    'dayOfMonth': dayOfMonth, 'category': category, 'isActive': isActive,
    'lastPaidDate': lastPaidDate?.toIso8601String(), 'notes': notes, 'recurrence': recurrence,
    'autoTrack': autoTrack};
}
