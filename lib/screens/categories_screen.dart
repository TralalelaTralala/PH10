import 'package:flutter/material.dart';

import '../data/catalog_repository.dart';
import '../models/models.dart';
import '../widgets/common.dart';
import 'all_products_screen.dart';
import 'forms.dart';
import 'products_screen.dart';
import 'statistics_screen.dart';

/// Головний екран: список категорій з кількістю товарів (LEFT JOIN + COUNT).
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _repo = CatalogRepository();
  List<CategoryWithCount> _items = [];
  double _total = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await _repo.getCategoriesWithCount();
      final total = await _repo.getTotalStockValue();
      if (!mounted) return;
      setState(() {
        _items = items;
        _total = total;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showError(context, e);
    }
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _load();
  }

  Future<void> _delete(CategoryWithCount c) async {
    final msg = c.productCount == 0
        ? 'Категорію «${c.category.name}» буде видалено.'
        : 'Категорію «${c.category.name}» і всі її товари (${c.productCount}) буде видалено (ON DELETE CASCADE).';
    if (await confirmDelete(context, 'Видалити категорію?', msg) && mounted) {
      if (await runSafe(context, () => _repo.deleteCategory(c.category.id!), success: 'Категорію видалено')) {
        _load();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = _items.fold<int>(0, (s, c) => s + c.productCount);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Категорії'),
        actions: [
          IconButton(
            tooltip: 'Усі товари',
            icon: const Icon(Icons.inventory_2_outlined),
            onPressed: () => _open(const AllProductsScreen()),
          ),
          IconButton(
            tooltip: 'Статистика',
            icon: const Icon(Icons.bar_chart),
            onPressed: () => _open(const StatisticsScreen()),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(const CategoryForm()),
        icon: const Icon(Icons.add),
        label: const Text('Категорія'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? _empty()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
                  children: [
                    Card(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            StatTile(icon: Icons.category, label: 'Категорій', value: '${_items.length}'),
                            StatTile(icon: Icons.inventory_2, label: 'Товарів', value: '$products'),
                            StatTile(icon: Icons.payments, label: 'Вартість складу', value: fmtMoney(_total)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final c in _items) _tile(c),
                  ],
                ),
    );
  }

  Widget _empty() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.storefront, size: 80, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 16),
              const Text('Каталог порожній', style: TextStyle(fontSize: 18)),
              const SizedBox(height: 8),
              const Text('Додайте категорію або завантажте приклад.', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () async {
                  if (await runSafe(context, _repo.seedDemoData, success: 'Демо-дані додано')) _load();
                },
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Завантажити демо-дані'),
              ),
            ],
          ),
        ),
      );

  Widget _tile(CategoryWithCount c) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
          leading: CategoryAvatar(id: c.category.id, name: c.category.name),
          title: Text(c.category.name, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(
            '${c.category.description.isEmpty ? 'Без опису' : c.category.description}\n'
            '${c.productCount} товарів · ${fmtMoney(c.stockValue)}',
          ),
          isThreeLine: true,
          onTap: () => _open(ProductsScreen(category: c.category)),
          trailing: PopupMenuButton<String>(
            tooltip: 'Дії з категорією',
            onSelected: (v) => v == 'edit' ? _open(CategoryForm(category: c.category)) : _delete(c),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Редагувати')),
              PopupMenuItem(value: 'delete', child: Text('Видалити')),
            ],
          ),
        ),
      );
}
