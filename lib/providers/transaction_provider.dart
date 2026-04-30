import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../models/financial_goal.dart';
import '../utils/constants.dart';

class TransactionProvider extends ChangeNotifier {
  final _uuid = const Uuid();
  List<Transaction> _transactions = [];
  List<AppCategory> _categories = [];
  List<Budget> _budgets = [];
  List<FinancialGoal> _goals = [];

  List<Transaction> get transactions => _transactions;
  List<AppCategory> get categories => _categories;
  List<Budget> get budgets => _budgets;
  List<FinancialGoal> get goals => _goals;

  // ── LOAD ──────────────────────────────────────────────
  Future<void> load() async {
    _transactions = Hive.box<Transaction>('transactions').values.toList();
    _categories = Hive.box<AppCategory>('categories').values.toList();
    _budgets = Hive.box<Budget>('budgets').values.toList();
    _goals = Hive.box<FinancialGoal>('goals').values.toList();
    
    if (_categories.isEmpty) _seedDefaultCategories();
    _ensureOtherExists();
    _sanitizeData();
    notifyListeners();
  }

  void _sanitizeData() {
    // 1. Deduplicate categories
    final seenNames = <String>{};
    final catBox = Hive.box<AppCategory>('categories');
    
    for (var i = 0; i < _categories.length; i++) {
      final c = _categories[i];
      final originalName = c.name.trim();
      String name = originalName;
      int counter = 1;
      
      while (seenNames.contains(name.toLowerCase())) {
        name = '$originalName $counter';
        counter++;
      }
      
      if (name != originalName) {
        c.name = name;
        catBox.put(c.id, c);
        // Also update transactions that used the old duplicate name
        for (var t in _transactions.where((t) => t.category == originalName)) {
          t.category = name;
          Hive.box<Transaction>('transactions').put(t.id, t);
        }
      }
      seenNames.add(name.toLowerCase());
    }

    // 2. Ensure every transaction has a valid category
    final validNames = _categories.map((c) => c.name).toSet();
    final txBox = Hive.box<Transaction>('transactions');
    for (var t in _transactions) {
      if (t.category == null || !validNames.contains(t.category)) {
        t.category = 'Other';
        txBox.put(t.id, t);
      }
    }
  }

  void _seedDefaultCategories() {
    final defaults = ['Housing', 'Food', 'Transport', 'Utilities', 'Healthcare', 'Personal', 'Income', 'Other'];
    for (final name in defaults) {
      final cat = AppCategory(id: _uuid.v4(), name: name);
      Hive.box<AppCategory>('categories').put(cat.id, cat);
      _categories.add(cat);
    }
  }

  void _ensureOtherExists() {
    if (!_categories.any((c) => c.name == 'Other')) {
      final cat = AppCategory(id: 'cat_other', name: 'Other');
      Hive.box<AppCategory>('categories').put(cat.id, cat);
      _categories.add(cat);
    }
  }

  // ── TRANSACTIONS ──────────────────────────────────────
  Future<void> addTransaction(Transaction t) async {
    if (t.category == null || t.category!.trim().isEmpty) t.category = 'Other';
    await Hive.box<Transaction>('transactions').put(t.id, t);
    _transactions.add(t);
    notifyListeners();
  }

  Future<void> updateTransaction(Transaction t) async {
    if (t.category == null || t.category!.trim().isEmpty) t.category = 'Other';
    await Hive.box<Transaction>('transactions').put(t.id, t);
    final idx = _transactions.indexWhere((x) => x.id == t.id);
    if (idx != -1) _transactions[idx] = t;
    notifyListeners();
  }

