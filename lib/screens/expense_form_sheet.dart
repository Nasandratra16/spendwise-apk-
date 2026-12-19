// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../currency_service.dart';
import '../models.dart';
import '../services.dart';
import '../theme.dart';

Future<bool?> showExpenseFormSheet({
  required BuildContext context,
  required int idUtilisateur,
  required List<Categorie> categories,
  Depense? existing,
  Revenu? existingRevenu,
  bool initialRevenu = false,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _TransactionFormSheet(
      idUtilisateur: idUtilisateur,
      categories: categories,
      existing: existing,
      existingRevenu: existingRevenu,
      initialRevenu: initialRevenu,
    ),
  );
}

class _TransactionFormSheet extends StatefulWidget {
  final int idUtilisateur;
  final List<Categorie> categories;
  final Depense? existing;
  final Revenu? existingRevenu;
  final bool initialRevenu;

  const _TransactionFormSheet({
    required this.idUtilisateur,
    required this.categories,
    this.existing,
    this.existingRevenu,
    this.initialRevenu = false,
  });

  @override
  State<_TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<_TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _montantCtrl;
  late TextEditingController _descCtrl;
  late DateTime _date;
  int? _idCategorie;
  late bool _isRevenu;
  bool _saving = false;

  bool get _isEditing =>
      widget.existing != null || widget.existingRevenu != null;

  @override
  void initState() {
    super.initState();
    final cs = CurrencyService.instance;

    if (widget.existingRevenu != null) {
      _isRevenu = true;
      _montantCtrl = TextEditingController(
        text: cs.inputFromBase(widget.existingRevenu!.montant),
      );
      _descCtrl = TextEditingController(text: widget.existingRevenu!.description);
      _date = widget.existingRevenu!.dateRevenu;
    } else {
      _isRevenu = widget.initialRevenu;
      _montantCtrl = TextEditingController(
        text: widget.existing != null
            ? cs.inputFromBase(widget.existing!.montant)
            : '',
      );
      _descCtrl = TextEditingController(text: widget.existing?.description ?? '');
      _date = widget.existing?.dateDepense ?? DateTime.now();
    }

    _idCategorie = widget.existing?.idCategorie ??
        (widget.categories.isNotEmpty ? widget.categories.first.id : null);
  }

  @override
  void dispose() {
    _montantCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_isRevenu && _idCategorie == null) return;

    setState(() => _saving = true);
    try {
      final rawMontant = Validators.parseMontant(_montantCtrl.text);
      final montantBase = CurrencyService.instance.toBase(rawMontant);

      if (_isRevenu) {
        if (widget.existingRevenu == null) {
          await RevenuService.add(
            idUtilisateur: widget.idUtilisateur,
            montant: montantBase,
            dateRevenu: _date,
            description: _descCtrl.text,
          );
        } else {
          await RevenuService.update(
            Revenu(
              id: widget.existingRevenu!.id,
              montant: montantBase,
              dateRevenu: _date,
              description: _descCtrl.text.trim(),
              idUtilisateur: widget.idUtilisateur,
            ),
          );
        }
      } else {
        if (widget.existing == null) {
          await ExpenseService.add(
            idUtilisateur: widget.idUtilisateur,
            montant: montantBase,
            dateDepense: _date,
            idCategorie: _idCategorie!,
            description: _descCtrl.text,
          );
        } else {
          await ExpenseService.update(
            Depense(
              id: widget.existing!.id,
              montant: montantBase,
              dateDepense: _date,
              description: _descCtrl.text.trim(),
              idUtilisateur: widget.idUtilisateur,
              idCategorie: _idCategorie!,
            ),
          );
        }
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final symbol = CurrencyService.instance.displaySymbol;
    final title = _isRevenu
        ? (widget.existingRevenu == null
            ? 'Nouveau revenu'
            : 'Modifier le revenu')
        : (widget.existing == null
            ? 'Nouvelle dépense'
            : 'Modifier la dépense');
    final dateFormatted = DateFormat('dd/MM/yyyy', 'fr_FR').format(_date);
    final accent = _isRevenu ? kRevenuColor : scheme.primary;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                if (!_isEditing) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildTypeButton(
                            label: 'Dépense',
                            icon: Icons.arrow_downward,
                            selected: !_isRevenu,
                            color: scheme.primary,
                            textMuted: scheme.onSurfaceVariant,
                            onTap: () => setState(() => _isRevenu = false),
                          ),
                        ),
                        Expanded(
                          child: _buildTypeButton(
                            label: 'Revenu',
                            icon: Icons.arrow_upward,
                            selected: _isRevenu,
                            color: kRevenuColor,
                            textMuted: scheme.onSurfaceVariant,
                            onTap: () => setState(() => _isRevenu = true),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  controller: _montantCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Montant ($symbol)',
                    hintText: '0,00',
                    prefixIcon: Icon(
                      _isRevenu ? Icons.south_west : Icons.payments_outlined,
                      color: accent,
                    ),
                  ),
                  validator: Validators.montant,
                ),
                if (!_isRevenu) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _idCategorie,
                    decoration: const InputDecoration(labelText: 'Catégorie'),
                    dropdownColor: scheme.surfaceContainerHighest,
                    items: widget.categories
                        .map(
                          (cat) => DropdownMenuItem<int>(
                            value: cat.id,
                            child: Row(
                              children: [
                                Icon(cat.icon, color: cat.color, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  cat.nom,
                                  style: TextStyle(color: scheme.onSurface),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _idCategorie = v),
                  ),
                ],
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Date',
                      prefixIcon: Icon(Icons.calendar_today_outlined),
                    ),
                    child: Text(
                      dateFormatted,
                      style: TextStyle(color: scheme.onSurface),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descCtrl,
                  style: TextStyle(color: scheme.onSurface),
                  decoration: InputDecoration(
                    labelText: _isRevenu
                        ? 'Source / Description (facultatif)'
                        : 'Description (facultatif)',
                    prefixIcon: const Icon(Icons.notes_outlined),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context, false),
                        child: const Text('Annuler'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: accent),
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Enregistrer'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypeButton({
    required String label,
    required IconData icon,
    required bool selected,
    required Color color,
    required Color textMuted,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: selected ? Colors.white : textMuted),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: selected ? Colors.white : textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}