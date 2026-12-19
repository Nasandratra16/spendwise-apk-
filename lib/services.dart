import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'currency_service.dart';
import 'database_helper.dart';
import 'models.dart';

class Validators {
  static final _emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$');

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return "L'adresse e-mail est obligatoire.";
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return 'Adresse e-mail invalide.';
    }
    return null;
  }

  static String? requiredText(String? value, String champ) {
    if (value == null || value.trim().isEmpty) {
      return '$champ est obligatoire.';
    }
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.length < 6) {
      return 'Le mot de passe doit contenir au moins 6 caractères.';
    }
    return null;
  }

  static String? montant(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Le montant est obligatoire.';
    }
    final cleaned = value
        .replaceAll(',', '.')
        .replaceAll(' ', '')
        .replaceAll('\u00a0', '');
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed <= 0) {
      return 'Le montant doit être strictement positif.';
    }
    return null;
  }

  static double parseMontant(String value) {
    final cleaned = value
        .replaceAll(',', '.')
        .replaceAll(' ', '')
        .replaceAll('\u00a0', '');
    return double.parse(cleaned);
  }
}

class PasswordHasher {
  static String hashPassword(String password, {String? salt}) {
    final s = salt ?? DateTime.now().microsecondsSinceEpoch.toString();
    final bytes = utf8.encode('$s::$password');
    final digest = sha256.convert(bytes);
    return '$s\$${digest.toString()}';
  }

  static bool verifyPassword(String password, String stored) {
    final parts = stored.split(r'$');
    if (parts.length != 2) return false;
    final bytes = utf8.encode('${parts[0]}::$password');
    return sha256.convert(bytes).toString() == parts[1];
  }
}

class SessionService {
  static int? _currentUserId;

  static int? get currentUserId => _currentUserId;
  static bool get darkMode => CurrencyService.instance.darkMode;
  static String get currencyCode => CurrencyService.instance.displayCode;
  static String get currency => CurrencyService.instance.displaySymbol;

  static Future<void> setCurrency(String codeOrSymbol) async {
    String targetCode = codeOrSymbol;
    final match = CurrencyService.supportedCurrencies.where(
      (c) => c.code == codeOrSymbol || c.symbol == codeOrSymbol,
    );
    if (match.isNotEmpty) {
      targetCode = match.first.code;
    }
    await CurrencyService.instance.setDisplayCurrency(targetCode);
  }

  static Future<void> setDarkMode(bool value) async {
    await CurrencyService.instance.setDarkMode(value);
  }

  static Future<void> loadPreferences() async {
    await CurrencyService.instance.loadDarkMode();
  }

  static void setUser(int? id) => _currentUserId = id;
  static void clear() => _currentUserId = null;
}

class AuthService {
  static Future<void> seedDefaultAccount() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('utilisateurs', limit: 1);
    if (rows.isNotEmpty) return;

    await register(
      nom: 'Test',
      prenom: 'Utilisateur',
      email: 'test@spendwise.com',
      password: 'test123',
    );
  }

  static Future<Utilisateur> register({
    required String nom,
    required String prenom,
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (Validators.email(cleanEmail) != null) {
      throw Exception('Adresse e-mail invalide.');
    }
    if (Validators.password(password) != null) {
      throw Exception('Mot de passe trop court (6 caractères minimum).');
    }

    final db = await DatabaseHelper.instance.database;
    final existing = await db.query(
      'utilisateurs',
      where: 'email = ?',
      whereArgs: [cleanEmail],
    );
    if (existing.isNotEmpty) {
      throw Exception('Cette adresse e-mail est déjà utilisée.');
    }

    final user = Utilisateur(
      nom: nom.trim(),
      prenom: prenom.trim(),
      email: cleanEmail,
      motDePasseHash: PasswordHasher.hashPassword(password),
      dateCreation: DateTime.now().toIso8601String(),
    );

    final id = await db.insert('utilisateurs', user.toMap());
    return Utilisateur(
      id: id,
      nom: user.nom,
      prenom: user.prenom,
      email: user.email,
      motDePasseHash: user.motDePasseHash,
      dateCreation: user.dateCreation,
    );
  }

  static Future<Utilisateur> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'utilisateurs',
      where: 'email = ?',
      whereArgs: [cleanEmail],
    );

    if (rows.isEmpty) {
      throw Exception('E-mail ou mot de passe incorrect.');
    }
    final user = Utilisateur.fromMap(rows.first);
    if (!PasswordHasher.verifyPassword(password, user.motDePasseHash)) {
      throw Exception('E-mail ou mot de passe incorrect.');
    }

    SessionService.setUser(user.id);
    return user;
  }

  static void logout() => SessionService.clear();
}

