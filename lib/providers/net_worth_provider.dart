import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/net_worth_entry.dart';

class NetWorthProvider extends ChangeNotifier {
  final _uuid = const Uuid();
  List<NetWorthEntry> _entries = [];
  List<NetWorthEntry> get entries => _entries;
  NetWorthEntry? get latest => _entries.isEmpty ? null : _entries.last;

  Future<void> load() async {
    _entries = Hive.box<NetWorthEntry>('net_worth').values.toList();
    _entries.sort((a, b) => a.date.compareTo(b.date));
    notifyListeners();
  }

  Future<void> saveEntry(NetWorthEntry e) async {
    // One entry per month — overwrite existing
    final existing = _entries.where((x) => x.date.year == e.date.year && x.date.month == e.date.month).firstOrNull;
    final box = Hive.box<NetWorthEntry>('net_worth');
    if (existing != null) {
      await box.delete(existing.id);
      _entries.remove(existing);
    }
    await box.put(e.id, e);
    _entries.add(e);
    _entries.sort((a, b) => a.date.compareTo(b.date));
    notifyListeners();
  }

  Future<void> deleteEntry(String id) async {
    await Hive.box<NetWorthEntry>('net_worth').delete(id);
    _entries.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  NetWorthEntry newEntry() => NetWorthEntry(
    id: _uuid.v4(), date: DateTime(DateTime.now().year, DateTime.now().month, 1));

  Map<String, dynamic> exportToJson() => {
    'net_worth': _entries.map((e) => e.toJson()).toList(),
  };

  Future<void> importFromJson(List<dynamic> list) async {
    final box = Hive.box<NetWorthEntry>('net_worth');
    for (final j in list) {
      final e = NetWorthEntry.fromJson(Map<String, dynamic>.from(j));
      await box.put(e.id, e);
    }
    await load();
  }
}
