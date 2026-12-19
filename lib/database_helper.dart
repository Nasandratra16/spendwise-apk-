import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'models.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  DatabaseHelper._();

  static Database? _database;
  static bool _factoryInitialized = false;
  static String? _customPath;

  static void setTestDatabasePath(String? path) {
    _customPath = path;
    _database = null;
  }

  static Future<void> initDatabaseFactory() async {
    if (_factoryInitialized) return;

    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWebNoWebWorker;
    } else if (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    _factoryInitialized = true;
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDb();
    return _database!;
  }

  Future<Database> _initDb() async {
    await initDatabaseFactory();

    if (_customPath != null) {
      return openDatabase(
        _customPath!,
        version: 2,
        onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );
    }

    if (kIsWeb) {
      return openDatabase(
        'spendwise.db',
        version: 2,
        onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );
    }

    final dbDir = await getDatabasesPath();
    final path = join(dbDir, 'spendwise.db');

    return openDatabase(
      path,
      version: 2,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE utilisateurs (
        id_utilisateur INTEGER PRIMARY KEY AUTOINCREMENT,
        nom TEXT NOT NULL,
        prenom TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        mot_de_passe TEXT NOT NULL,
        date_creation TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id_categorie INTEGER PRIMARY KEY AUTOINCREMENT,
        nom_categorie TEXT NOT NULL UNIQUE,
        description TEXT,
        icone INTEGER NOT NULL,
        couleur INTEGER NOT NULL,
        est_defaut INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE depenses (
        id_depense INTEGER PRIMARY KEY AUTOINCREMENT,
        montant REAL NOT NULL CHECK (montant > 0),
        date_depense TEXT NOT NULL,
        description TEXT,
        id_utilisateur INTEGER NOT NULL,
        id_categorie INTEGER NOT NULL,
        FOREIGN KEY (id_utilisateur) REFERENCES utilisateurs (id_utilisateur) ON DELETE CASCADE,
        FOREIGN KEY (id_categorie) REFERENCES categories (id_categorie)
      )
    ''');

    await db.execute('''
      CREATE TABLE budgets (
        id_budget INTEGER PRIMARY KEY AUTOINCREMENT,
        montant_budget REAL NOT NULL CHECK (montant_budget > 0),
        revenu_mensuel REAL NOT NULL DEFAULT 0 CHECK (revenu_mensuel >= 0),
        mois INTEGER NOT NULL CHECK (mois BETWEEN 1 AND 12),
        annee INTEGER NOT NULL,
        id_utilisateur INTEGER NOT NULL,
        UNIQUE (id_utilisateur, mois, annee),
        FOREIGN KEY (id_utilisateur) REFERENCES utilisateurs (id_utilisateur) ON DELETE CASCADE
      )
    ''');

    await _createRevenusTable(db);

    final seed = [
      Categorie(nom: 'Alimentation', description: 'Courses et repas', iconeCode: 0xe59c, couleurValue: 0xFF4CAF50, estDefaut: true),
      Categorie(nom: 'Transport', description: 'Déplacements', iconeCode: 0xe531, couleurValue: 0xFFF5A623, estDefaut: true),
      Categorie(nom: 'Logement', description: 'Loyer et charges', iconeCode: 0xe88a, couleurValue: 0xFF8D6E63, estDefaut: true),
      Categorie(nom: 'Santé', description: 'Pharmacie et soins', iconeCode: 0xe548, couleurValue: 0xFFE57373, estDefaut: true),
      Categorie(nom: 'Études', description: 'Scolarité et fournitures', iconeCode: 0xe865, couleurValue: 0xFF9575CD, estDefaut: true),
      Categorie(nom: 'Loisirs', description: 'Sorties et divertissements', iconeCode: 0xea28, couleurValue: 0xFF4FC3F7, estDefaut: true),
      Categorie(nom: 'Factures', description: 'Électricité, eau, internet', iconeCode: 0xef6b, couleurValue: 0xFF7986CB, estDefaut: true),
      Categorie(nom: 'Autres', description: 'Dépenses imprévues', iconeCode: 0xe5d3, couleurValue: 0xFF90A4AE, estDefaut: true),
    ];

    for (final cat in seed) {
      await db.insert('categories', cat.toMap());
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createRevenusTable(db);
    }
  }

  Future<void> _createRevenusTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS revenus (
        id_revenu INTEGER PRIMARY KEY AUTOINCREMENT,
        montant REAL NOT NULL CHECK (montant > 0),
        date_revenu TEXT NOT NULL,
        description TEXT,
        id_utilisateur INTEGER NOT NULL,
        FOREIGN KEY (id_utilisateur) REFERENCES utilisateurs (id_utilisateur) ON DELETE CASCADE
      )
    ''');
  }
}