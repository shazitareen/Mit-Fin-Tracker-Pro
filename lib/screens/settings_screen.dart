import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:csv/csv.dart';
import 'dart:io';
import 'dart:convert';
import 'package:share_plus/share_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../providers/transaction_provider.dart';
import '../providers/bill_provider.dart';
import '../providers/net_worth_provider.dart';
import '../providers/app_settings_provider.dart';
import '../providers/navigation_provider.dart';
import '../utils/constants.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Future<String?> _backupFuture;

  @override
  void initState() {
    super.initState();
    _backupFuture = _getLastBackupTime();
  }

  Future<String?> _getLastBackupTime() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('last_backup_time');
  }

  Future<void> _exportJson(BuildContext context, TransactionProvider txProv,
      BillProvider billProv, NetWorthProvider nwProv) async {
    try {
      final now = DateTime.now();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(now);
      final defaultName = 'finance_tracker_export_$timestamp.json';

      final data = {
        'version': 2,
        'type': 'finance_tracker',
        'export_date': now.toIso8601String(),
        ...txProv.exportToJson(),
        ...billProv.exportToJson(),
        ...nwProv.exportToJson(),
      };
      final jsonString = const JsonEncoder.withIndent('  ').convert(data);

      final result = await FilePicker.platform.saveFile(
        dialogTitle: 'Export JSON',
        fileName: defaultName,
        bytes: utf8.encode(jsonString),
      );

      if (result != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Backup exported successfully!'), backgroundColor: context.kSuccess));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e'), backgroundColor: context.kDanger));
      }
    }
  }

  Future<void> _cloudBackup(BuildContext context, TransactionProvider txProv,
      BillProvider billProv, NetWorthProvider nwProv) async {
    try {
      final now = DateTime.now();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(now);
      final fileName = 'finance_backup_$timestamp.json';

      final data = {
        'version': 2,
        ...txProv.exportToJson(),
        ...billProv.exportToJson(),
        ...nwProv.exportToJson(),
      };
      final jsonString = jsonEncode(data);

      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsString(jsonString);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'My Finance Tracker Pro Backup',
        ),
      );
      
      final p = await SharedPreferences.getInstance();
      await p.setString('last_backup_time', now.toIso8601String());
      setState(() { _backupFuture = _getLastBackupTime(); });
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup failed: $e'), backgroundColor: context.kDanger));
      }
    }
  }

  Future<void> _exportCsv(BuildContext context, TransactionProvider prov) async {
    try {
      final now = DateTime.now();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(now);
      final defaultName = 'finance_transactions_$timestamp.csv';

      final rows = prov.exportToCsvRows();
      final csvString = const ListToCsvConverter().convert(rows);

      final result = await FilePicker.platform.saveFile(
        dialogTitle: 'Save CSV',
        fileName: defaultName,
        bytes: utf8.encode(csvString),
      );

      if (result != null) {
        try {
          final file = File(result);
          await file.writeAsString(csvString);
        } catch (_) {}

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: const Text('CSV saved successfully!'), backgroundColor: context.kSuccess));
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('CSV export failed: $e'), backgroundColor: context.kDanger));
      }
    }
  }

  Future<void> _importJson(BuildContext context, TransactionProvider txProv,
      BillProvider billProv, NetWorthProvider nwProv) async {
    // On Android 13+ (API 33+), FilePicker doesn't need READ_EXTERNAL_STORAGE for picker.
    // We only request if absolutely needed or on older versions.
    if (Platform.isAndroid) {
       // Just try to pick first, most modern Android versions handle this via system picker
    }
    final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
    if (result == null) return;
    try {
      final file = File(result.files.single.path!);
      final raw = await file.readAsString();
      final data = jsonDecode(raw) as Map<String, dynamic>;
      
      await txProv.importFromJson(data);
      if (data['bills'] != null) await billProv.importFromJson(data['bills']);
      if (data['net_worth'] != null) await nwProv.importFromJson(data['net_worth']);
      
      final p = await SharedPreferences.getInstance();
      await p.setString('last_import_time', DateTime.now().toIso8601String());

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Import successful!'), backgroundColor: context.kSuccess));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e'), backgroundColor: context.kDanger));
      }
    }
  }

  Future<void> _clearAll(BuildContext context, TransactionProvider prov) async {
    final confirm1 = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      backgroundColor: context.kSurface,
      title: const Text('Clear All Data'),
      content: const Text('This will delete all transactions, goals, budgets and categories. This action cannot be undone.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: context.kDanger),
          onPressed: () => Navigator.pop(context, true), child: const Text('Continue')),
      ],
    ));
    if (confirm1 != true || !context.mounted) return;

    final ctrl = TextEditingController();
    final confirm2 = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      backgroundColor: context.kSurface,
      title: const Text('Final Confirmation'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Type DELETE to confirm permanently deleting all data.'),
        const SizedBox(height: 12),
        TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(hintText: 'DELETE')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: context.kDanger),
          onPressed: () => Navigator.pop(context, ctrl.text.trim() == 'DELETE'),
          child: const Text('Delete Everything')),
      ],
    ));
    if (confirm2 == true) await prov.clearAll();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsProvider>();
    final txProv = context.read<TransactionProvider>();
    final billProv = context.read<BillProvider>();
    final nwProv = context.read<NetWorthProvider>();
    return Scaffold(
      backgroundColor: context.kBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Section(title: 'Account', children: [
              _Tile(
                icon: Icons.person_outline,
                title: 'User Profile',
                subtitle: 'Coming Soon — Pro Account Sync',
                onTap: () => _showComingSoon(context),
              ),
              _Tile(
                icon: Icons.security_outlined,
                title: 'Security & Privacy',
                subtitle: 'Coming Soon — Biometric Lock',
                onTap: () => _showComingSoon(context),
              ),
            ]),
            _Section(title: 'General', children: [
              _Tile(
                icon: Icons.currency_exchange,
                title: 'Currency',
                subtitle: 'Selected: ${settings.currency}',
                onTap: () => _showCurrencyPicker(context, settings),
              ),
              _Tile(
                icon: Icons.language_outlined,
                title: 'Language',
                subtitle: 'English (US) — More Coming Soon',
                onTap: () => _showComingSoon(context),
              ),
              _Tile(
                icon: Icons.category_outlined,
                title: 'Manage Categories',
                subtitle: 'Add, edit or merge categories',
                onTap: () => context.read<NavigationProvider>().setActivityTab(2),
              ),
            ]),
            _Section(title: 'Appearance', children: [
              _Tile(
                icon: Icons.dark_mode_outlined,
                title: 'Dark Mode',
                subtitle: settings.isDark ? 'Currently On' : 'Currently Off',
                trailing: Switch(value: settings.isDark, onChanged: (_) => settings.toggleTheme(), activeThumbColor: context.kPrimary),
              ),
              _Tile(
                icon: Icons.palette_outlined,
                title: 'Accent Color',
                subtitle: 'Personalize your interface',
                onTap: () => _showThemePicker(context, settings),
              ),
            ]),
            _Section(title: 'Financial Planning', children: [
              _Tile(icon: Icons.account_balance_wallet_outlined, title: 'Set Monthly Budget',
                subtitle: 'Track your spending limits',
                onTap: () => _showBudgetSheet(context, txProv)),
              _Tile(icon: Icons.notifications_active_outlined, title: 'Bill Reminders',
                subtitle: settings.notificationsEnabled ? 'Reminders are On' : 'Reminders are Off',
                trailing: Switch(
                  value: settings.notificationsEnabled, 
                  onChanged: (v) => _toggleNotifications(context, settings),
                  activeThumbColor: context.kPrimary,
                ),
              ),
            ]),
            _Section(title: 'Data Management', children: [
              FutureBuilder<String?>(
                future: _backupFuture,
                builder: (_, snap) => snap.data != null
                  ? Padding(padding: const EdgeInsets.fromLTRB(56, 8, 16, 8),
                      child: Text('Last backup: ${_formatTime(snap.data!)}', 
                        style: TextStyle(color: context.kTextSecondary, fontSize: 11)))
                  : const SizedBox.shrink(),
              ),
              _Tile(icon: Icons.cloud_upload_outlined, title: 'Cloud Backup',
                subtitle: 'Share data to Cloud Storage',
                onTap: () => _cloudBackup(context, txProv, billProv, nwProv)),
              _Tile(icon: Icons.file_download_outlined, title: 'Export JSON',
                subtitle: 'Full local database backup',
                onTap: () => _exportJson(context, txProv, billProv, nwProv)),
              _Tile(icon: Icons.table_view_outlined, title: 'Export CSV',
                subtitle: 'Transactions for spreadsheet',
                onTap: () => _exportCsv(context, txProv)),
              _Tile(icon: Icons.restore_outlined, title: 'Restore Data',
                subtitle: 'Import from backup file',
                onTap: () => _importJson(context, txProv, billProv, nwProv)),
              _Tile(icon: Icons.delete_outline, title: 'Clear All Data',
                titleColor: context.kDanger,
                onTap: () => _clearAll(context, txProv)),
            ]),
            _Section(title: 'Support & About', children: [
              _Tile(icon: Icons.help_outline, title: 'Help Center', subtitle: 'FAQs and tutorials', 
                onTap: () => _showHelpCenter(context)),
              _Tile(icon: Icons.feedback_outlined, title: 'Send Feedback', onTap: () {}),
              _Tile(icon: Icons.star_outline, title: 'Rate Fin Tracker Pro', onTap: () {}),
              const _Tile(icon: Icons.info_outline, title: 'App Version',
                subtitle: 'v2.2.0-PRO — Powered by MIT'),
            ]),
          ],
        ),
      ),
    );
  }

  void _showBudgetSheet(BuildContext context, TransactionProvider prov) {
    final now = DateTime.now();
    final existing = prov.budgetForMonth(now.year, now.month);
    final ctrl = TextEditingController(text: existing?.amount.toStringAsFixed(0) ?? '');
    bool rollover = existing?.rolloverEnabled ?? false;
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: context.kSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Monthly Budget', style: kH2),
          const SizedBox(height: 16),
          TextField(controller: ctrl, keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: 'Budget Amount', prefixText: '${context.currency} ')),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Rollover unspent budget', style: kBody),
              Text('Carry leftover to next month', style: TextStyle(color: context.kTextSecondary, fontSize: 13)),
            ])),
            Switch(value: rollover, onChanged: (v) => setS(() => rollover = v), activeThumbColor: context.kPrimary),
          ]),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              final amt = double.tryParse(ctrl.text.trim());
              if (amt != null && amt > 0) prov.setBudget(amt, now.year, now.month, rollover: rollover);
              Navigator.pop(ctx);
            },
            child: const Text('Save Budget'),
          ),
        ]),
      )),
    );
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: const Text('This feature is coming soon in the next update!'), backgroundColor: context.kPrimary));
  }

  void _showCurrencyPicker(BuildContext context, AppSettingsProvider settings) {
    final List<String> currencySymbols = ['Rs', '\$', '€', '£', '¥', 'CHF', 'AED'];
    showModalBottomSheet(
      context: context,
      backgroundColor: context.kSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(padding: EdgeInsets.all(20), child: Text('Select Currency', style: kH2)),
        for (final c in currencySymbols)
          ListTile(
            title: Text(c, style: kBody),
            trailing: settings.currency == c ? Icon(Icons.check, color: context.kPrimary) : null,
            onTap: () {
              settings.setCurrency(c);
              Navigator.pop(ctx);
            },
          ),
        const SizedBox(height: 20),
      ]),
    );
  }

  void _showThemePicker(BuildContext context, AppSettingsProvider settings) {
    final themes = [
      {'name': 'Classic Blue', 'color': const Color(0xFF3B82F6)},
      {'name': 'Emerald Green', 'color': const Color(0xFF10B981)},
      {'name': 'Royal Purple', 'color': const Color(0xFF8B5CF6)},
      {'name': 'Sunset Orange', 'color': const Color(0xFFF97316)},
      {'name': 'Ruby Red', 'color': const Color(0xFFEF4444)},
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: context.kSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(padding: EdgeInsets.all(20), child: Text('App Accent Color', style: kH2)),
        for (final t in themes)
          ListTile(
            leading: CircleAvatar(backgroundColor: t['color'] as Color, radius: 12),
            title: Text(t['name'] as String, style: kBody),
            trailing: settings.accentColor.toARGB32() == (t['color'] as Color).toARGB32() ? Icon(Icons.check, color: context.kPrimary) : null,
            onTap: () {
              settings.setAccentColor(t['color'] as Color);
              Navigator.pop(ctx);
            },
          ),
        const SizedBox(height: 20),
      ]),
    );
  }

  Future<void> _toggleNotifications(BuildContext context, AppSettingsProvider settings) async {
    if (!settings.notificationsEnabled) {
      final status = await Permission.notification.request();
      if (status.isGranted) {
        await settings.setNotificationsEnabled(true);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Notifications enabled for bill reminders!')));
        }
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Notification permission denied.')));
        }
      }
    } else {
      await settings.setNotificationsEnabled(false);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Notifications disabled.')));
      }
    }
  }

  void _showHelpCenter(BuildContext context) {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: context.kSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.7, minChildSize: 0.5, maxChildSize: 0.9,
        expand: false,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.all(20),
          children: const [
            Text('Help Center', style: kH1),
            SizedBox(height: 24),
            Text('Frequently Asked Questions', style: kH2),
            SizedBox(height: 16),
            _FaqItem(q: 'How to export my data?', a: 'Go to Settings > Data Management and tap "Export JSON". You can then share it to your Google Drive or save it locally.'),
            _FaqItem(q: 'How does rollover work?', a: 'If you enable rollover for a monthly budget, any unspent amount from the previous month is added to your current month\'s effective budget.'),
            _FaqItem(q: 'Is my data secure?', a: 'Yes, your data is stored locally on your device using Hive encryption. We do not upload your financial data to any server unless you manually perform a cloud backup.'),
            SizedBox(height: 24),
            Text('Contact Support', style: kH2),
            SizedBox(height: 8),
            Text('Email us at: support@mitfintracker.com', style: kBody),
            SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return '${dt.day}/${dt.month}/${dt.year} at ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }
}

class _Section extends StatelessWidget {
  final String title; final List<Widget> children;
  const _Section({required this.title, required this.children});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Padding(padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Text(title.toUpperCase(), style: kSmall.copyWith(color: context.kPrimary, fontWeight: FontWeight.w700, letterSpacing: 1))),
    Container(
      decoration: BoxDecoration(color: context.kSurface, borderRadius: BorderRadius.circular(14)),
      child: Column(children: children.asMap().entries.map((e) => Column(children: [
        e.value,
        if (e.key < children.length - 1) Divider(height: 1, indent: 56, endIndent: 16,
          color: Colors.white.withValues(alpha: 0.06)),
      ])).toList()),
    ),
    const SizedBox(height: 16),
  ]);
}
class _FaqItem extends StatelessWidget {
  final String q, a;
  const _FaqItem({required this.q, required this.a});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(q, style: kBody.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Text(a, style: kSmall.copyWith(color: context.kTextSecondary)),
    ]),
  );
}

class _Tile extends StatelessWidget {
  final IconData icon; final String title; final String? subtitle;
  final Color? titleColor; final Widget? trailing; final VoidCallback? onTap;
  const _Tile({required this.icon, required this.title, this.subtitle,
    this.titleColor, this.trailing, this.onTap});
  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: titleColor ?? context.kPrimary, size: 22),
    title: Text(title, style: kBody.copyWith(color: titleColor)),
    subtitle: subtitle != null ? Text(subtitle!, style: TextStyle(color: context.kTextSecondary, fontSize: 13)) : null,
    trailing: trailing ?? (onTap != null ? Icon(Icons.chevron_right, size: 18, color: context.kTextSecondary) : null),
    onTap: onTap,
  );
}
