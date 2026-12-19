// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../currency_service.dart';
import '../models.dart';
import '../services.dart';
import '../theme.dart';
import 'expense_form_sheet.dart';

class DashboardScreen extends StatefulWidget {
  final int idUtilisateur;
  final VoidCallback onDataChanged;

  const DashboardScreen({
    super.key,
    required this.idUtilisateur,
    required this.onDataChanged,
  });

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  List<Depense> _depenses = [];
  List<Revenu> _revenusList = [];
  List<Categorie> _categories = [];
  Budget? _budget;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final now = DateTime.now();
    final depenses = await ExpenseService.listByUser(widget.idUtilisateur);
    final revenus = await RevenuService.listByUser(widget.idUtilisateur);
    final categories = await CategoryService.getAll();
    final budget = await BudgetService.getBudget(
      widget.idUtilisateur,
      now.month,
      now.year,
    );

    if (!mounted) return;
    setState(() {
      _depenses = depenses;
      _revenusList = revenus;
      _categories = categories;
      _budget = budget;
      _loading = false;
    });
  }

  Map<int, Categorie> get _catMap => {for (final c in _categories) c.id!: c};

  double get _totalDepenses => _depenses.fold(0.0, (sum, d) => sum + d.montant);
  double get _totalRevenusEntrees =>
      _revenusList.fold(0.0, (sum, r) => sum + r.montant);
  double get _revenus =>
      _revenusList.isEmpty ? (_budget?.revenuMensuel ?? 0) : _totalRevenusEntrees;
  double get _solde => _revenus - _totalDepenses;

  double get _totalMoisDepenses {
    final now = DateTime.now();
    return _depenses
        .where((d) =>
            d.dateDepense.year == now.year && d.dateDepense.month == now.month)
        .fold(0.0, (sum, d) => sum + d.montant);
  }

  double get _budgetPourcent {
    final base = _revenus > 0 ? _revenus : (_budget?.montantBudget ?? 0);
    if (base <= 0) return 0;
    return (_totalMoisDepenses / base).clamp(0.0, 1.5);
  }

  Future<void> _openAdd({bool initialRevenu = false}) async {
    final saved = await showExpenseFormSheet(
      context: context,
      idUtilisateur: widget.idUtilisateur,
      categories: _categories,
      initialRevenu: initialRevenu,
    );
    if (saved == true) {
      await loadData();
      widget.onDataChanged();
    }
  }

  Future<void> _openEditDepense(Depense dep) async {
    final saved = await showExpenseFormSheet(
      context: context,
      idUtilisateur: widget.idUtilisateur,
      categories: _categories,
      existing: dep,
    );
    if (saved == true) {
      await loadData();
      widget.onDataChanged();
    }
  }

  Future<void> _openEditRevenu(Revenu rev) async {
    final saved = await showExpenseFormSheet(
      context: context,
      idUtilisateur: widget.idUtilisateur,
      categories: _categories,
      existingRevenu: rev,
    );
    if (saved == true) {
      await loadData();
      widget.onDataChanged();
    }
  }

  String _money(double baseEur) =>
      CurrencyService.instance.formatFromBase(baseEur);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final catMap = _catMap;
    final cs = CurrencyService.instance;

    final recentOps = <Map<String, dynamic>>[
      ..._depenses.map((d) => {
            'type': 'expense',
            'date': d.dateDepense,
            'data': d,
          }),
      ..._revenusList.map((r) => {
            'type': 'revenue',
            'date': r.dateRevenu,
            'data': r,
          }),
    ]..sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    final recent = recentOps.take(5).toList();

    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: loadData,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'Solde Total',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _money(_solde),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${cs.rateSummary} • ${cs.isLive ? 'direct' : 'secours'}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Revenus',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _money(_revenus),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text(
                                      'Dépenses',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _money(_totalDepenses),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Aperçu du Budget',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _revenus > 0
                                        ? 'Vous avez dépensé ${(_budgetPourcent * 100).toStringAsFixed(0)}% de vos revenus.'
                                        : 'Définissez votre budget et revenu dans l’onglet Profil.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  if (_budget != null) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      _totalMoisDepenses >
                                              _budget!.montantBudget
                                          ? 'Dépassement du budget mensuel !'
                                          : 'Budget restant : ${_money(_budget!.montantBudget - _totalMoisDepenses)}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: _totalMoisDepenses >
                                                _budget!.montantBudget
                                            ? scheme.error
                                            : scheme.primary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            SizedBox(
                              width: 72,
                              height: 72,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  CircularProgressIndicator(
                                    value: _budgetPourcent.clamp(0.0, 1.0),
                                    strokeWidth: 7,
                                    backgroundColor:
                                        scheme.onSurface.withValues(alpha: 0.08),
                                    color: _budgetPourcent > 1.0
                                        ? scheme.error
                                        : scheme.primary,
                                  ),
                                  Center(
                                    child: Text(
                                      '${(_budgetPourcent * 100).toStringAsFixed(0)}%',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'OPÉRATIONS RÉCENTES',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (recent.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          'Aucune opération pour le moment.',
                          style: TextStyle(
                            fontSize: 15,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      ...recent.map((op) {
                        if (op['type'] == 'revenue') {
                          final r = op['data'] as Revenu;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              child: ListTile(
                                onTap: () => _openEditRevenu(r),
                                leading: CircleAvatar(
                                  backgroundColor:
                                      kRevenuColor.withValues(alpha: 0.15),
                                  child: const Icon(
                                    Icons.south_west,
                                    color: kRevenuColor,
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  r.description.isEmpty
                                      ? 'Revenu'
                                      : r.description,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                subtitle: Text(
                                  'Revenu • ${DateFormat('dd/MM/yyyy').format(r.dateRevenu)}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: Text(
                                  '+${_money(r.montant)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color: kRevenuColor,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }

                        final d = op['data'] as Depense;
                        final cat = catMap[d.idCategorie];
                        final color = cat?.color ?? scheme.primary;
                        final icon = cat?.icon ?? Icons.category_outlined;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            child: ListTile(
                              onTap: () => _openEditDepense(d),
                              leading: CircleAvatar(
                                backgroundColor: color.withValues(alpha: 0.15),
                                child: Icon(icon, color: color, size: 20),
                              ),
                              title: Text(
                                d.description.isEmpty
                                    ? (cat?.nom ?? 'Dépense')
                                    : d.description,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              subtitle: Text(
                                '${cat?.nom ?? ''} • ${DateFormat('dd/MM/yyyy').format(d.dateDepense)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: Text(
                                _money(d.montant),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAdd(),
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }
}