# 🛒 Каталог продуктів (Flutter + SQLite з JOIN)

**Практична робота 10 (Частина 1): Збереження даних у файловій системі. Варіант 5: Продукти та категорії (SQLite з JOIN)**

**Назва додатку:** Каталог продуктів  
**Варіант:** 5 - Продукти та категорії (SQLite з JOIN)

## Опис

Додаток-каталог товарів, розкладених по категоріях. Дані зберігаються у файлі бази SQLite з двома
повʼязаними таблицями: `categories` і `products`. Товар належить категорії через зовнішній ключ з
`ON DELETE CASCADE`, тому при видаленні категорії її товари видаляються автоматично.

Додаток показує категорії з кількістю товарів (`LEFT JOIN` + `COUNT`), список товарів з назвою
категорії (`INNER JOIN`), найдорожчий товар кожної категорії (`GROUP BY` + `MAX`), загальну
вартість складу (`SUM(price * stock)`) і товари з низьким запасом. Ціни в категорії можна змінити
одним запитом `UPDATE ... SET price = price * ?`.

## Скріншоти

| Категорії | Товари категорії | Зміна цін | Новий товар |
|-----------|------------------|-----------|-------------|
| ![](screenshots/1_categories.png) | ![](screenshots/2_products.png) | ![](screenshots/3_price_dialog.png) | ![](screenshots/4_product_form.png) |

| Усі товари (INNER JOIN) | Статистика | Статистика (низький запас) |
|-------------------------|------------|----------------------------|
| ![](screenshots/5_all_products.png) | ![](screenshots/6_statistics.png) | ![](screenshots/7_statistics_more.png) |


## Функції

**1. База даних зі звʼязками**
- [x] Дві таблиці: `categories` (name `UNIQUE`) та `products`
- [x] `FOREIGN KEY (categoryId) REFERENCES categories (id) ON DELETE CASCADE` (+ `PRAGMA foreign_keys = ON`)
- [x] Індекс `idx_categoryId` на `products(categoryId)`
- [x] `CHECK` обмеження: ціна і залишок не відʼємні

**2. CRUD для обох таблиць**
- [x] Категорії: додати, отримати, оновити, видалити (з каскадом)
- [x] Товари: додати, отримати, оновити, видалити

**3. JOIN-запити**
- [x] Товари з назвою категорії (`INNER JOIN`) + пошук
- [x] Кількість товарів у кожній категорії (`LEFT JOIN` + `COUNT`, порожні категорії теж)
- [x] Найдорожчий товар у кожній категорії (`GROUP BY` + `MAX`)
- [x] Загальна вартість складу (`SUM`), середня ціна (`AVG`)
- [x] Товари з низьким запасом (поріг змінюється слайдером)
- [x] Зміна цін у категорії (`UPDATE ... price * ?`)

**4. UI**
- [x] Список категорій з кількістю товарів і вартістю
- [x] Список товарів у категорії з сортуванням (назва, ціна, залишок, дата)
- [x] Форми додавання / редагування категорії та товару з валідацією
- [x] Статистика: графік кількості товарів по категоріях, найдорожчі товари, низький запас
- [x] Обробка помилок (напр. дубль назви категорії) з повідомленням у SnackBar
- [x] 6 автотестів (схема, CRUD, UNIQUE, каскад, JOIN, агрегати)

## Запуск

Потрібен Flutter SDK 3.x.

```powershell
git clone https://github.com/TralalelaTralala/PH10.git
cd PH10
flutter pub get
flutter run
```

На першому екрані натисніть **«Завантажити демо-дані»** (5 категорій, 13 товарів).

- Android / iOS: стандартний `sqflite`, файл `catalog.db` у папці баз даних додатку.
- Web (`flutter run -d chrome`): SQLite у WebAssembly через `sqflite_common_ffi_web`.
- Тести: `flutter test` (`sqflite_common_ffi`, база в памʼяті).

## Технічні деталі

