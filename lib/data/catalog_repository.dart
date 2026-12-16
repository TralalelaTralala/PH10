import 'package:sqflite/sqflite.dart';

import '../models/models.dart';
import 'catalog_database.dart';

/// Помилка з повідомленням для користувача.
class CatalogException implements Exception {
  final String message;
  CatalogException(this.message);
  @override
  String toString() => message;
}

/// Усі запити до каталогу: CRUD, JOIN, агрегати.
class CatalogRepository {
  final CatalogDatabase _dbHelper;
  CatalogRepository([CatalogDatabase? db]) : _dbHelper = db ?? CatalogDatabase.instance;

  Future<T> _run<T>(String action, Future<T> Function(Database db) body) async {
    try {
      return await body(await _dbHelper.database);
    } on CatalogException {
      rethrow;
    } catch (e) {
      final s = e.toString();
      if (s.contains('UNIQUE')) throw CatalogException('Категорія з такою назвою вже існує');
      if (s.contains('FOREIGN KEY')) throw CatalogException('Обраної категорії не існує');
      if (s.contains('CHECK')) throw CatalogException('Ціна і кількість не можуть бути відʼємними');
      throw CatalogException('Помилка БД ($action): $e');
    }
  }

  // ============================ CATEGORIES ============================

  Future<int> addCategory(Category c) => _run('додавання категорії', (db) => db.insert('categories', c.toMap()));

  Future<List<Category>> getCategories() => _run('категорії', (db) async {
        final maps = await db.query('categories', orderBy: 'name');
        return maps.map(Category.fromMap).toList();
      });

  Future<Category?> getCategory(int id) => _run('категорія', (db) async {
        final maps = await db.query('categories', where: 'id = ?', whereArgs: [id]);
        return maps.isEmpty ? null : Category.fromMap(maps.first);
      });

  Future<int> updateCategory(Category c) => _run('оновлення категорії',
      (db) => db.update('categories', c.toMap(), where: 'id = ?', whereArgs: [c.id]));

  /// Видалити категорію (каскадно видаляються продукти).
  Future<int> deleteCategory(int id) =>
      _run('видалення категорії', (db) => db.delete('categories', where: 'id = ?', whereArgs: [id]));

  // ============================ PRODUCTS ============================

  Future<int> addProduct(Product p) => _run('додавання товару', (db) => db.insert('products', p.toMap()));

  Future<List<Product>> getProductsByCategory(int categoryId, {String orderBy = 'name'}) =>
      _run('товари', (db) async {
        final maps = await db.query('products',
            where: 'categoryId = ?', whereArgs: [categoryId], orderBy: orderBy);
        return maps.map(Product.fromMap).toList();
      });

  Future<int> updateProduct(Product p) => _run('оновлення товару',
      (db) => db.update('products', p.toMap(), where: 'id = ?', whereArgs: [p.id]));

  Future<int> deleteProduct(int id) =>
      _run('видалення товару', (db) => db.delete('products', where: 'id = ?', whereArgs: [id]));

  // ============================ JOIN ============================

  /// Отримати продукти з назвою категорії (INNER JOIN), з пошуком.
  /// LIKE у SQLite ігнорує регістр лише для латиниці, тому пошук
  /// (без урахування регістру для кирилиці) робимо в Dart.
  Future<List<ProductWithCategory>> getProductsWithCategory({String search = ''}) => _run('товари', (db) async {
        final rows = await db.rawQuery('''
          SELECT p.*, c.name AS categoryName
          FROM products p
          INNER JOIN categories c ON p.categoryId = c.id
          ORDER BY p.name
        ''');
        final q = search.trim().toLowerCase();
        return rows
            .map((r) => ProductWithCategory(Product.fromMap(r), r['categoryName'] as String))
            .where((e) =>
                q.isEmpty ||
                e.product.name.toLowerCase().contains(q) ||
                e.categoryName.toLowerCase().contains(q))
            .toList();
      });

  /// Підрахунок продуктів у кожній категорії (LEFT JOIN + COUNT),
  /// плюс вартість складу категорії.
  Future<List<CategoryWithCount>> getCategoriesWithCount() => _run('категорії', (db) async {
        final rows = await db.rawQuery('''
          SELECT c.*, COUNT(p.id) AS productCount,
                 COALESCE(SUM(p.price * p.stock), 0) AS stockValue
          FROM categories c
          LEFT JOIN products p ON c.id = p.categoryId
          GROUP BY c.id
          ORDER BY c.name
        ''');
        return rows
            .map((r) => CategoryWithCount(
                  Category.fromMap(r),
                  r['productCount'] as int,
                  (r['stockValue'] as num).toDouble(),
                ))
            .toList();
      });

