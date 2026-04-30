import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/bill.dart';

class BillProvider extends ChangeNotifier {
  final _uuid = const Uuid();
  List<Bill> _bills = [];
  List<Bill> get bills => _bills;
  List<Bill> get activeBills => _bills.where((b) => b.isActive).toList();
  List<Bill> get dueThisWeek => activeBills.where((b) => b.isDueThisWeek && !b.isPaidThisMonth).toList();
  List<Bill> get unpaidThisMonth => activeBills.where((b) => !b.isPaidThisMonth).toList();
  double get monthlyTotal => activeBills.fold(0, (s, b) => s + b.amount);

  Future<void> load() async {
    _bills = Hive.box<Bill>('bills').values.toList();
    _bills.sort((a, b) => a.dayOfMonth.compareTo(b.dayOfMonth));
    notifyListeners();
  }

  Future<void> addBill(Bill bill) async {
    await Hive.box<Bill>('bills').put(bill.id, bill);
    _bills.add(bill);
    _bills.sort((a, b) => a.dayOfMonth.compareTo(b.dayOfMonth));
    notifyListeners();
  }

  Future<void> updateBill(Bill bill) async {
    await Hive.box<Bill>('bills').put(bill.id, bill);
    final idx = _bills.indexWhere((b) => b.id == bill.id);
    if (idx != -1) _bills[idx] = bill;
    notifyListeners();
  }

  Future<void> deleteBill(String id) async {
    await Hive.box<Bill>('bills').delete(id);
    _bills.removeWhere((b) => b.id == id);
    notifyListeners();
  }

  Future<void> markPaid(String id) async {
    final box = Hive.box<Bill>('bills');
    final bill = box.get(id);
    if (bill == null) return;
    bill.lastPaidDate = DateTime.now();
    await box.put(id, bill);
    final idx = _bills.indexWhere((b) => b.id == id);
    if (idx != -1) _bills[idx] = bill;
    notifyListeners();
  }

  Future<void> markUnpaid(String id) async {
    final box = Hive.box<Bill>('bills');
    final bill = box.get(id);
    if (bill == null) return;
    bill.lastPaidDate = null;
    await box.put(id, bill);
    final idx = _bills.indexWhere((b) => b.id == id);
    if (idx != -1) _bills[idx] = bill;
    notifyListeners();
  }

  Bill newBill({required String title, required double amount, required int dayOfMonth,
    String category = 'Bills', String notes = '', bool autoTrack = false}) {
    return Bill(id: _uuid.v4(), title: title, amount: amount, dayOfMonth: dayOfMonth,
      category: category, notes: notes, autoTrack: autoTrack);
  }

  Map<String, dynamic> exportToJson() => {
    'bills': _bills.map((b) => b.toJson()).toList(),
  };

  Future<void> importFromJson(List<dynamic> list) async {
    final box = Hive.box<Bill>('bills');
    for (final j in list) {
      final b = Bill.fromJson(Map<String, dynamic>.from(j));
      await box.put(b.id, b);
    }
    await load();
  }
}