class CategoryService {
  static Future<List<Categorie>> getAll() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('categories', orderBy: 'id_categorie ASC');
    return rows.map((e) => Categorie.fromMap(e)).toList();
  }

  static Future<Categorie> add(String nom) async {
    final clean = nom.trim();
    if (clean.isEmpty) throw Exception('Le nom est obligatoire.');
    final db = await DatabaseHelper.instance.database;
    final existing = await db.query(
      'categories',
      where: 'LOWER(nom_categorie) = ?',
      whereArgs: [clean.toLowerCase()],
    );
    if (existing.isNotEmpty) {
      throw Exception('Cette catégorie existe déjà.');
    }

    final cat = Categorie(
      nom: clean,
      description: 'Catégorie personnalisée',
      iconeCode: 0xe5d3,
      couleurValue: 0xFF5F9E96,
      estDefaut: false,
    );
    final id = await db.insert('categories', cat.toMap());
    return Categorie(
      id: id,
      nom: cat.nom,
      description: cat.description,
      iconeCode: cat.iconeCode,
      couleurValue: cat.couleurValue,
      estDefaut: cat.estDefaut,
    );
  }

  static Future<void> delete(int id) async {
    final db = await DatabaseHelper.instance.database;
    final used = await db.query(
      'depenses',
      where: 'id_categorie = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (used.isNotEmpty) {
      throw Exception('Impossible de supprimer : des dépenses utilisent cette catégorie.');
    }
    await db.delete('categories', where: 'id_categorie = ?', whereArgs: [id]);
  }
}

class ExpenseService {
  static Future<Depense> add({
    required int idUtilisateur,
    required double montant,
    required DateTime dateDepense,
    required int idCategorie,
    String description = '',
  }) async {
    if (montant <= 0) {
      throw Exception('Le montant doit être strictement positif (RG07).');
    }
    final db = await DatabaseHelper.instance.database;
    final dep = Depense(
      montant: montant,
      dateDepense: dateDepense,
      description: description.trim(),
      idUtilisateur: idUtilisateur,
      idCategorie: idCategorie,
    );
    final id = await db.insert('depenses', dep.toMap());
    return Depense(
      id: id,
      montant: dep.montant,
      dateDepense: dep.dateDepense,
      description: dep.description,
      idUtilisateur: dep.idUtilisateur,
      idCategorie: dep.idCategorie,
    );
  }

  static Future<List<Depense>> listByUser(
    int idUtilisateur, {
    String? search,
    int? idCategorie,
    DateTime? start,
    DateTime? end,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final where = StringBuffer('id_utilisateur = ?');
    final args = <Object?>[idUtilisateur];

    if (idCategorie != null) {
      where.write(' AND id_categorie = ?');
      args.add(idCategorie);
    }
    if (start != null) {
      where.write(' AND date_depense >= ?');
      args.add(start.toIso8601String());
    }
    if (end != null) {
      where.write(' AND date_depense <= ?');
      args.add(end.toIso8601String());
    }
    if (search != null && search.trim().isNotEmpty) {
      where.write(' AND description LIKE ?');
      args.add('%${search.trim()}%');
    }

    final rows = await db.query(
      'depenses',
      where: where.toString(),
      whereArgs: args,
      orderBy: 'date_depense DESC',
    );
    return rows.map((e) => Depense.fromMap(e)).toList();
  }

  static Future<void> update(Depense depense) async {
    if (depense.montant <= 0) {
      throw Exception('Le montant doit être strictement positif.');
    }
    final db = await DatabaseHelper.instance.database;
    final updated = await db.update(
      'depenses',
      depense.toMap(),
      where: 'id_depense = ? AND id_utilisateur = ?',
      whereArgs: [depense.id, depense.idUtilisateur],
    );
    if (updated == 0) {
      throw Exception('Accès refusé : cette dépense ne vous appartient pas.');
    }
  }

  static Future<bool> updateById({
    required int idDepense,
    required int idUtilisateur,
    required double montant,
    required DateTime dateDepense,
    required int idCategorie,
    String description = '',
  }) async {
    if (montant <= 0) throw Exception('Montant invalide.');
    final db = await DatabaseHelper.instance.database;
    final count = await db.update(
      'depenses',
      {
        'montant': montant,
        'date_depense': dateDepense.toIso8601String(),
        'description': description.trim(),
        'id_categorie': idCategorie,
      },
      where: 'id_depense = ? AND id_utilisateur = ?',
      whereArgs: [idDepense, idUtilisateur],
    );
    return count > 0;
  }

  static Future<void> delete(int idDepense, int idUtilisateur) async {
    final db = await DatabaseHelper.instance.database;
    final deleted = await db.delete(
      'depenses',
      where: 'id_depense = ? AND id_utilisateur = ?',
      whereArgs: [idDepense, idUtilisateur],
    );
    if (deleted == 0) {
      throw Exception('Accès refusé : cette dépense ne vous appartient pas.');
    }
  }

  static Future<Depense?> getById(int idDepense, int idUtilisateur) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'depenses',
      where: 'id_depense = ? AND id_utilisateur = ?',
      whereArgs: [idDepense, idUtilisateur],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Depense.fromMap(rows.first);
  }

