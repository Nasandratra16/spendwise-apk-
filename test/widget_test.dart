import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:spendwise/database_helper.dart';
import 'package:spendwise/services.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    DatabaseHelper.setTestDatabasePath(':memory:');
    SessionService.clear();
    await DatabaseHelper.instance.database;
  });

  test('T01 - Inscription valide', () async {
    final u = await AuthService.register(
      nom: 'Dupont',
      prenom: 'Jean',
      email: 'jean@test.com',
      password: 'secret123',
    );
    expect(u.id, isNotNull);
    expect(u.email, 'jean@test.com');
  });

  test('T02 - Inscription avec e-mail déjà utilisé', () async {
    await AuthService.register(nom: 'A', prenom: 'B', email: 'dup@test.com', password: 'secret123');
    expect(
      () => AuthService.register(nom: 'C', prenom: 'D', email: 'dup@test.com', password: 'secret123'),
      throwsException,
    );
  });

  test('T03 & T04 - Connexion valide / mauvais mot de passe', () async {
    await AuthService.register(nom: 'A', prenom: 'B', email: 'login@test.com', password: 'secret123');
    final u = await AuthService.login(email: 'login@test.com', password: 'secret123');
    expect(u.id, isNotNull);

    expect(
      () => AuthService.login(email: 'login@test.com', password: 'mauvais'),
      throwsException,
    );
  });

  test('T05 & T06 - Ajout dépense valide / montant invalide', () async {
    final u = await AuthService.register(nom: 'A', prenom: 'B', email: 'dep@test.com', password: 'secret123');
    final cats = await CategoryService.getAll();
    final d = await ExpenseService.add(
      idUtilisateur: u.id!,
      montant: 25.5,
      dateDepense: DateTime.now(),
      idCategorie: cats.first.id!,
      description: 'Courses',
    );
    expect(d.id, isNotNull);

    expect(
      () => ExpenseService.add(
        idUtilisateur: u.id!,
        montant: -5,
        dateDepense: DateTime.now(),
        idCategorie: cats.first.id!,
      ),
      throwsException,
    );
  });

  test('T07 & T08 - Modification et suppression', () async {
    final u = await AuthService.register(nom: 'A', prenom: 'B', email: 'edit@test.com', password: 'secret123');
    final cats = await CategoryService.getAll();
    final d = await ExpenseService.add(
      idUtilisateur: u.id!,
      montant: 10,
      dateDepense: DateTime.now(),
      idCategorie: cats.first.id!,
    );

    final updated = await ExpenseService.updateById(
      idDepense: d.id!,
      idUtilisateur: u.id!,
      montant: 20,
      dateDepense: d.dateDepense,
      idCategorie: d.idCategorie,
      description: d.description,
    );
    expect(updated, isTrue);

    final fetched = await ExpenseService.getById(d.id!, u.id!);
    expect(fetched!.montant, 20);

    await ExpenseService.delete(d.id!, u.id!);
    expect(await ExpenseService.getById(d.id!, u.id!), isNull);
  });

  test('T09, T10, T11, T12 - Tableau de bord, propriété, session, budget', () async {
    final u1 = await AuthService.register(nom: 'U1', prenom: 'P1', email: 'u1@test.com', password: 'secret123');
    final u2 = await AuthService.register(nom: 'U2', prenom: 'P2', email: 'u2@test.com', password: 'secret123');
    final cats = await CategoryService.getAll();

    final d1 = await ExpenseService.add(
      idUtilisateur: u1.id!,
      montant: 150,
      dateDepense: DateTime.now(),
      idCategorie: cats.first.id!,
    );

    expect(() => ExpenseService.delete(d1.id!, u2.id!), throwsException);

    final now = DateTime.now();
    await BudgetService.saveBudget(
      idUtilisateur: u1.id!,
      mois: now.month,
      annee: now.year,
      montantBudget: 500,
      revenuMensuel: 1000,
    );
    final b = await BudgetService.getBudget(u1.id!, now.month, now.year);
    expect(b, isNotNull);
    expect(b!.montantBudget - 150, 350);

    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 1);
    final total = await ExpenseService.totalForPeriod(idUtilisateur: u1.id!, start: start, end: end);
    expect(total, 150);

    SessionService.setUser(u1.id);
    AuthService.logout();
    expect(SessionService.currentUserId, isNull);
  });
}