**Пакети:** `sqflite`, `path`, `sqflite_common_ffi_web`, `fl_chart`, `intl`, `flutter_localizations`,
`sqflite_common_ffi` (тести).

**Архітектура**

```
lib/
├── main.dart                       # відкриття БД при старті, MaterialApp
├── models/models.dart              # Category, Product + результати JOIN
├── data/
│   ├── catalog_database.dart       # Singleton CatalogDatabase: схема, FK, індекс
│   ├── catalog_repository.dart     # CatalogRepository: CRUD, JOIN, агрегати
│   ├── db_factory_stub.dart        # фабрика БД для мобільних
│   └── db_factory_web.dart         # фабрика БД для web
├── screens/
│   ├── categories_screen.dart      # список категорій
│   ├── products_screen.dart        # товари категорії, сортування, зміна цін
│   ├── all_products_screen.dart    # усі товари (INNER JOIN), пошук
│   ├── statistics_screen.dart      # графік і статистика
│   └── forms.dart                  # форми категорії та товару
└── widgets/common.dart             # аватар категорії, бейдж залишку, діалоги
```

**Схема БД**

```sql
CREATE TABLE categories (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL UNIQUE,
  description TEXT
);
CREATE TABLE products (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  price REAL NOT NULL CHECK (price >= 0),
  categoryId INTEGER NOT NULL,
  stock INTEGER NOT NULL CHECK (stock >= 0),
  createdAt TEXT NOT NULL,
  FOREIGN KEY (categoryId) REFERENCES categories (id) ON DELETE CASCADE
);
CREATE INDEX idx_categoryId ON products (categoryId);
```

## Труднощі та рішення

| Проблема | Рішення |
|----------|---------|
| SQLite за замовчуванням не виконує FOREIGN KEY, каскад не працював би | `PRAGMA foreign_keys = ON` в `onConfigure` |
| Порожні категорії зникали б з підрахунку | `LEFT JOIN` замість `INNER JOIN`, `COUNT(p.id)` дає 0 |
| `LIKE` у SQLite не враховує регістр кирилиці («книг» не знаходило «Книги») | Пошук після `INNER JOIN` фільтрується в Dart через `toLowerCase()` |
| Найдорожчий товар разом з назвою в одному `GROUP BY` | У SQLite колонки поруч з `MAX()` беруться з рядка з максимумом |
| Дубль назви категорії давав сиру помилку SQLite | Помилки `UNIQUE` / `FOREIGN KEY` / `CHECK` перекладаються в зрозумілі повідомлення |
| Після множення ціни виходили довгі дроби | `ROUND(price * ?, 2)` у запиті |
| `sqflite` не працює у браузері (для запису демо) | Умовний імпорт: на web `sqflite_common_ffi_web` |

## Посилання

- Відео: https://github.com/TralalelaTralala/PH10/blob/main/demo/demo.webm

## 🤖 Декларація використання ШІ

- **Інструмент:** ChatGPT.
- **Мета використання:** ChatGPT підготував текст звіту про застосунок «Каталог продуктів», пояснення схеми SQLite, JOIN-запитів і технічних рішень, а також надавав окремі консультації щодо Flutter/Dart.
- **Текстовий запит:** «Допоможи підготувати звіт до Flutter-застосунку “Каталог продуктів”: опиши схему SQLite, зв’язки категорій і товарів, CRUD-операції, JOIN-запити, статистику та труднощі розробки з рішеннями».
- **Фрагменти згенерованого контенту:** Текст звіту в цьому README: опис застосунку, перелік функцій, схема бази даних, приклади SQL-запитів, технічні пояснення та розділ «Труднощі та рішення».
- **Власне доопрацювання та перевірка:** Самостійно розробив основну частину застосунку, реалізував роботу з категоріями й товарами, адаптував матеріали до власного коду, перевірив CRUD-операції, JOIN-запити, сортування, статистику та тести, після чого виправив виявлені помилки.
