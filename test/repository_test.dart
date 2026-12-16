import 'package:flutter_test/flutter_test.dart';
import 'package:product_catalog/data/catalog_database.dart';
import 'package:product_catalog/data/catalog_repository.dart';
import 'package:product_catalog/models/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  final db = CatalogDatabase.instance;
  final repo = CatalogRepository();

  setUp(() async {
    await db.close();
    db.factoryOverride = databaseFactoryFfi;
    db.pathOverride = inMemoryDatabasePath;
  });
  tearDown(db.close);

  Product p(int cat, String n, double price, int stock) =>
      Product(name: n, price: price, categoryId: cat, stock: stock, createdAt: DateTime(2026, 12, 1));

  test('schema: tables and index on categoryId', () async {
    final d = await db.database;
    final idx = await d.rawQuery("SELECT name FROM sqlite_master WHERE type = 'index' AND name = 'idx_categoryId'");
    expect(idx, hasLength(1));
    final fk = await d.rawQuery('PRAGMA foreign_key_list(products)');
    expect(fk.single['on_delete'], 'CASCADE');
  });

  test('CRUD categories and products', () async {
    final c = await repo.addCategory(const Category(name: 'Книги', description: 'опис'));
    expect((await repo.getCategories()).single.name, 'Книги');

    final id = await repo.addProduct(p(c, 'Кобзар', 450, 10));
    var list = await repo.getProductsByCategory(c);
    expect(list.single.price, 450);

    await repo.updateProduct(list.single.copyWith(price: 500, stock: 3));
    list = await repo.getProductsByCategory(c);
    expect(list.single.price, 500);
    expect(list.single.stock, 3);

    await repo.deleteProduct(id);
    expect(await repo.getProductsByCategory(c), isEmpty);

    await repo.deleteCategory(c);
    expect(await repo.getCategories(), isEmpty);
  });

  test('UNIQUE category name gives friendly error', () async {
    await repo.addCategory(const Category(name: 'Дім'));
    expect(() => repo.addCategory(const Category(name: 'Дім')),
        throwsA(isA<CatalogException>().having((e) => e.message, 'msg', contains('вже існує'))));
  });

  test('ON DELETE CASCADE removes products', () async {
    final a = await repo.addCategory(const Category(name: 'A'));
    final b = await repo.addCategory(const Category(name: 'B'));
    await repo.addProduct(p(a, 'x', 1, 1));
    await repo.addProduct(p(a, 'y', 2, 1));
    await repo.addProduct(p(b, 'z', 3, 1));
    await repo.deleteCategory(a);
    final all = await repo.getProductsWithCategory();
    expect(all.map((e) => e.product.name), ['z']);
  });

  test('JOIN queries: names, counts, most expensive', () async {
    await repo.seedDemoData();
    final withCat = await repo.getProductsWithCategory();
    expect(withCat, hasLength(13));
    expect(withCat.firstWhere((e) => e.product.name == 'Кобзар').categoryName, 'Книги');
    expect(await repo.getProductsWithCategory(search: 'книг'), hasLength(3));

    final counts = {for (final c in await repo.getCategoriesWithCount()) c.category.name: c.productCount};
    expect(counts, {'Дім': 0, 'Електроніка': 4, 'Книги': 3, 'Продукти': 3, 'Спорт': 3});

    final top = {for (final m in await repo.getMostExpensiveByCategory()) m.categoryName: m};
    expect(top['Електроніка']!.productName, 'Ноутбук Lenovo IdeaPad 5');
    expect(top['Книги']!.maxPrice, 720);
    expect(top.containsKey('Дім'), isFalse);
  });

  test('aggregates, low stock, price update', () async {
    final c = await repo.addCategory(const Category(name: 'C'));
    await repo.addProduct(p(c, 'a', 100, 2));
    await repo.addProduct(p(c, 'b', 50, 10));
    expect(await repo.getTotalStockValue(), 700);
    final low = await repo.getLowStockProducts(5);
    expect(low.single.product.name, 'a');

    expect(await repo.updatePricesInCategory(c, 1.1), 2);
    expect(await repo.getTotalStockValue(), closeTo(770, 1e-9));
    final t = await repo.getTotals();
    expect(t['products'], 2);
    expect(t['units'], 12);
  });
}