  /// Найдорожчий продукт у кожній категорії (GROUP BY + MAX).
  /// У SQLite «голі» колонки поруч з MAX() беруться з рядка з максимумом.
  Future<List<MostExpensive>> getMostExpensiveByCategory() => _run('статистика', (db) async {
        final rows = await db.rawQuery('''
          SELECT c.name AS categoryName, p.name, MAX(p.price) AS maxPrice
          FROM categories c
          INNER JOIN products p ON c.id = p.categoryId
          GROUP BY c.id
          ORDER BY maxPrice DESC
        ''');
        return rows
            .map((r) => MostExpensive(
                  r['categoryName'] as String,
                  r['name'] as String,
                  (r['maxPrice'] as num).toDouble(),
                ))
            .toList();
      });

  // ============================ AGGREGATES ============================

  /// Загальна вартість товарів на складі.
  Future<double> getTotalStockValue() => _run('статистика', (db) async {
        final result = await db.rawQuery('SELECT SUM(price * stock) AS totalValue FROM products');
        return (result.first['totalValue'] as num?)?.toDouble() ?? 0.0;
      });

  /// Загальні показники: COUNT, SUM, AVG.
  Future<Map<String, num>> getTotals() => _run('статистика', (db) async {
        final r = await db.rawQuery('''
          SELECT
            (SELECT COUNT(*) FROM categories) AS categories,
            COUNT(*) AS products,
            COALESCE(SUM(stock), 0) AS units,
            COALESCE(AVG(price), 0) AS avgPrice
          FROM products
        ''');
        return r.first.map((k, v) => MapEntry(k, v as num));
      });

  /// Продукти з низьким запасом.
  Future<List<ProductWithCategory>> getLowStockProducts(int threshold) => _run('статистика', (db) async {
        final rows = await db.rawQuery('''
          SELECT p.*, c.name AS categoryName
          FROM products p INNER JOIN categories c ON p.categoryId = c.id
          WHERE p.stock < ?
          ORDER BY p.stock ASC
        ''', [threshold]);
        return rows.map((r) => ProductWithCategory(Product.fromMap(r), r['categoryName'] as String)).toList();
      });

  /// Оновити ціни в категорії (множник, напр. 1.1 = +10 %).
  Future<int> updatePricesInCategory(int categoryId, double multiplier) => _run('зміна цін', (db) {
        if (multiplier <= 0) throw CatalogException('Множник має бути більше 0');
        return db.rawUpdate('''
          UPDATE products
          SET price = ROUND(price * ?, 2)
          WHERE categoryId = ?
        ''', [multiplier, categoryId]);
      });

  // ============================ DEMO ============================

  /// Демо-дані в одній транзакції.
  Future<void> seedDemoData() => _run('демо-дані', (db) async {
        await db.transaction((txn) async {
          final now = DateTime.now();
          var day = 0;
          Future<int> cat(String n, String d) => txn.insert('categories', {'name': n, 'description': d});
          Future<void> prod(int c, String n, double price, int stock) => txn.insert('products', {
                'name': n, 'price': price, 'categoryId': c, 'stock': stock,
                'createdAt': now.subtract(Duration(days: 40 - (day++ * 2))).toIso8601String(),
              });

          var c = await cat('Електроніка', 'Смартфони, ноутбуки, аксесуари');
          await prod(c, 'Ноутбук Lenovo IdeaPad 5', 32999, 7);
          await prod(c, 'Смартфон Samsung Galaxy A55', 16499, 12);
          await prod(c, 'Навушники Sony WH-1000XM5', 13999, 3);
          await prod(c, 'Повербанк Xiaomi 20000 mAh', 1199, 25);
          c = await cat('Продукти', 'Їжа та напої');
          await prod(c, 'Кава в зернах 1 кг', 649, 30);
          await prod(c, 'Чай зелений 100 г', 129, 2);
          await prod(c, 'Шоколад чорний', 79.5, 48);
          c = await cat('Книги', 'Художня та технічна література');
          await prod(c, 'Чистий код', 590, 6);
          await prod(c, 'Flutter у дії', 720, 4);
          await prod(c, 'Кобзар', 450, 10);
          c = await cat('Спорт', 'Інвентар і одяг');
          await prod(c, 'Велосипед гірський', 14500, 2);
          await prod(c, 'Гантелі 2x5 кг', 1350, 9);
          await prod(c, 'Килимок для йоги', 499, 15);
          await cat('Дім', 'Товари для дому');
        });
      });

  Future<bool> isEmpty() => _run('перевірка', (db) async {
        final r = await db.rawQuery('SELECT COUNT(*) AS n FROM categories');
        return (r.first['n'] as int) == 0;
      });
}
