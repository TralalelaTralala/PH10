import 'package:flutter/material.dart';

import '../data/catalog_repository.dart';
import '../models/models.dart';
import '../widgets/common.dart';
import 'forms.dart';

enum _Sort {
  name('За назвою', 'name'),
  priceAsc('Дешевші спочатку', 'price ASC'),
  priceDesc('Дорожчі спочатку', 'price DESC'),
  stock('За залишком', 'stock ASC'),
  newest('Нові спочатку', 'createdAt DESC');

  final String label;
  final String sql;
  const _Sort(this.label, this.sql);
}

/// Товари однієї категорії.
class ProductsScreen extends StatefulWidget {
  final Category category;
  const ProductsScreen({super.key, required this.category});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _repo = CatalogRepository();
  late Category _category = widget.category;
  List<Product> _items = [];
  _Sort _sort = _Sort.name;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final cat = await _repo.getCategory(widget.category.id!);
      final items = await _repo.getProductsByCategory(widget.category.id!, orderBy: _sort.sql);
      if (!mounted) return;
      setState(() {
        if (cat != null) _category = cat;
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _load();
  }

  Future<void> _delete(Product p) async {
    if (await confirmDelete(context, 'Видалити товар?', '«${p.name}» буде видалено.') && mounted) {
      if (await runSafe(context, () => _repo.deleteProduct(p.id!), success: 'Товар видалено')) _load();
    }
  }

  Future<void> _changePrices() async {
    final percent = await showDialog<double>(context: context, builder: (_) => const _PriceDialog());
    if (percent == null || !mounted) return;
    if (await runSafe(
      context,
      () async {
        final n = await _repo.updatePricesInCategory(_category.id!, 1 + percent / 100);
        if (mounted) showInfo(context, 'Ціни змінено на ${percent > 0 ? '+' : ''}${percent.toStringAsFixed(0)} % ($n товарів)');
      },
    )) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = _items.fold<double>(0, (s, p) => s + p.stockValue);
    final units = _items.fold<int>(0, (s, p) => s + p.stock);
    return Scaffold(
      appBar: AppBar(
        title: Text(_category.name),
        actions: [
          PopupMenuButton<_Sort>(
            tooltip: 'Сортування',
            icon: const Icon(Icons.sort),
            initialValue: _sort,
            onSelected: (s) {
              setState(() => _sort = s);
              _load();
            },
            itemBuilder: (_) => [
              for (final s in _Sort.values) CheckedPopupMenuItem(value: s, checked: s == _sort, child: Text(s.label)),
            ],
          ),
          IconButton(
            tooltip: 'Змінити ціни в категорії',
            icon: const Icon(Icons.price_change_outlined),
            onPressed: _items.isEmpty ? null : _changePrices,
          ),
          IconButton(
            tooltip: 'Редагувати категорію',
            icon: const Icon(Icons.edit),
            onPressed: () => _open(CategoryForm(category: _category)),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(ProductForm(categoryId: _category.id)),
        icon: const Icon(Icons.add),
        label: const Text('Товар'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
              children: [
                Card(
                  color: Color.alphaBlend(categoryColor(_category.id).withValues(alpha: .12), Colors.white),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(children: [
                          CategoryAvatar(id: _category.id, name: _category.name, radius: 26),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Text(_category.description.isEmpty ? 'Без опису' : _category.description)),
                        ]),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            StatTile(icon: Icons.inventory_2, label: 'Товарів', value: '${_items.length}'),
                            StatTile(icon: Icons.layers, label: 'Одиниць', value: '$units'),
                            StatTile(icon: Icons.payments, label: 'Вартість', value: fmtMoney(value)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (_items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('У категорії ще немає товарів', textAlign: TextAlign.center),
                  ),
                for (final p in _items)
                  Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
                      title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(children: [
                          StockChip(stock: p.stock),
                          const SizedBox(width: 8),
                          Text('додано ${fmtDate(p.createdAt)}', style: Theme.of(context).textTheme.bodySmall),
                        ]),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(fmtMoney(p.price), style: const TextStyle(fontWeight: FontWeight.bold)),
                          PopupMenuButton<String>(
                            tooltip: 'Дії з товаром',
                            onSelected: (v) => v == 'edit' ? _open(ProductForm(product: p)) : _delete(p),
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Редагувати')),
                              PopupMenuItem(value: 'delete', child: Text('Видалити')),
                            ],
                          ),
                        ],
                      ),
                      onTap: () => _open(ProductForm(product: p)),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// Діалог зміни цін у відсотках (-50..+50).
class _PriceDialog extends StatefulWidget {
  const _PriceDialog();

  @override
  State<_PriceDialog> createState() => _PriceDialogState();
}

class _PriceDialogState extends State<_PriceDialog> {
  double _percent = 10;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Змінити ціни в категорії'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${_percent > 0 ? '+' : ''}${_percent.toStringAsFixed(0)} %',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: _percent >= 0 ? Colors.red.shade700 : Colors.green.shade700,
                )),
            Text('множник ${(1 + _percent / 100).toStringAsFixed(2)}'),
            Slider(
              value: _percent,
              min: -50,
              max: 50,
              divisions: 20,
              label: '${_percent.toStringAsFixed(0)} %',
              onChanged: (v) => setState(() => _percent = v),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Скасувати')),
          FilledButton(
            onPressed: _percent == 0 ? null : () => Navigator.pop(context, _percent),
            child: const Text('Застосувати'),
          ),
        ],
      );
}