  static Future<double> totalForPeriod({
    required int idUtilisateur,
    DateTime? start,
    DateTime? end,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final where = StringBuffer('id_utilisateur = ?');
    final args = <Object?>[idUtilisateur];
    if (start != null) {
      where.write(' AND date_depense >= ?');
      args.add(start.toIso8601String());
    }
    if (end != null) {
      where.write(' AND date_depense <= ?');
      args.add(end.toIso8601String());
    }
    final res = await db.rawQuery(
      'SELECT COALESCE(SUM(montant), 0) AS total FROM depenses WHERE $where',
      args,
    );
    return ((res.first['total'] as num?) ?? 0).toDouble();
  }
}

class RevenuService {
  static Future<Revenu> add({
    required int idUtilisateur,
    required double montant,
    required DateTime dateRevenu,
    String description = '',
  }) async {
    if (montant <= 0) {
      throw Exception('Le montant du revenu doit être strictement positif.');
    }
    final db = await DatabaseHelper.instance.database;
    final rev = Revenu(
      montant: montant,
      dateRevenu: dateRevenu,
      description: description.trim(),
      idUtilisateur: idUtilisateur,
    );
    final id = await db.insert('revenus', rev.toMap());
    return Revenu(
      id: id,
      montant: rev.montant,
      dateRevenu: rev.dateRevenu,
      description: rev.description,
      idUtilisateur: rev.idUtilisateur,
    );
  }

  static Future<List<Revenu>> listByUser(int idUtilisateur) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'revenus',
      where: 'id_utilisateur = ?',
      whereArgs: [idUtilisateur],
      orderBy: 'date_revenu DESC',
    );
    return rows.map((e) => Revenu.fromMap(e)).toList();
  }

  static Future<void> update(Revenu revenu) async {
    if (revenu.montant <= 0) {
      throw Exception('Le montant doit être strictement positif.');
    }
    final db = await DatabaseHelper.instance.database;
    final updated = await db.update(
      'revenus',
      revenu.toMap(),
      where: 'id_revenu = ? AND id_utilisateur = ?',
      whereArgs: [revenu.id, revenu.idUtilisateur],
    );
    if (updated == 0) {
      throw Exception('Accès refusé : ce revenu ne vous appartient pas.');
    }
  }

  static Future<void> delete(int idRevenu, int idUtilisateur) async {
    final db = await DatabaseHelper.instance.database;
    final deleted = await db.delete(
      'revenus',
      where: 'id_revenu = ? AND id_utilisateur = ?',
      whereArgs: [idRevenu, idUtilisateur],
    );
    if (deleted == 0) {
      throw Exception('Accès refusé : ce revenu ne vous appartient pas.');
    }
  }

  static Future<double> totalForPeriod({
    required int idUtilisateur,
    DateTime? start,
    DateTime? end,
  }) async {
    final db = await DatabaseHelper.instance.database;
    final where = StringBuffer('id_utilisateur = ?');
    final args = <Object?>[idUtilisateur];
    if (start != null) {
      where.write(' AND date_revenu >= ?');
      args.add(start.toIso8601String());
    }
    if (end != null) {
      where.write(' AND date_revenu <= ?');
      args.add(end.toIso8601String());
    }
    final res = await db.rawQuery(
      'SELECT COALESCE(SUM(montant), 0) AS total FROM revenus WHERE $where',
      args,
    );
    return ((res.first['total'] as num?) ?? 0).toDouble();
  }
}

class BudgetService {
  static Future<Budget?> getBudget(int idUtilisateur, int mois, int annee) async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query(
      'budgets',
      where: 'id_utilisateur = ? AND mois = ? AND annee = ?',
      whereArgs: [idUtilisateur, mois, annee],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Budget.fromMap(rows.first);
  }

  static Future<Budget> saveBudget({
    required int idUtilisateur,
    required int mois,
    required int annee,
    required double montantBudget,
    double revenuMensuel = 0,
  }) async {
    if (montantBudget <= 0) {
      throw Exception('Le budget doit être strictement positif.');
    }
    final db = await DatabaseHelper.instance.database;
    final existing = await getBudget(idUtilisateur, mois, annee);

    final budget = Budget(
      id: existing?.id,
      montantBudget: montantBudget,
      revenuMensuel: revenuMensuel,
      mois: mois,
      annee: annee,
      idUtilisateur: idUtilisateur,
    );

    if (existing != null) {
      await db.update(
        'budgets',
        budget.toMap(),
        where: 'id_budget = ? AND id_utilisateur = ?',
        whereArgs: [existing.id, idUtilisateur],
      );
      return budget;
    }

    final id = await db.insert('budgets', budget.toMap());
    return Budget(
      id: id,
      montantBudget: budget.montantBudget,
      revenuMensuel: budget.revenuMensuel,
      mois: budget.mois,
      annee: budget.annee,
      idUtilisateur: budget.idUtilisateur,
    );
  }
}