import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppUser {
  final int id;
  final String name;
  final String username;
  const AppUser({required this.id, required this.name, required this.username});
}

class AppDatabase {
  AppDatabase._();
  static final instance = AppDatabase._();
  Database? _db;

  Future<Database> get database async => _db ??= await _open();
  String _hash(String value) => sha256.convert(utf8.encode(value)).toString();

  Future<void> checkpointAndClose() async {
    final db = _db;
    if (db == null) return;
    await db.rawQuery('PRAGMA wal_checkpoint(FULL)');
    await db.close();
    _db = null;
  }

  Future<Database> _open() async {
    final dbPath = join(await getDatabasesPath(), 'akmal_exchange.db');
    return openDatabase(
      dbPath,
      version: 3,
      onCreate: (db, _) async {
        await db.execute('''CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
        username TEXT NOT NULL UNIQUE, password_hash TEXT NOT NULL,
        created_at TEXT NOT NULL)''');
        await db.execute('''CREATE TABLE customers(
        id INTEGER PRIMARY KEY AUTOINCREMENT, id_number TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL, address TEXT NOT NULL DEFAULT '',
        phone TEXT NOT NULL DEFAULT '',
        first_seen TEXT NOT NULL, last_visit TEXT NOT NULL)''');
        await db.execute(
          '''CREATE TABLE transactions(
        id INTEGER PRIMARY KEY AUTOINCREMENT, receipt_number TEXT NOT NULL UNIQUE,
        date TEXT NOT NULL, customer_id INTEGER NOT NULL, currency TEXT NOT NULL,
        euro_amount REAL NOT NULL, rate REAL NOT NULL, foreign_amount REAL NOT NULL,
        fee REAL NOT NULL DEFAULT 0, notes TEXT NOT NULL DEFAULT '', user_id INTEGER NOT NULL,
        FOREIGN KEY(customer_id) REFERENCES customers(id), FOREIGN KEY(user_id) REFERENCES users(id))''',
        );
        await _createCurrencies(db);
        await db.insert('users', {
          'name': 'Administrator',
          'username': 'admin',
          'password_hash': _hash('admin123'),
          'created_at': DateTime.now().toIso8601String(),
        });
      },
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) await _createCurrencies(db);
        if (oldVersion < 3) {
          await db.execute(
            "ALTER TABLE customers ADD COLUMN phone TEXT NOT NULL DEFAULT ''",
          );
        }
      },
    );
  }

  static Future<void> _createCurrencies(DatabaseExecutor db) async {
    await db.execute('''CREATE TABLE currencies(
      id INTEGER PRIMARY KEY AUTOINCREMENT, code TEXT NOT NULL UNIQUE,
      name TEXT NOT NULL, symbol TEXT NOT NULL DEFAULT '',
      rate REAL NOT NULL, created_at TEXT NOT NULL)''');
    final now = DateTime.now().toIso8601String();
    const defaults = [
      ('USD', 'US Dollar', r'$', 1.16),
      ('GBP', 'British Pound', '£', 0.87),
      ('MAD', 'Moroccan Dirham', 'د.م.', 10.75),
      ('PKR', 'Pakistani Rupee', '₨', 350.0),
      ('INR', 'Indian Rupee', '₹', 100.0),
      ('CNY', 'Chinese Yuan', '¥', 8.4),
      ('CHF', 'Swiss Franc', 'CHF', 0.93),
      ('TRY', 'Turkish Lira', '₺', 46.0),
      ('JPY', 'Japanese Yen', '¥', 170.0),
    ];
    for (final currency in defaults) {
      await db.insert('currencies', {
        'code': currency.$1,
        'name': currency.$2,
        'symbol': currency.$3,
        'rate': currency.$4,
        'created_at': now,
      });
    }
  }

  Future<List<Map<String, Object?>>> currencies({String search = ''}) async {
    final db = await database;
    final query = '%${search.trim()}%';
    return db.query(
      'currencies',
      where: search.trim().isEmpty ? null : 'code LIKE ? OR name LIKE ?',
      whereArgs: search.trim().isEmpty ? null : [query, query],
      orderBy: 'name COLLATE NOCASE ASC, code COLLATE NOCASE ASC',
    );
  }

  Future<void> saveCurrency({
    int? id,
    required String code,
    required String name,
    required String symbol,
    required double rate,
  }) async {
    final db = await database;
    final values = {
      'code': code.trim().toUpperCase(),
      'name': name.trim(),
      'symbol': symbol.trim(),
      'rate': rate,
      'created_at': DateTime.now().toIso8601String(),
    };
    if (id == null) {
      await db.insert('currencies', values);
    } else {
      values.remove('created_at');
      await db.update('currencies', values, where: 'id=?', whereArgs: [id]);
    }
  }

  Future<void> deleteCurrency(int id) async {
    final db = await database;
    await db.delete('currencies', where: 'id=?', whereArgs: [id]);
  }

  Future<AppUser?> login(String username, String password) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'LOWER(username) = ? AND password_hash = ?',
      whereArgs: [username.trim().toLowerCase(), _hash(password)],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return AppUser(
      id: r['id'] as int,
      name: r['name'] as String,
      username: r['username'] as String,
    );
  }

  Future<AppUser> register(
    String name,
    String username,
    String password,
  ) async {
    final db = await database;
    final id = await db.insert('users', {
      'name': name.trim(),
      'username': username.trim().toLowerCase(),
      'password_hash': _hash(password),
      'created_at': DateTime.now().toIso8601String(),
    });
    return AppUser(
      id: id,
      name: name.trim(),
      username: username.trim().toLowerCase(),
    );
  }

  Future<List<Map<String, Object?>>> transactions({String search = ''}) async {
    final db = await database;
    final q = '%${search.trim()}%';
    return db.rawQuery(
      '''SELECT t.*, c.name customer_name, c.id_number, c.address, c.phone
      FROM transactions t JOIN customers c ON c.id=t.customer_id
      WHERE ?='' OR c.name LIKE ? OR c.id_number LIKE ? OR t.receipt_number LIKE ? OR t.currency LIKE ?
      ORDER BY t.date DESC''',
      [search.trim(), q, q, q, q],
    );
  }

  Future<List<Map<String, Object?>>> customers({String search = ''}) async {
    final db = await database;
    final q = '%${search.trim()}%';
    return db.rawQuery(
      '''SELECT c.*, COUNT(t.id) tx_count, COALESCE(SUM(t.euro_amount),0) volume
      FROM customers c LEFT JOIN transactions t ON t.customer_id=c.id
      WHERE ?='' OR c.name LIKE ? OR c.id_number LIKE ? OR c.phone LIKE ?
      GROUP BY c.id ORDER BY c.last_visit DESC''',
      [search.trim(), q, q, q],
    );
  }

  Future<Map<String, Object?>?> customerByIdNumber(String idNumber) async {
    final db = await database;
    final rows = await db.query(
      'customers',
      where: 'UPPER(id_number) = ?',
      whereArgs: [idNumber.trim().toUpperCase()],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, Object?>> saveExchange({
    required AppUser user,
    required String idNumber,
    required String name,
    required String address,
    required String phone,
    required String currency,
    required double foreignAmount,
    required double rate,
    required String notes,
  }) async {
    final db = await database;
    return db.transaction((txn) async {
      final now = DateTime.now();
      final existing = await txn.query(
        'customers',
        where: 'UPPER(id_number)=?',
        whereArgs: [idNumber.toUpperCase()],
      );
      int customerId;
      if (existing.isEmpty) {
        customerId = await txn.insert('customers', {
          'id_number': idNumber.toUpperCase(),
          'name': name,
          'address': address,
          'phone': phone,
          'first_seen': now.toIso8601String(),
          'last_visit': now.toIso8601String(),
        });
      } else {
        customerId = existing.first['id'] as int;
        await txn.update(
          'customers',
          {
            'name': name,
            'address': address,
            'phone': phone,
            'last_visit': now.toIso8601String(),
          },
          where: 'id=?',
          whereArgs: [customerId],
        );
      }
      final count =
          Sqflite.firstIntValue(
            await txn.rawQuery('SELECT COUNT(*) FROM transactions'),
          ) ??
          0;
      final receipt =
          'CE${now.year.toString().substring(2)}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}${(count + 1).toString().padLeft(4, '0')}';
      final euroAmount = double.parse(
        (foreignAmount / rate).toStringAsFixed(2),
      );
      await txn.insert('transactions', {
        'receipt_number': receipt,
        'date': now.toIso8601String(),
        'customer_id': customerId,
        'currency': currency,
        'euro_amount': euroAmount,
        'rate': rate,
        'foreign_amount': foreignAmount,
        'fee': 0,
        'notes': notes,
        'user_id': user.id,
      });
      return {
        'receipt_number': receipt,
        'date': now.toIso8601String(),
        'customer_name': name,
        'id_number': idNumber.toUpperCase(),
        'address': address,
        'phone': phone,
        'currency': currency,
        'euro_amount': euroAmount,
        'rate': rate,
        'foreign_amount': foreignAmount,
        'fee': 0,
        'notes': notes,
      };
    });
  }
}
