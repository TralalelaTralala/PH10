import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'data/catalog_database.dart';
import 'screens/categories_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('uk');
  Object? error;
  try {
    await CatalogDatabase.instance.database; // відкриття БД при старті
  } catch (e) {
    error = e;
  }
  runApp(CatalogApp(initError: error));
}

class CatalogApp extends StatelessWidget {
  final Object? initError;
  const CatalogApp({super.key, this.initError});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Каталог продуктів',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal), useMaterial3: true),
        locale: const Locale('uk'),
        supportedLocales: const [Locale('uk'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: initError == null
            ? const CategoriesScreen()
            : Scaffold(body: Center(child: Text('Не вдалося відкрити БД:\n$initError', textAlign: TextAlign.center))),
      );
}
