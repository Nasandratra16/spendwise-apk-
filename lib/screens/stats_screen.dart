// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import '../currency_service.dart';
import '../database_helper.dart';
import '../models.dart';
import '../services.dart';
import '../theme.dart';

class StatsScreen extends StatefulWidget {
  final int idUtilisateur;
  final VoidCallback onDataChanged;

  const StatsScreen({
    super.key,
    required this.idUtilisateur,
    required this.onDataChanged,
  });

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  List<Categorie> _categories = [];
  final Map<int, double> _totalsByCat = {};
  double _totalRevenus = 0;
  double _totalDepenses = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cats = await CategoryService.getAll();
    final db = await DatabaseHelper.instance.database;

    final rows = await db.rawQuery(
      'SELECT id_categorie, SUM(montant) AS total FROM depenses '
      'WHERE id_utilisateur = ? GROUP BY id_categorie',
      [widget.idUtilisateur],
    );
    final map = <int, double>{};
    double depTotal = 0;
    for (final r in rows) {
      final t = (r['total'] as num).toDouble();
      map[r['id_categorie'] as int] = t;
      depTotal += t;
    }

    final revRes = await db.rawQuery(
      'SELECT COALESCE(SUM(montant), 0) AS total FROM revenus WHERE id_utilisateur = ?',
      [widget.idUtilisateur],
    );
    final revTotal = ((revRes.first['total'] as num?) ?? 0).toDouble();

    if (!mounted) return;
    setState(() {
      _categories = cats;
      _totalsByCat
        ..clear()
        ..addAll(map);
      _totalDepenses = depTotal;
      _totalRevenus = revTotal;
      _loading = false;
    });
  }

  Future<void> _addCategory() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nouvelle catégorie'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'Nom de la catégorie'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.trim().isEmpty) return;
    try {
      await CategoryService.add(name);
      await _load();
      widget.onDataChanged();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    }
  }

  Future<void> _deleteCategory(Categorie cat) async {
    try {
      await CategoryService.delete(cat.id!);
      await _load();
      widget.onDataChanged();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cs = CurrencyService.instance;
    final maxTotal = _totalsByCat.values.isEmpty
        ? 1.0
        : _totalsByCat.values.reduce((a, b) => a > b ? a : b);

    return SafeArea(
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                Text(
                  'Analyses',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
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
                                'Total des revenus',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                cs.formatFromBase(_totalRevenus),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: kRevenuColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 40,
                          color: scheme.outlineVariant,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Total des dépenses',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                cs.formatFromBase(_totalDepenses),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: scheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dépenses par catégorie',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 130,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: _categories.take(6).map((cat) {
                              final totalBase = _totalsByCat[cat.id] ?? 0;
                              final totalDisplay = cs.fromBase(totalBase);
                              final ratio =
                                  maxTotal <= 0 ? 0.0 : totalBase / maxTotal;
                              final color = cat.color;
                              return Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    totalBase > 0
                                        ? cs.formatDisplayAmount(totalDisplay)
                                        : '',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: 24,
                                    height: (18 + 78 * ratio).toDouble(),
                                    decoration: BoxDecoration(
                                      color: color.withValues(
                                        alpha: totalBase > 0 ? 0.85 : 0.25,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  SizedBox(
                                    width: 52,
                                    child: Text(
                                      cat.nom,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Mes catégories',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _addCategory,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Ajouter'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: _categories.map((cat) {
                      return Column(
                        children: [
                          ListTile(
                            leading: Icon(cat.icon, color: cat.color),
                            title: Text(
                              cat.nom,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.delete,
                                color: AppColors.dangerSoft,
                              ),
                              onPressed: () => _deleteCategory(cat),
                            ),
                          ),
                          Divider(height: 1, color: scheme.outlineVariant),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
    );
  }
}