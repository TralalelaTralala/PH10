import 'package:flutter/material.dart';

import '../data/catalog_repository.dart';
import '../models/models.dart';
import '../widgets/common.dart';
import 'forms.dart';

/// Усі товари з назвою категорії (INNER JOIN) + пошук.
class AllProductsScreen extends StatefulWidget {
  const AllProductsScreen({super.key});

  @override
  State<AllProductsScreen> createState() => _AllProductsScreenState();
}

class _AllProductsScreenState extends State<AllProductsScreen> {
  final _repo = CatalogRepository();
  final _search = TextEditingController();
  List<ProductWithCategory> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final items = await _repo.getProductsWithCategory(search: _search.text);
      if (mounted) setState(() => _items = items);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Усі товари')),
        floatingActionButton: FloatingActionButton(
          tooltip: 'Додати товар',
          onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductForm()));
            _load();
          },
          child: const Icon(Icons.add),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: TextField(
                controller: _search,
                onChanged: (_) => _load(),
                decoration: const InputDecoration(
                  hintText: 'Пошук за товаром або категорією',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            Expanded(
              child: _items.isEmpty
                  ? const Center(child: Text('Нічого не знайдено'))
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 88),
                      itemCount: _items.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final e = _items[i];
                        final p = e.product;
                        return ListTile(
                          leading: CategoryAvatar(id: p.categoryId, name: e.categoryName),
                          title: Text(p.name),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: categoryColor(p.categoryId).withValues(alpha: .12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(e.categoryName,
                                    style: TextStyle(fontSize: 12, color: categoryColor(p.categoryId))),
                              ),
                              const SizedBox(width: 8),
                              StockChip(stock: p.stock),
                            ]),
                          ),
                          trailing: Text(fmtMoney(p.price), style: const TextStyle(fontWeight: FontWeight.bold)),
                          onTap: () async {
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => ProductForm(product: p)));
                            _load();
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      );
}
