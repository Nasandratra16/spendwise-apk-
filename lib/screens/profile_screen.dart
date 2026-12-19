// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../currency_service.dart';
import '../services.dart';
import '../theme.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback onLogout;
  final VoidCallback onSettingsChanged;
  final VoidCallback onDataChanged;

  const ProfileScreen({
    super.key,
    required this.onLogout,
    required this.onSettingsChanged,
    required this.onDataChanged,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _refreshing = false;

  Future<void> _refreshRates() async {
    setState(() => _refreshing = true);
    final ok = await CurrencyService.instance.refreshRates();
    if (!mounted) return;
    setState(() => _refreshing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Taux de change mis à jour.'
              : 'Impossible de joindre le serveur : taux de secours utilisés.',
        ),
      ),
    );
    widget.onSettingsChanged();
    widget.onDataChanged();
  }

  Future<void> _editBudget() async {
    final now = DateTime.now();
    final existing = await BudgetService.getBudget(
      SessionService.currentUserId!,
      now.month,
      now.year,
    );
    if (!mounted) return;

    final cs = CurrencyService.instance;
    final budgetCtrl = TextEditingController(
      text: existing != null ? cs.inputFromBase(existing.montantBudget) : '',
    );
    final revenuCtrl = TextEditingController(
      text: existing != null ? cs.inputFromBase(existing.revenuMensuel) : '',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Budget de ${DateFormat('MMMM yyyy', 'fr_FR').format(now)}',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: budgetCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Budget mensuel (${cs.displaySymbol})',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: revenuCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Revenu mensuel (${cs.displaySymbol})',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              final bDisplay = double.tryParse(
                budgetCtrl.text.replaceAll(',', '.').replaceAll(' ', ''),
              );
              final rDisplay = double.tryParse(
                    revenuCtrl.text.replaceAll(',', '.').replaceAll(' ', ''),
                  ) ??
                  0;
              if (bDisplay == null || bDisplay <= 0) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Montant du budget invalide.')),
                );
                return;
              }
              await BudgetService.saveBudget(
                idUtilisateur: SessionService.currentUserId!,
                mois: now.month,
                annee: now.year,
                montantBudget: cs.toBase(bDisplay),
                revenuMensuel: cs.toBase(rDisplay),
              );
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    budgetCtrl.dispose();
    revenuCtrl.dispose();
    if (saved == true) {
      widget.onDataChanged();
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cs = CurrencyService.instance;
    final isDark = cs.darkMode;
    final currentCode = cs.displayCode;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          Text(
            'Paramètres',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Devise internationale',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Devise affichée',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Conversion automatique selon les taux internationaux',
                              style: TextStyle(
                                fontSize: 13,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      DropdownButton<String>(
                        value: currentCode,
                        dropdownColor: scheme.surfaceContainerHighest,
                        style: TextStyle(color: scheme.onSurface),
                        underline: const SizedBox.shrink(),
                        items: CurrencyService.supportedCurrencies
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.code,
                                child: Text('${c.code} (${c.symbol})'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) async {
                          if (v == null) return;
                          await cs.setDisplayCurrency(v);
                          if (!mounted) return;
                          setState(() {});
                        },
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: scheme.outlineVariant),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cs.rateSummary,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              cs.lastUpdatedLabel,
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _refreshing ? null : _refreshRates,
                        icon: _refreshing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(Icons.refresh, color: scheme.primary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Général',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mode Sombre',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Activer le thème sombre pour l'application",
                          style: TextStyle(
                            fontSize: 13,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: isDark,
                    onChanged: (v) async {
                      await cs.setDarkMode(v);
                      if (mounted) setState(() {});
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Budget mensuel',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(
                Icons.account_balance_wallet_outlined,
                color: scheme.primary,
              ),
              title: Text(
                'Définir mon budget du mois',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              subtitle: Text(
                'Configurer le budget et le revenu mensuel',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              trailing: Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
              onTap: _editBudget,
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout, color: AppColors.danger),
              title: const Text(
                'Se déconnecter',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.danger,
                ),
              ),
              onTap: () {
                AuthService.logout();
                widget.onLogout();
              },
            ),
          ),
        ],
      ),
    );
  }
}