  Future<void> deleteTransaction(String id) async {
    await Hive.box<Transaction>('transactions').delete(id);
    _transactions.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  // ── COMPUTED STATS ────────────────────────────────────
  List<Transaction> forMonth(int year, int month) => _transactions.where((t) =>
    t.date.year == year && t.date.month == month).toList();

  double monthlyIncome(int year, int month) =>
    forMonth(year, month).where((t) => t.type == 'income').fold(0, (s, t) => s + t.amount);

  double monthlyExpenses(int year, int month) =>
    forMonth(year, month).where((t) => t.type == 'expense').fold(0, (s, t) => s + t.amount);

  double totalBalance() => _transactions.fold(0.0, (s, t) => s + (t.type == 'income' ? t.amount : -t.amount));

  List<double> get recentWeeklySpending {
    final list = List.filled(7, 0.0);
    final now = DateTime.now();
    for (final t in _transactions) {
      if (t.type == 'expense') {
        for (int i = 0; i < 7; i++) {
          final dayStart = DateTime(now.year, now.month, now.day - i);
          final dayEnd = DateTime(now.year, now.month, now.day - i, 23, 59, 59);
          if (t.date.isAfter(dayStart.subtract(const Duration(seconds: 1))) &&
              t.date.isBefore(dayEnd.add(const Duration(seconds: 1)))) {
            list[6 - i] += t.amount;
            break;
          }
        }
      }
    }
    return list;
  }

  double yearlyIncome(int year) => _transactions.where((t) =>
    t.type == 'income' && t.date.year == year).fold(0, (s, t) => s + t.amount);

  double yearlyExpenses(int year) => _transactions.where((t) =>
    t.type == 'expense' && t.date.year == year).fold(0, (s, t) => s + t.amount);

  Map<String, double> categoryBreakdown(int year, int month, String type) {
    final map = <String, double>{};
    for (final t in forMonth(year, month).where((t) => t.type == type)) {
      if (t.splitCategories != null && t.splitCategories!.isNotEmpty) {
        for (int i = 0; i < t.splitCategories!.length; i++) {
          final cat = t.splitCategories![i];
          final amt = t.splitAmounts![i];
          map[cat] = (map[cat] ?? 0) + amt;
        }
      } else {
        final cat = t.category ?? 'Other';
        map[cat] = (map[cat] ?? 0) + t.amount;
      }
    }
    return map;
  }

  Map<DateTime, double> dailyExpenses(int year, int month) {
    final map = <DateTime, double>{};
    for (final t in forMonth(year, month).where((t) => t.type == 'expense')) {
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      map[day] = (map[day] ?? 0) + t.amount;
    }
    return map;
  }

  Map<DateTime, double> dailyIncome(int year, int month) {
    final map = <DateTime, double>{};
    for (final t in forMonth(year, month).where((t) => t.type == 'income')) {
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      map[day] = (map[day] ?? 0) + t.amount;
    }
    return map;
  }

  // ── CATEGORIES ────────────────────────────────────────
  int getCategoryIndex(String name) {
    final idx = _categories.indexWhere((c) => c.name.toLowerCase() == name.toLowerCase());
    return idx == -1 ? 0 : idx;
  }

  Color getColorForCategory(String name) {
    final cat = _categories.firstWhere((c) => c.name.toLowerCase() == name.toLowerCase(), 
      orElse: () => AppCategory(id: '', name: name));
    return getCategoryColor(name, 
      index: getCategoryIndex(name), 
      override: cat.colorValue != null ? Color(cat.colorValue!) : null);
  }

  Future<void> addCategory(String name) async {
    String finalName = name.trim();
    if (finalName.isEmpty) return;
    
    // Deduplicate
    int counter = 1;
    final baseName = finalName;
    while (_categories.any((c) => c.name.toLowerCase() == finalName.toLowerCase())) {
      finalName = '$baseName $counter';
      counter++;
    }

    final cat = AppCategory(id: _uuid.v4(), name: finalName);
    await Hive.box<AppCategory>('categories').put(cat.id, cat);
    _categories.add(cat);
    notifyListeners();
  }

  Future<void> renameCategory(String id, String newName) async {
    final box = Hive.box<AppCategory>('categories');
    final cat = box.get(id);
    if (cat == null || cat.name == 'Other') return; // Protect Other
    
    String finalName = newName.trim();
    if (finalName.isEmpty) return;

    // Deduplicate against OTHER categories
    int counter = 1;
    final baseName = finalName;
    while (_categories.any((c) => c.id != id && c.name.toLowerCase() == finalName.toLowerCase())) {
      finalName = '$baseName $counter';
      counter++;
    }

    final oldName = cat.name;
    cat.name = finalName;
    await box.put(id, cat);
    
    // Update transactions with this category name
    final txBox = Hive.box<Transaction>('transactions');
    for (var t in _transactions.where((t) => t.category == oldName)) {
      t.category = finalName;
      await txBox.put(t.id, t);
    }
    
    final idx = _categories.indexWhere((c) => c.id == id);
    if (idx != -1) _categories[idx] = cat;
    notifyListeners();
  }

  Future<void> updateCategoryColor(String id, Color color) async {
    final box = Hive.box<AppCategory>('categories');
    final cat = box.get(id);
    if (cat == null) return;
    cat.colorValue = color.toARGB32();
    await box.put(id, cat);
    final idx = _categories.indexWhere((c) => c.id == id);
    if (idx != -1) _categories[idx] = cat;
    notifyListeners();
  }

  Future<void> deleteCategory(String id) async {
    final box = Hive.box<AppCategory>('categories');
    final cat = box.get(id);
    if (cat == null || cat.name == 'Other') return; // Protect Other
    
    final oldName = cat.name;
    await box.delete(id);
    _categories.removeWhere((c) => c.id == id);

    // Move transactions to 'Other'
    final txBox = Hive.box<Transaction>('transactions');
    for (var t in _transactions.where((t) => t.category == oldName)) {
      t.category = 'Other';
      await txBox.put(t.id, t);
    }
    notifyListeners();
  }

  Future<void> mergeCategories(String sourceId, String targetId) async {
    final box = Hive.box<AppCategory>('categories');
    final source = box.get(sourceId);
    final target = box.get(targetId);
    if (source == null || target == null || sourceId == targetId) return;
    if (source.name == 'Other') return; // Can't merge Other into something else

    final sourceName = source.name;
    final targetName = target.name;

    // Move all source transactions to target
    final txBox = Hive.box<Transaction>('transactions');
    for (var t in _transactions.where((t) => t.category == sourceName)) {
      t.category = targetName;
      await txBox.put(t.id, t);
    }

    // Delete source category
    await box.delete(sourceId);
    _categories.removeWhere((c) => c.id == sourceId);
    notifyListeners();
  }

  List<String> get categoryNames => _categories.map((c) => c.name).toList();

  // ── BUDGETS ───────────────────────────────────────────
  Budget? budgetForMonth(int year, int month) {
    try {
      return _budgets.firstWhere((b) => b.month.year == year && b.month.month == month);
    } catch (_) { return null; }
  }

  Future<void> setBudget(double amount, int year, int month, {bool rollover = false}) async {
    final box = Hive.box<Budget>('budgets');
    final existing = budgetForMonth(year, month);
    double rolled = 0;
    if (rollover) {
      final prevMonth = month == 1 ? 12 : month - 1;
      final prevYear = month == 1 ? year - 1 : year;
      final prevBudget = budgetForMonth(prevYear, prevMonth);
      if (prevBudget != null) {
        final prevExp = monthlyExpenses(prevYear, prevMonth);
        final prevTotal = prevBudget.amount + prevBudget.rolledOverAmount;
        rolled = (prevTotal - prevExp).clamp(0, double.infinity);
      }
    }
    if (existing != null) {
      existing.amount = amount;
      existing.rolloverEnabled = rollover;
      existing.rolledOverAmount = rolled;
      await box.put(existing.id, existing);
      final idx = _budgets.indexWhere((b) => b.id == existing.id);
      if (idx != -1) _budgets[idx] = existing;
    } else {
      final b = Budget(id: _uuid.v4(), amount: amount,
        month: DateTime(year, month, 1), rolloverEnabled: rollover, rolledOverAmount: rolled);
      await box.put(b.id, b);
      _budgets.add(b);
    }
    notifyListeners();
  }

  // ── GOALS ─────────────────────────────────────────────
  Future<void> addGoal(FinancialGoal g) async {
    await Hive.box<FinancialGoal>('goals').put(g.id, g);
    _goals.add(g);
    notifyListeners();
  }

  Future<void> updateGoal(FinancialGoal g) async {
    await Hive.box<FinancialGoal>('goals').put(g.id, g);
    final idx = _goals.indexWhere((x) => x.id == g.id);
    if (idx != -1) _goals[idx] = g;
    notifyListeners();
  }

  Future<void> deleteGoal(String id) async {
    await Hive.box<FinancialGoal>('goals').delete(id);
    _goals.removeWhere((g) => g.id == id);
    notifyListeners();
  }

  Future<void> addToGoal(String id, double amount) async {
    final g = _goals.firstWhere((g) => g.id == id);
    g.current = (g.current + amount).clamp(0, g.target + amount);
    await Hive.box<FinancialGoal>('goals').put(id, g);
    notifyListeners();
  }

  // ── IMPORT ────────────────────────────────────────────
  Future<void> importFromJson(Map<String, dynamic> data) async {
    // Accept both old format { finance: { transactions: [...] } } and new format
    Map<String, dynamic> finance = data.containsKey('finance') ? data['finance'] : data;

    final txBox = Hive.box<Transaction>('transactions');
    final catBox = Hive.box<AppCategory>('categories');
    final budBox = Hive.box<Budget>('budgets');
    final goalBox = Hive.box<FinancialGoal>('goals');

    final txList = finance['transactions'] as List? ?? [];
    for (final j in txList) {
      try {
        final t = Transaction.fromJson(Map<String, dynamic>.from(j));
        await txBox.put(t.id, t);
      } catch (e) {
        debugPrint('Error importing transaction: $e');
      }
    }
    for (final j in (finance['categories'] as List? ?? [])) {
      final jj = Map<String, dynamic>.from(j);
      if (!jj.containsKey('type')) jj['type'] = 'both';
      if (!jj.containsKey('iconCode')) jj['iconCode'] = '0xe25a';
      final c = AppCategory.fromJson(jj);
      await catBox.put(c.id, c);
    }
    for (final j in (finance['budgets'] as List? ?? [])) {
      final b = Budget.fromJson(Map<String, dynamic>.from(j));
      await budBox.put(b.id, b);
    }
    for (final j in (finance['goals'] as List? ?? [])) {
      final g = FinancialGoal.fromJson(Map<String, dynamic>.from(j));
      await goalBox.put(g.id, g);
    }
    await load();
  }

  // ── EXPORT ────────────────────────────────────────────
  Map<String, dynamic> exportToJson() => {
    'transactions': _transactions.map((t) => t.toJson()).toList(),
    'categories': _categories.map((c) => c.toJson()).toList(),
    'budgets': _budgets.map((b) => b.toJson()).toList(),
    'goals': _goals.map((g) => g.toJson()).toList(),
  };

  List<List<dynamic>> exportToCsvRows() {
    final rows = <List<dynamic>>[
      ['ID', 'Title', 'Amount', 'Date', 'Type', 'Category', 'Description', 'IsRecurring']
    ];
    final sorted = [..._transactions]..sort((a, b) => b.date.compareTo(a.date));
    for (final t in sorted) {
      rows.add([t.id, t.title, t.amount, t.date.toIso8601String(),
        t.type, t.category ?? '', t.description, t.isRecurring]);
    }
    return rows;
  }

  DateTime? firstTransactionDate(int year) {
    final yearTxs = _transactions.where((t) => t.date.year == year).toList();
    if (yearTxs.isEmpty) return null;
    return yearTxs.reduce((a, b) => a.date.isBefore(b.date) ? a : b).date;
  }

  // ── CLEAR ─────────────────────────────────────────────
  Future<void> clearAll() async {
    await Hive.box<Transaction>('transactions').clear();
    await Hive.box<AppCategory>('categories').clear();
    await Hive.box<Budget>('budgets').clear();
    await Hive.box<FinancialGoal>('goals').clear();
    _transactions.clear(); _categories.clear(); _budgets.clear(); _goals.clear();
    notifyListeners();
  }
}
