import 'package:sqflite/sqflite.dart' show DatabaseFactory;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Web: SQLite у WebAssembly (web/sqlite3.wasm + web/sqflite_sw.js).
DatabaseFactory platformDatabaseFactory() => databaseFactoryFfiWeb;
