// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import '../currency_service.dart';
import '../services.dart';
import 'calendar_screen.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import 'stats_screen.dart';

class MainShell extends StatefulWidget {
  final VoidCallback onLogout;
  const MainShell({super.key, required this.onLogout});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  int _refreshTick = 0;

  @override
  void initState() {
    super.initState();
    CurrencyService.instance.addListener(_onCurrencyChanged);
  }

  @override
  void dispose() {
    CurrencyService.instance.removeListener(_onCurrencyChanged);
    super.dispose();
  }

  void _onCurrencyChanged() {
    if (!mounted) return;
    setState(() => _refreshTick++);
  }

  void _bumpRefresh() {
    if (!mounted) return;
    setState(() => _refreshTick++);
  }

  @override
  Widget build(BuildContext context) {
    final userId = SessionService.currentUserId!;

    final pages = [
      DashboardScreen(
        key: ValueKey('dash_$_refreshTick'),
        idUtilisateur: userId,
        onDataChanged: _bumpRefresh,
      ),
      CalendarScreen(
        key: ValueKey('cal_$_refreshTick'),
        idUtilisateur: userId,
      ),
      HistoryScreen(
        key: ValueKey('hist_$_refreshTick'),
        idUtilisateur: userId,
        onDataChanged: _bumpRefresh,
      ),
      StatsScreen(
        key: ValueKey('stats_$_refreshTick'),
        idUtilisateur: userId,
        onDataChanged: _bumpRefresh,
      ),
      ProfileScreen(
        key: ValueKey('prof_$_refreshTick'),
        onLogout: widget.onLogout,
        onSettingsChanged: _bumpRefresh,
        onDataChanged: _bumpRefresh,
      ),
    ];

    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Calendrier',
          ),
          NavigationDestination(
            icon: Icon(Icons.list),
            label: 'Historique',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart),
            label: 'Stats',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}