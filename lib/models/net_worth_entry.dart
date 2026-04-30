import 'package:hive/hive.dart';
part 'net_worth_entry.g.dart';

@HiveType(typeId: 5)
class NetWorthEntry extends HiveObject {
  @HiveField(0) final String id;
  @HiveField(1) DateTime date; // normalized to first of month
  @HiveField(2) double cashInHand;
  @HiveField(3) double savings;
  @HiveField(4) double otherAssets; // property estimate, phone value, etc.
  @HiveField(5) double loans;
  @HiveField(6) double otherLiabilities;
  @HiveField(7) String notes;
  @HiveField(8) Map<String, double> assetsMap; // granular: Gold: 500, Crypto: 200, etc.
  @HiveField(9) Map<String, double> liabilitiesMap;

  NetWorthEntry({required this.id, required this.date,
    this.cashInHand = 0, this.savings = 0, this.otherAssets = 0,
    this.loans = 0, this.otherLiabilities = 0, this.notes = '',
    Map<String, double>? assetsMap, Map<String, double>? liabilitiesMap})
    : assetsMap = assetsMap ?? {}, liabilitiesMap = liabilitiesMap ?? {};

  double get totalAssets => cashInHand + savings + otherAssets + assetsMap.values.fold(0, (s, v) => s + v);
  double get totalLiabilities => loans + otherLiabilities + liabilitiesMap.values.fold(0, (s, v) => s + v);
  double get netWorth => totalAssets - totalLiabilities;

  factory NetWorthEntry.fromJson(Map<String, dynamic> j) => NetWorthEntry(
    id: j['id'], date: DateTime.parse(j['date']),
    cashInHand: (j['cashInHand'] as num?)?.toDouble() ?? 0,
    savings: (j['savings'] as num?)?.toDouble() ?? 0,
    otherAssets: (j['otherAssets'] as num?)?.toDouble() ?? 0,
    loans: (j['loans'] as num?)?.toDouble() ?? 0,
    otherLiabilities: (j['otherLiabilities'] as num?)?.toDouble() ?? 0,
    notes: j['notes'] ?? '',
    assetsMap: j['assetsMap'] != null ? Map<String, double>.from(j['assetsMap'].map((k, v) => MapEntry(k, (v as num).toDouble()))) : {},
    liabilitiesMap: j['liabilitiesMap'] != null ? Map<String, double>.from(j['liabilitiesMap'].map((k, v) => MapEntry(k, (v as num).toDouble()))) : {});
  Map<String, dynamic> toJson() => {'id': id, 'date': date.toIso8601String(),
    'cashInHand': cashInHand, 'savings': savings, 'otherAssets': otherAssets,
    'loans': loans, 'otherLiabilities': otherLiabilities, 'notes': notes,
    'assetsMap': assetsMap, 'liabilitiesMap': liabilitiesMap};
}
