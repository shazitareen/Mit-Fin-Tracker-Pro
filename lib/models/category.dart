import 'package:hive/hive.dart';
part 'category.g.dart';

@HiveType(typeId: 3)
class AppCategory extends HiveObject {
  @HiveField(0) final String id;
  @HiveField(1) String name;
  @HiveField(2) String type; // 'income' | 'expense' | 'both'
  @HiveField(3) String iconCode; // e.g. '0xe25a'
  @HiveField(4) int? colorValue;

  AppCategory({required this.id, required this.name, this.type = 'both', this.iconCode = '0xe25a', this.colorValue});

  factory AppCategory.fromJson(Map<String, dynamic> j) => AppCategory(
    id: j['id'], name: j['name'],
    type: j['type'] ?? 'both', iconCode: j['iconCode'] ?? '0xe25a',
    colorValue: j['colorValue'] as int?);
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'type': type, 'iconCode': iconCode, 'colorValue': colorValue};
}
