import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/transaction_provider.dart';
import '../utils/constants.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});
  @override State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  void _addCategory(TransactionProvider prov) {
    final ctrl = TextEditingController();
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: context.kSurface,
      title: const Text('Add Category'),
      content: TextField(controller: ctrl, autofocus: true,
        decoration: const InputDecoration(hintText: 'Category name')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: () {
          if (ctrl.text.trim().isNotEmpty) prov.addCategory(ctrl.text.trim());
          Navigator.pop(context);
        }, child: const Text('Add')),
      ],
    ));
  }

  void _renameCategory(TransactionProvider prov, String id, String current) {
    if (current == 'Other') return;
    final ctrl = TextEditingController(text: current);
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: context.kSurface,
      title: const Text('Edit Category'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 20),
          const Text('Choose Color', style: kSmall),
          const SizedBox(height: 12),
          SizedBox(
            width: 300, height: 180,
            child: GridView.count(
              crossAxisCount: 6, crossAxisSpacing: 8, mainAxisSpacing: 8,
              children: kCategoryPalette.map((color) => GestureDetector(
                onTap: () {
                  prov.updateCategoryColor(id, color);
                  Navigator.pop(context);
                },
                child: Container(decoration: BoxDecoration(color: color, shape: BoxShape.circle,
                  border: Border.all(color: Colors.white24))),
              )).toList(),
            ),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: () {
          if (ctrl.text.trim().isNotEmpty) prov.renameCategory(id, ctrl.text.trim());
          Navigator.pop(context);
        }, child: const Text('Save')),
      ],
    ));
  }

  void _mergeCategory(TransactionProvider prov, String sourceId, String sourceName) {
    final others = prov.categories.where((c) => c.id != sourceId).toList();
    showModalBottomSheet(
      context: context,
      backgroundColor: context.kSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text('Merge "$sourceName" into...', style: kH3),
        ),
        const Divider(),
        ...others.map((c) => ListTile(
          leading: Container(width: 10, height: 10, decoration: BoxDecoration(color: prov.getColorForCategory(c.name), shape: BoxShape.circle)),
          title: Text(c.name),
          onTap: () {
            prov.mergeCategories(sourceId, c.id);
            Navigator.pop(ctx);
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Merged $sourceName into ${c.name}')));
          },
        )),
        const SizedBox(height: 20),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(builder: (_, prov, __) {
      final cats = prov.categories;
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          ElevatedButton.icon(
            onPressed: () => _addCategory(prov),
            icon: const Icon(Icons.add), label: const Text('+ Add Category'),
            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
          ),
          const SizedBox(height: 16),
          Expanded(child: cats.isEmpty
            ? const Center(child: Text('No categories yet', style: kMuted))
            : ListView.separated(
              itemCount: cats.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final c = cats[i];
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(color: context.kSurface, borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(width: 14, height: 14,
                      decoration: BoxDecoration(color: prov.getColorForCategory(c.name), shape: BoxShape.circle)),
                    title: Text(c.name, style: kBody),
                    subtitle: c.name == 'Other' ? Text('Permanent', style: kSmall.copyWith(color: context.kPrimary)) : null,
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (c.name != 'Other') ...[
                        IconButton(icon: const Icon(Icons.merge, size: 18),
                          onPressed: () => _mergeCategory(prov, c.id, c.name)),
                        IconButton(icon: Icon(Icons.edit, size: 18, color: context.kTextSecondary),
                          onPressed: () => _renameCategory(prov, c.id, c.name)),
                        IconButton(icon: Icon(Icons.delete, size: 18, color: context.kDanger),
                          onPressed: () => prov.deleteCategory(c.id)),
                      ],
                    ]),
                  ),
                );
              },
            ),
          ),
        ]),
      );
    });
  }
}
