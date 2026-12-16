/// Категорія товарів.
class Category {
  final int? id;
  final String name;
  final String description;

  const Category({this.id, required this.name, this.description = ''});

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'description': description,
      };

  factory Category.fromMap(Map<String, Object?> m) => Category(
        id: m['id'] as int,
        name: m['name'] as String,
        description: (m['description'] as String?) ?? '',
      );

  Category copyWith({String? name, String? description}) =>
      Category(id: id, name: name ?? this.name, description: description ?? this.description);
}

/// Товар, належить одній категорії.
class Product {
  final int? id;
  final String name;
  final double price;
  final int categoryId;
  final int stock;
  final DateTime createdAt;

  const Product({
    this.id,
    required this.name,
    required this.price,
    required this.categoryId,
    required this.stock,
    required this.createdAt,
  });

  double get stockValue => price * stock;

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'price': price,
        'categoryId': categoryId,
        'stock': stock,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Product.fromMap(Map<String, Object?> m) => Product(
        id: m['id'] as int,
        name: m['name'] as String,
        price: (m['price'] as num).toDouble(),
        categoryId: m['categoryId'] as int,
        stock: m['stock'] as int,
        createdAt: DateTime.parse(m['createdAt'] as String),
      );

  Product copyWith({String? name, double? price, int? categoryId, int? stock}) => Product(
        id: id,
        name: name ?? this.name,
        price: price ?? this.price,
        categoryId: categoryId ?? this.categoryId,
        stock: stock ?? this.stock,
        createdAt: createdAt,
      );
}

/// Товар + назва категорії (результат INNER JOIN).
class ProductWithCategory {
  final Product product;
  final String categoryName;
  const ProductWithCategory(this.product, this.categoryName);
}

/// Категорія + кількість товарів (LEFT JOIN + COUNT).
class CategoryWithCount {
  final Category category;
  final int productCount;
  final double stockValue;
  const CategoryWithCount(this.category, this.productCount, this.stockValue);
}

/// Найдорожчий товар категорії (GROUP BY + MAX).
class MostExpensive {
  final String categoryName;
  final String productName;
  final double maxPrice;
  const MostExpensive(this.categoryName, this.productName, this.maxPrice);
}
