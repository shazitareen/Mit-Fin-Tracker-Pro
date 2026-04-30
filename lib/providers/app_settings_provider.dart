import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

class AppSettingsProvider extends ChangeNotifier {
  bool _isDark = true;
  String _currency = 'Rs';
  String _language = 'en';
  int _accentColorValue = 0xFF3B82F6; // Default Blue
  bool _notificationsEnabled = true;

  bool get isDark => _isDark;
  String get currency => _currency;
  String get language => _language;
  bool get notificationsEnabled => _notificationsEnabled;
  Color get accentColor => Color(_accentColorValue);

  AppSettingsProvider() { _load(); }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    _isDark = p.getBool('isDark') ?? true;
    _currency = p.getString('currency') ?? 'Rs';
    _language = p.getString('language') ?? 'en';
    _accentColorValue = p.getInt('accentColor') ?? 0xFF3B82F6;
    _notificationsEnabled = p.getBool('notificationsEnabled') ?? true;
    gCurrencySymbol = _currency; // Update global
    notifyListeners();
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    final p = await SharedPreferences.getInstance();
    await p.setBool('notificationsEnabled', enabled);
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDark = !_isDark;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool('isDark', _isDark);
  }

  Future<void> setCurrency(String c) async {
    _currency = c;
    gCurrencySymbol = c; // Keeping for legacy, but UI should use context.currency
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('currency', c);
  }

  Future<void> setLanguage(String l) async {
    _language = l;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString('language', l);
  }

  Future<void> setAccentColor(Color color) async {
    _accentColorValue = color.toARGB32();
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setInt('accentColor', _accentColorValue);
  }
}
