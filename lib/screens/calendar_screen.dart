// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../currency_service.dart';
import '../models.dart';
import '../services.dart';
import '../theme.dart';
import 'expense_form_sheet.dart';

class CalendarScreen extends StatefulWidget {
  final int idUtilisateur;

  const CalendarScreen({super.key, required this.idUtilisateur});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDay = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );
  List<Depense> _allExpenses = [];
  List<Revenu> _allRevenus = [];
  List<Categorie> _categories = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await ExpenseService.listByUser(widget.idUtilisateur);
    final r = await RevenuService.listByUser(widget.idUtilisateur);
    final c = await CategoryService.getAll();
    if (!mounted) return;
    setState(() {
      _allExpenses = d;
      _allRevenus = r;
      _categories = c;
      _loading = false;
    });
  }

  String _money(double baseAmount) =>
      CurrencyService.instance.formatFromBase(baseAmount);

  Future<void> _openAdd({bool initialRevenu = false}) async {
    final saved = await showExpenseFormSheet(
      context: context,
      idUtilisateur: widget.idUtilisateur,
      categories: _categories,
      initialRevenu: initialRevenu,
    );
    if (saved == true) await _load();
  }

  Future<void> _editExpense(Depense d) async {
    final saved = await showExpenseFormSheet(
      context: context,
      idUtilisateur: widget.idUtilisateur,
      categories: _categories,
      existing: d,
    );
    if (saved == true) await _load();
  }

  Future<void> _editRevenu(Revenu r) async {
    final saved = await showExpenseFormSheet(
      context: context,
      idUtilisateur: widget.idUtilisateur,
      categories: _categories,
      existingRevenu: r,
    );
    if (saved == true) await _load();
  }

  bool _hasExpenseOn(DateTime date) => _allExpenses.any(
        (d) =>
            d.dateDepense.year == date.year &&
            d.dateDepense.month == date.month &&
            d.dateDepense.day == date.day,
      );

  bool _hasRevenuOn(DateTime date) => _allRevenus.any(
        (r) =>
            r.dateRevenu.year == date.year &&
            r.dateRevenu.month == date.month &&
            r.dateRevenu.day == date.day,
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final daysInMonth =
        DateUtils.getDaysInMonth(_currentMonth.year, _currentMonth.month);
    final firstWeekday =
        DateTime(_currentMonth.year, _currentMonth.month, 1).weekday;
    final catMap = {for (final c in _categories) c.id!: c};

    final selectedExpenses = _selectedDay == null
        ? <Depense>[]
        : _allExpenses
            .where(
              (d) =>
                  d.dateDepense.year == _selectedDay!.year &&
                  d.dateDepense.month == _selectedDay!.month &&
                  d.dateDepense.day == _selectedDay!.day,
            )
            .toList();

    final selectedRevenus = _selectedDay == null
        ? <Revenu>[]
        : _allRevenus
            .where(
              (r) =>
                  r.dateRevenu.year == _selectedDay!.year &&
                  r.dateRevenu.month == _selectedDay!.month &&
                  r.dateRevenu.day == _selectedDay!.day,
            )
            .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.chevron_left),
                                onPressed: () {
                                  setState(() {
                                    _currentMonth = DateTime(
                                      _currentMonth.year,
                                      _currentMonth.month - 1,
                                    );
                                  });
                                },
                              ),
                              Text(
                                DateFormat('MMMM yyyy', 'fr_FR')
                                    .format(_currentMonth),
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: scheme.onSurface,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.chevron_right),
                                onPressed: () {
                                  setState(() {
                                    _currentMonth = DateTime(
                                      _currentMonth.year,
                                      _currentMonth.month + 1,
                                    );
                                  });
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: const ['L', 'M', 'M', 'J', 'V', 'S', 'D']
                                .map(
                                  (d) => SizedBox(
                                    width: 32,
                                    child: Text(
                                      d,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textMuted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 8),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: firstWeekday - 1 + daysInMonth,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              mainAxisSpacing: 6,
                              crossAxisSpacing: 6,
                            ),
                            itemBuilder: (context, index) {
                              final offset = index - (firstWeekday - 1);
                              if (offset < 0) return const SizedBox.shrink();
                              final day = offset + 1;
                              final date = DateTime(
                                _currentMonth.year,
                                _currentMonth.month,
                                day,
                              );
                              final hasExp = _hasExpenseOn(date);
                              final hasRev = _hasRevenuOn(date);
                              final isSelected = _selectedDay != null &&
                                  _selectedDay!.year == date.year &&
                                  _selectedDay!.month == date.month &&
                                  _selectedDay!.day == date.day;

                              return GestureDetector(
                                onTap: () =>
                                    setState(() => _selectedDay = date),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? scheme.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  alignment: Alignment.center,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '$day',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: isSelected
                                              ? Colors.white
                                              : scheme.onSurface,
                                        ),
                                      ),
                                      if (hasExp || hasRev)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 2),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (hasExp)
                                                Container(
                                                  width: 5,
                                                  height: 5,
                                                  decoration: BoxDecoration(
                                                    color: isSelected
                                                        ? Colors.white
                                                        : scheme.primary,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                              if (hasExp && hasRev)
                                                const SizedBox(width: 2),
                                              if (hasRev)
                                                Container(
                                                  width: 5,
                                                  height: 5,
                                                  decoration: BoxDecoration(
                                                    color: isSelected
                                                        ? Colors.white
                                                        : kRevenuColor,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _selectedDay == null
                        ? 'Sélectionnez un jour'
                        : 'Opérations du ${DateFormat('dd/MM/yyyy').format(_selectedDay!)}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (selectedExpenses.isEmpty && selectedRevenus.isEmpty)
                    Text(
                      'Aucune opération ce jour-là.',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    )
                  else ...[
                    ...selectedRevenus.map((r) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            onTap: () => _editRevenu(r),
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
                            ),
                            trailing: Text(
                              '+${_money(r.montant)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: kRevenuColor,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                    ...selectedExpenses.map((d) {
                      final cat = catMap[d.idCategorie];
                      final color = cat?.color ?? scheme.primary;
                      final icon = cat?.icon ?? Icons.category_outlined;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            onTap: () => _editExpense(d),
                            leading: CircleAvatar(
                              backgroundColor: color.withValues(alpha: 0.15),
                              child: Icon(icon, color: color, size: 20),
                            ),
                            title: Text(
                              d.description.isEmpty
                                  ? (cat?.nom ?? 'Dépense')
                                  : d.description,
                            ),
                            trailing: Text(
                              _money(d.montant),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAdd(),
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }
}