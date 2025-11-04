// lib/services/database_helper.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:hss/models/customer.dart';
import 'package:hss/models/supervisor.dart';
import 'package:hss/models/expense.dart';
import 'package:hss/utils/helpers.dart'; // For Helpers.formatDate

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() {
    return _instance;
  }

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDb();
    return _database!;
  }

  Future<Database> _initDb() async {
    String path = join(await getDatabasesPath(), 'hss_database.db');
    return await openDatabase(
      path,
      version: 5, // Version updated to 5 for lastRemindedDate in customers table
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  void _onCreate(Database db, int version) async {
    // Customers Table (lastRemindedDate column added)
    await db.execute('''
      CREATE TABLE customers(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        phone TEXT,
        address TEXT,
        panels INTEGER,
        charges REAL,
        city TEXT,
        visitDate TEXT,
        shift TEXT,
        supervisorName TEXT,
        supervisorPhone TEXT,
        supervisorCharges REAL,
        laborName TEXT,
        status TEXT,
        comment TEXT,
        lastCleanedDate TEXT,
        lastRemindedDate TEXT
      )
    ''');

    // Supervisors Table
    await db.execute('''
      CREATE TABLE supervisors(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        phone TEXT
      )
    ''');

    // Expenses Table
    await db.execute('''
      CREATE TABLE expenses(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        description TEXT,
        amount REAL,
        date TEXT
      )
    ''');

    // Cities Table
    await db.execute('''
      CREATE TABLE cities(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT UNIQUE
      )
    ''');
  }

  void _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add supervisorCharges to customers table
      await db.execute('ALTER TABLE customers ADD COLUMN supervisorCharges REAL DEFAULT 0.0;');
    }
    if (oldVersion < 3) {
      // Add laborName to customers table
      await db.execute('ALTER TABLE customers ADD COLUMN laborName TEXT;');
    }
    if (oldVersion < 4) {
      // Add status and comment to customers table
      await db.execute('ALTER TABLE customers ADD COLUMN status TEXT DEFAULT "Scheduled";');
      await db.execute('ALTER TABLE customers ADD COLUMN comment TEXT;');
    }
    if (oldVersion < 5) {
      // Add lastCleanedDate and lastRemindedDate to customers table
      await db.execute('ALTER TABLE customers ADD COLUMN lastCleanedDate TEXT;');
      await db.execute('ALTER TABLE customers ADD COLUMN lastRemindedDate TEXT;');
    }
    // Agar future mein aur upgrades ki zaroorat ho to yahan add karein
  }

  // Customer Operations
  Future<int> insertCustomer(Customer customer) async {
    Database db = await database;
    return await db.insert('customers', customer.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Customer>> getCustomers({String? city, String? searchQuery}) async {
    Database db = await database;
    List<Map<String, dynamic>> maps;
    String whereClause = '';
    List<dynamic> whereArgs = [];

    if (city != null && city != 'All Cities') {
      whereClause += 'city = ?';
      whereArgs.add(city);
    }

    if (searchQuery != null && searchQuery.isNotEmpty) {
      String searchPattern = '%${searchQuery.toLowerCase()}%';
      if (whereClause.isNotEmpty) {
        whereClause += ' AND ';
      }
      whereClause += '(LOWER(name) LIKE ? OR LOWER(phone) LIKE ? OR LOWER(address) LIKE ?)';
      whereArgs.addAll([searchPattern, searchPattern, searchPattern]);
    }

    if (whereClause.isNotEmpty) {
      maps = await db.query('customers', where: whereClause, whereArgs: whereArgs, orderBy: 'name ASC');
    } else {
      maps = await db.query('customers', orderBy: 'name ASC');
    }

    return List.generate(maps.length, (i) {
      return Customer.fromMap(maps[i]);
    });
  }

  Future<int> updateCustomer(Customer customer) async {
    Database db = await database;
    return await db.update(
      'customers',
      customer.toMap(),
      where: 'id = ?',
      whereArgs: [customer.id],
    );
  }

  Future<int> deleteCustomer(int id) async {
    Database db = await database;
    return await db.delete(
      'customers',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // New: Get total number of customers
  Future<int> getCustomersCount({String? city}) async {
    Database db = await database;
    String whereClause = '';
    List<dynamic> whereArgs = [];

    if (city != null && city != 'All Cities') {
      whereClause += 'WHERE city = ?';
      whereArgs.add(city);
    }

    final List<Map<String, dynamic>> result = await db.rawQuery(
      'SELECT COUNT(*) FROM customers $whereClause',
      whereArgs,
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }


  // Supervisor Operations
  Future<int> insertSupervisor(Supervisor supervisor) async {
    Database db = await database;
    return await db.insert('supervisors', supervisor.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Supervisor>> getSupervisors() async {
    Database db = await database;
    final List<Map<String, dynamic>> maps = await db.query('supervisors', orderBy: 'name ASC');
    return List.generate(maps.length, (i) {
      return Supervisor.fromMap(maps[i]);
    });
  }

  Future<int> updateSupervisor(Supervisor supervisor) async {
    Database db = await database;
    return await db.update(
      'supervisors',
      supervisor.toMap(),
      where: 'id = ?',
      whereArgs: [supervisor.id],
    );
  }

  Future<int> deleteSupervisor(int id) async {
    Database db = await database;
    return await db.delete(
      'supervisors',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Expense Operations
  Future<int> insertExpense(Expense expense) async {
    Database db = await database;
    return await db.insert('expenses', expense.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Expense>> getExpenses() async {
    Database db = await database;
    final List<Map<String, dynamic>> maps = await db.query('expenses', orderBy: 'date DESC, id DESC');
    return List.generate(maps.length, (i) {
      return Expense.fromMap(maps[i]);
    });
  }

  Future<int> updateExpense(Expense expense) async {
    Database db = await database;
    return await db.update(
      'expenses',
      expense.toMap(),
      where: 'id = ?',
      whereArgs: [expense.id],
    );
  }

  Future<int> deleteExpense(int id) async {
    Database db = await database;
    return await db.delete(
      'expenses',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // City Operations
  Future<int> insertCity(String cityName) async {
    Database db = await database;
    return await db.insert(
      'cities',
      {'name': cityName},
      conflictAlgorithm: ConflictAlgorithm.ignore, // Ignore if city already exists
    );
  }

  Future<List<String>> getCities() async {
    Database db = await database;
    final List<Map<String, dynamic>> maps = await db.query('cities', orderBy: 'name ASC');
    return List.generate(maps.length, (i) {
      return maps[i]['name'] as String;
    });
  }

  Future<int> deleteCity(String cityName) async {
    Database db = await database;
    return await db.delete(
      'cities',
      where: 'name = ?',
      whereArgs: [cityName],
    );
  }

  // Daily Visits and History Counts
  Future<List<Customer>> getTodayVisits(String date, {String? city}) async {
    Database db = await database;
    String whereClause = 'visitDate = ?';
    List<dynamic> whereArgs = [date];

    if (city != null && city != 'All Cities') {
      whereClause += ' AND city = ?';
      whereArgs.add(city);
    }

    final List<Map<String, dynamic>> maps = await db.query(
      'customers',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'shift ASC, name ASC',
    );
    return List.generate(maps.length, (i) {
      return Customer.fromMap(maps[i]);
    });
  }

  Future<int> getTodayVisitsCount(String date, {String? city}) async {
    Database db = await database;
    String whereClause = 'WHERE visitDate = ?';
    List<dynamic> whereArgs = [date];

    if (city != null && city != 'All Cities') {
      whereClause += ' AND city = ?';
      whereArgs.add(city);
    }

    final List<Map<String, dynamic>> result = await db.rawQuery(
      'SELECT COUNT(*) FROM customers $whereClause',
      whereArgs,
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getTodayPanelsCount(String date, {String? city}) async {
    Database db = await database;
    String whereClause = 'WHERE visitDate = ?';
    List<dynamic> whereArgs = [date];

    if (city != null && city != 'All Cities') {
      whereClause += ' AND city = ?';
      whereArgs.add(city);
    }

    final List<Map<String, dynamic>> result = await db.rawQuery(
      'SELECT SUM(panels) FROM customers $whereClause',
      whereArgs,
    );
    return (result.first['SUM(panels)'] as num?)?.toInt() ?? 0;
  }

  Future<int> getTotalVisitsHistoryCount({String? city}) async {
    Database db = await database;
    String whereClause = '';
    List<dynamic> whereArgs = [];

    if (city != null && city != 'All Cities') {
      whereClause += 'WHERE city = ?';
      whereArgs.add(city);
    }

    final List<Map<String, dynamic>> result = await db.rawQuery(
      'SELECT COUNT(*) FROM customers $whereClause',
      whereArgs,
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getTotalPanelsHistoryCount({String? city}) async {
    Database db = await database;
    String whereClause = '';
    List<dynamic> whereArgs = [];

    if (city != null && city != 'All Cities') {
      whereClause += 'WHERE city = ?';
      whereArgs.add(city);
    }

    final List<Map<String, dynamic>> result = await db.rawQuery(
      'SELECT SUM(panels) FROM customers $whereClause',
      whereArgs,
    );
    return (result.first['SUM(panels)'] as num?)?.toInt() ?? 0;
  }

  Future<Map<String, List<Customer>>> getCustomersGroupedByDate({String? searchQuery, String? city}) async {
    Database db = await database;
    List<Map<String, dynamic>> maps;
    String whereClause = '';
    List<dynamic> whereArgs = [];

    if (city != null && city != 'All Cities') {
      whereClause += 'city = ?';
      whereArgs.add(city);
    }

    if (searchQuery != null && searchQuery.isNotEmpty) {
      String searchPattern = '%${searchQuery.toLowerCase()}%';
      if (whereClause.isNotEmpty) {
        whereClause += ' AND ';
      }
      whereClause += '(LOWER(name) LIKE ? OR LOWER(phone) LIKE ? OR LOWER(address) LIKE ?)';
      whereArgs.addAll([searchPattern, searchPattern, searchPattern]);
    }

    if (whereClause.isNotEmpty) {
      maps = await db.query('customers', where: whereClause, whereArgs: whereArgs, orderBy: 'visitDate DESC, shift ASC, name ASC');
    } else {
      maps = await db.query('customers', orderBy: 'visitDate DESC, shift ASC, name ASC');
    }

    Map<String, List<Customer>> groupedCustomers = {};
    for (var map in maps) {
      Customer customer = Customer.fromMap(map);
      if (!groupedCustomers.containsKey(customer.visitDate)) {
        groupedCustomers[customer.visitDate] = [];
      }
      groupedCustomers[customer.visitDate]!.add(customer);
    }
    return groupedCustomers;
  }

  Future<List<Customer>> getCustomersForReminders({String? searchQuery}) async {
    Database db = await database;
    String whereClause = "status = 'Completed'"; // Sirf completed customers ko reminders ke liye dekhein
    List<dynamic> whereArgs = [];

    if (searchQuery != null && searchQuery.isNotEmpty) {
      String searchPattern = '%${searchQuery.toLowerCase()}%';
      whereClause += ' AND (LOWER(name) LIKE ? OR LOWER(phone) LIKE ? OR LOWER(address) LIKE ?)';
      whereArgs.addAll([searchPattern, searchPattern, searchPattern]);
    }

    final List<Map<String, dynamic>> maps = await db.query(
      'customers',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: 'lastCleanedDate ASC, name ASC', // Oldest cleaned date first
    );

    return List.generate(maps.length, (i) {
      return Customer.fromMap(maps[i]);
    });
  }

  Future<int> getCustomersForRemindersCount() async {
    Database db = await database;
    final List<Map<String, dynamic>> result = await db.rawQuery(
      "SELECT COUNT(*) FROM customers WHERE status = 'Completed'",
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }


  // Finance Data
  Future<double> getTotalIncome() async {
    Database db = await database;
    final List<Map<String, dynamic>> result = await db.rawQuery(
      "SELECT SUM(charges) FROM customers WHERE status = 'Completed'",
    );
    return (result.first['SUM(charges)'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getTotalExpenses() async {
    Database db = await database;
    final List<Map<String, dynamic>> result = await db.rawQuery(
      "SELECT SUM(amount) FROM expenses",
    );
    return (result.first['SUM(amount)'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getTotalSupervisorCharges() async {
    Database db = await database;
    final List<Map<String, dynamic>> result = await db.rawQuery(
      "SELECT SUM(supervisorCharges) FROM customers WHERE status = 'Completed'",
    );
    return (result.first['SUM(supervisorCharges)'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getMonthlyIncome(int year, int month) async {
    Database db = await database;
    String monthString = month.toString().padLeft(2, '0');
    final List<Map<String, dynamic>> result = await db.rawQuery(
      "SELECT SUM(charges) FROM customers WHERE status = 'Completed' AND STRFTIME('%Y-%m', visitDate) = ?",
      ['$year-$monthString'],
    );
    return (result.first['SUM(charges)'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getMonthlyExpenses(int year, int month) async {
    Database db = await database;
    String monthString = month.toString().padLeft(2, '0');
    final List<Map<String, dynamic>> result = await db.rawQuery(
      "SELECT SUM(amount) FROM expenses WHERE STRFTIME('%Y-%m', date) = ?",
      ['$year-$monthString'],
    );
    return (result.first['SUM(amount)'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getMonthlySupervisorCharges(int year, int month) async {
    Database db = await database;
    String monthString = month.toString().padLeft(2, '0');
    final List<Map<String, dynamic>> result = await db.rawQuery(
      "SELECT SUM(supervisorCharges) FROM customers WHERE STRFTIME('%Y-%m', visitDate) = ?",
      ['$year-$monthString'],
    );
    return (result.first['SUM(supervisorCharges)'] as num?)?.toDouble() ?? 0.0;
  }

  // New: Get Today's Income
  Future<double> getTodayIncome(String date) async {
    Database db = await database;
    final List<Map<String, dynamic>> result = await db.rawQuery(
      "SELECT SUM(charges) FROM customers WHERE status = 'Completed' AND visitDate = ?",
      [date],
    );
    return (result.first['SUM(charges)'] as num?)?.toDouble() ?? 0.0;
  }

  // New: Get Today's Expenses
  Future<double> getTodayExpenses(String date) async {
    Database db = await database;
    final List<Map<String, dynamic>> result = await db.rawQuery(
      "SELECT SUM(amount) FROM expenses WHERE date = ?",
      [date],
    );
    return (result.first['SUM(amount)'] as num?)?.toDouble() ?? 0.0;
  }

  // New: Get Today's Supervisor Charges
  Future<double> getTodaySupervisorCharges(String date) async {
    Database db = await database;
    final List<Map<String, dynamic>> result = await db.rawQuery(
      "SELECT SUM(supervisorCharges) FROM customers WHERE status = 'Completed' AND visitDate = ?",
      [date],
    );
    return (result.first['SUM(supervisorCharges)'] as num?)?.toDouble() ?? 0.0;
  }
}