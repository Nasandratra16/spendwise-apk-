// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../currency_service.dart';
import '../models.dart';
import '../services.dart';
import '../theme.dart';
import 'expense_form_sheet.dart';

class HistoryScreen extends StatefulWidget {
  final int idUtilisateur;
  final VoidCallback onDataChanged;

  const HistoryScreen({
    super.key,
    required this.idUtilisateur,
    required this.onDataChanged,
  });

  @override
  State<HistoryScreen> createState() => HistoryScreenState();
}

class HistoryScreenState extends State<HistoryScreen> {
  static const periods = ['JOUR', 'SEMAINE', 'MOIS', 'ANNÉE', 'TOUT'];

  int _selectedPeriod = 1;
  String _typeFilter = 'tout';
  List<Depense> _allExpenses = [];
  List<Revenu> _allRevenus = [];
  List<Categorie> _categories = [];
  int? _filterCategoryId;
  final _searchCtrl = TextEditingController();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    final expenses = await ExpenseService.listByUser(widget.idUtilisateur);
    final revenus = await RevenuService.listByUser(widget.idUtilisateur);
    final cats = await CategoryService.getAll();
    if (!mounted) return;
    setState(() {
      _allExpenses = expenses;
      _allRevenus = revenus;
      _categories = cats;
      _loading = false;
    });
  }

  DateTimeRange? _rangeForPeriod() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_selectedPeriod) {
      case 0:
        return DateTimeRange(start: today, end: today.add(const Duration(days: 1)));
      case 1:
        final start = today.subtract(Duration(days: today.weekday - 1));
        return DateTimeRange(start: start, end: start.add(const Duration(days: 7)));
      case 2:
        final start = DateTime(now.year, now.month, 1);
        final end = DateTime(now.year, now.month + 1, 1);
        return DateTimeRange(start: start, end: end);
      case 3:
        final start = DateTime(now.year, 1, 1);
        final end = DateTime(now.year + 1, 1, 1);
        return DateTimeRange(start: start, end: end);
      default:
        return null;
    }
  }

  List<Map<String, dynamic>> get _filteredOps {
    final range = _rangeForPeriod();
    final query = _searchCtrl.text.trim().toLowerCase();
    final cs = CurrencyService.instance;
    final catMap = {for (final c in _categories) c.id!: c};
    final ops = <Map<String, dynamic>>[];

    if (_typeFilter != 'revenus') {
      for (final d in _allExpenses) {
        if (_filterCategoryId != null && d.idCategorie != _filterCategoryId) {
          continue;
        }
        if (range != null &&
            (d.dateDepense.isBefore(range.start) ||
                !d.dateDepense.isBefore(range.end))) {
          continue;
        }
        if (query.isNotEmpty) {
          final cat = catMap[d.idCategorie];
          final catName = (cat?.nom ?? '').toLowerCase();
          final desc = d.description.toLowerCase();
          final baseAmt = d.montant.toStringAsFixed(2).toLowerCase();
          final dispAmt = cs.fromBase(d.montant).toStringAsFixed(2).toLowerCase();
          final dispAmtComma = dispAmt.replaceAll('.', ',');
          final dateStr = DateFormat('dd/MM/yyyy').format(d.dateDepense).toLowerCase();
          final dateIso = d.dateDepense.toIso8601String().toLowerCase();
          final typeMatch = 'depense'.contains(query) || 'dépense'.contains(query);

          final match = desc.contains(query) ||
              catName.contains(query) ||
              baseAmt.contains(query) ||
              dispAmt.contains(query) ||
              dispAmtComma.contains(query) ||
              dateStr.contains(query) ||
              dateIso.contains(query) ||
              typeMatch;

          if (!match) continue;
        }
        ops.add({'type': 'expense', 'date': d.dateDepense, 'data': d});
      }
    }

    if (_typeFilter != 'depenses') {
      for (final r in _allRevenus) {
        if (range != null &&
            (r.dateRevenu.isBefore(range.start) ||
                !r.dateRevenu.isBefore(range.end))) {
          continue;
        }
        if (query.isNotEmpty) {
          final desc = r.description.toLowerCase();
          final baseAmt = r.montant.toStringAsFixed(2).toLowerCase();
          final dispAmt = cs.fromBase(r.montant).toStringAsFixed(2).toLowerCase();
          final dispAmtComma = dispAmt.replaceAll('.', ',');
          final dateStr = DateFormat('dd/MM/yyyy').format(r.dateRevenu).toLowerCase();
          final dateIso = r.dateRevenu.toIso8601String().toLowerCase();
          final typeMatch = 'revenu'.contains(query) || 'revenus'.contains(query);

          final match = desc.contains(query) ||
              baseAmt.contains(query) ||
              dispAmt.contains(query) ||
              dispAmtComma.contains(query) ||
              dateStr.contains(query) ||
              dateIso.contains(query) ||
              typeMatch;

          if (!match) continue;
        }
        ops.add({'type': 'revenue', 'date': r.dateRevenu, 'data': r});
      }
    }

    ops.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    return ops;
  }

  double get _totalMois {
    final now = DateTime.now();
    if (_typeFilter == 'revenus') {
      return _allRevenus
          .where((r) =>
              r.dateRevenu.year == now.year && r.dateRevenu.month == now.month)
          .fold(0.0, (s, r) => s + r.montant);
    }
    return _allExpenses
        .where((d) =>
            d.dateDepense.year == now.year && d.dateDepense.month == now.month)
        .fold(0.0, (s, d) => s + d.montant);
  }

  double get _totalAnnee {
    final now = DateTime.now();
    if (_typeFilter == 'revenus') {
      return _allRevenus
          .where((r) => r.dateRevenu.year == now.year)
          .fold(0.0, (s, r) => s + r.montant);
    }
    return _allExpenses
        .where((d) => d.dateDepense.year == now.year)
        .fold(0.0, (s, d) => s + d.montant);
  }

  String _money(double baseAmount) =>
      CurrencyService.instance.formatFromBase(baseAmount);

  Future<void> _deleteExpense(Depense d) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la dépense'),
        content: const Text('Voulez-vous vraiment supprimer cette dépense ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await ExpenseService.delete(d.id!, widget.idUtilisateur);
    await loadData();
    widget.onDataChanged();
  }

  Future<void> _deleteRevenu(Revenu r) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le revenu'),
        content: const Text('Voulez-vous vraiment supprimer ce revenu ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await RevenuService.delete(r.id!, widget.idUtilisateur);
    await loadData();
    widget.onDataChanged();
  }

  Future<void> _editExpense(Depense d) async {
    final saved = await showExpenseFormSheet(
      context: context,
      idUtilisateur: widget.idUtilisateur,
      categories: _categories,
      existing: d,
    );
    if (saved == true) {
      await loadData();
      widget.onDataChanged();
    }
  }

  Future<void> _editRevenu(Revenu r) async {
    final saved = await showExpenseFormSheet(
      context: context,
      idUtilisateur: widget.idUtilisateur,
      categories: _categories,
      existingRevenu: r,
    );
    if (saved == true) {
      await loadData();
      widget.onDataChanged();
    }
  }

  Future<void> _openAdd() async {
    final saved = await showExpenseFormSheet(
      context: context,
      idUtilisateur: widget.idUtilisateur,
      categories: _categories,
      initialRevenu: _typeFilter == 'revenus',
    );
    if (saved == true) {
      await loadData();
      widget.onDataChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final catMap = {for (final c in _categories) c.id!: c};
    final list = _filteredOps;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Row(
                      children: List.generate(periods.length, (index) {
                        final active = index == _selectedPeriod;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedPeriod = index),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: active
                                    ? scheme.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                periods[index],
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: active
                                      ? Colors.white
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Tout'),
                        selected: _typeFilter == 'tout',
                        onSelected: (_) => setState(() => _typeFilter = 'tout'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Dépenses'),
                        selected: _typeFilter == 'depenses',
                        onSelected: (_) =>
                            setState(() => _typeFilter = 'depenses'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Revenus'),
                        selected: _typeFilter == 'revenus',
                        onSelected: (_) =>
                            setState(() => _typeFilter = 'revenus'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 22,
                        horizontal: 16,
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    _typeFilter == 'revenus'
                                        ? 'Revenus Mois'
                                        : 'Total Mois',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _money(_totalMois),
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: _typeFilter == 'revenus'
                                          ? kRevenuColor
                                          : scheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            VerticalDivider(color: scheme.outlineVariant),
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    _typeFilter == 'revenus'
                                        ? 'Revenus Année'
                                        : 'Total Année',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _money(_totalAnnee),
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: _typeFilter == 'revenus'
                                          ? kRevenuColor
                                          : scheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Rechercher une opération (catégorie, montant, date...)',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                  ),
                  if (_typeFilter != 'revenus') ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          ChoiceChip(
                            label: const Text('Toutes'),
                            selected: _filterCategoryId == null,
                            onSelected: (_) =>
                                setState(() => _filterCategoryId = null),
                          ),
                          const SizedBox(width: 8),
                          ..._categories.map(
                            (cat) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(cat.nom),
                                selected: _filterCategoryId == cat.id,
                                onSelected: (_) =>
                                    setState(() => _filterCategoryId = cat.id),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Text(
                        _searchCtrl.text.trim().isNotEmpty
                            ? 'Aucune opération ne correspond à "${_searchCtrl.text.trim()}".'
                            : 'Aucune opération sur cette période.',
                        style: TextStyle(
                          fontSize: 16,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    ...list.map((op) {
                      if (op['type'] == 'revenue') {
                        final r = op['data'] as Revenu;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            child: ListTile(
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
                                r.description.isEmpty ? 'Revenu' : r.description,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                'Revenu • ${DateFormat('dd/MM/yyyy').format(r.dateRevenu)}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '+${_money(r.montant)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: kRevenuColor,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: AppColors.dangerSoft,
                                    ),
                                    onPressed: () => _deleteRevenu(r),
                                  ),
                                ],
                              ),
                              onTap: () => _editRevenu(r),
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
                            leading: CircleAvatar(
                              backgroundColor: color.withValues(alpha: 0.15),
                              child: Icon(icon, color: color, size: 20),
                            ),
                            title: Text(
                              d.description.isEmpty
                                  ? (cat?.nom ?? 'Dépense')
                                  : d.description,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${cat?.nom ?? ''} • ${DateFormat('dd/MM/yyyy').format(d.dateDepense)}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _money(d.montant),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: AppColors.dangerSoft,
                                  ),
                                  onPressed: () => _deleteExpense(d),
                                ),
                              ],
                            ),
                            onTap: () => _editExpense(d),
                          ),
                        ),
                      );
                    }),
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAdd,
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }
}