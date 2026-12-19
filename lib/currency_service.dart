// ignore_for_file: deprecated_member_use
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CurrencyInfo {
  final String code;
  final String name;
  final String symbol;
  final int decimalDigits;

  const CurrencyInfo({
    required this.code,
    required this.name,
    required this.symbol,
    this.decimalDigits = 2,
  });
}

class CurrencyService extends ChangeNotifier {
  static final CurrencyService instance = CurrencyService._();
  CurrencyService._();

  static const List<CurrencyInfo> supportedCurrencies = [
    CurrencyInfo(code: 'EUR', name: 'Euro', symbol: '€'),
    CurrencyInfo(code: 'MAD', name: 'Dirham marocain', symbol: 'DH'),
    CurrencyInfo(code: 'USD', name: 'Dollar américain', symbol: '\$'),
    CurrencyInfo(code: 'GBP', name: 'Livre sterling', symbol: '£'),
    CurrencyInfo(code: 'CHF', name: 'Franc suisse', symbol: 'CHF'),
    CurrencyInfo(code: 'CAD', name: 'Dollar canadien', symbol: 'C\$'),
    CurrencyInfo(code: 'AUD', name: 'Dollar australien', symbol: 'A\$'),
    CurrencyInfo(code: 'JPY', name: 'Yen japonais', symbol: '¥', decimalDigits: 0),
    CurrencyInfo(code: 'CNY', name: 'Yuan chinois', symbol: '¥'),
    CurrencyInfo(code: 'AED', name: 'Dirham EAU', symbol: 'AED'),
    CurrencyInfo(code: 'SAR', name: 'Riyal saoudien', symbol: 'SAR'),
    CurrencyInfo(code: 'TND', name: 'Dinar tunisien', symbol: 'DT', decimalDigits: 3),
    CurrencyInfo(code: 'DZD', name: 'Dinar algérien', symbol: 'DA'),
    CurrencyInfo(code: 'XOF', name: 'Franc CFA', symbol: 'FCFA', decimalDigits: 0),
  ];

  static const Map<String, double> _fallbackRatesFromEur = {
    'EUR': 1.0,
    'MAD': 11.04,
    'USD': 1.08,
    'GBP': 0.85,
    'CHF': 0.95,
    'CAD': 1.48,
    'AUD': 1.65,
    'JPY': 162.0,
    'CNY': 7.80,
    'AED': 3.97,
    'SAR': 4.05,
    'TND': 3.35,
    'DZD': 145.0,
    'XOF': 655.0,
  };

  static const _prefsCurrencyKey = 'spendwise_display_currency';
  static const _prefsRatesKey = 'spendwise_rates_eur_json';
  static const _prefsRatesUpdatedKey = 'spendwise_rates_updated_at';
  static const _prefsDarkModeKey = 'spendwise_dark_mode';

  String _displayCode = 'EUR';
  Map<String, double> _ratesFromEur =
      Map<String, double>.from(_fallbackRatesFromEur);
  DateTime? _lastUpdated;
  bool _isLive = false;
  bool _darkMode = false;

  String get displayCode => _displayCode;
  DateTime? get lastUpdated => _lastUpdated;
  bool get isLive => _isLive;
  bool get darkMode => _darkMode;

  CurrencyInfo get displayInfo => infoFor(_displayCode);
  String get displaySymbol => displayInfo.symbol;

  CurrencyInfo infoFor(String code) {
    return supportedCurrencies.firstWhere(
      (c) => c.code == code,
      orElse: () => supportedCurrencies.first,
    );
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final savedCode = prefs.getString(_prefsCurrencyKey);
      if (savedCode != null &&
          supportedCurrencies.any((c) => c.code == savedCode)) {
        _displayCode = savedCode;
      }

      _darkMode = prefs.getBool(_prefsDarkModeKey) ?? false;

      final savedRatesJson = prefs.getString(_prefsRatesKey);
      if (savedRatesJson != null) {
        final decoded = jsonDecode(savedRatesJson) as Map<String, dynamic>;
        final parsed = <String, double>{};
        decoded.forEach((key, value) {
          if (value is num) parsed[key] = value.toDouble();
        });
        if (parsed.isNotEmpty) {
          _ratesFromEur = {..._fallbackRatesFromEur, ...parsed};
          _isLive = true;
        }
      }

      final updatedMillis = prefs.getInt(_prefsRatesUpdatedKey);
      if (updatedMillis != null) {
        _lastUpdated = DateTime.fromMillisecondsSinceEpoch(updatedMillis);
      }
    } catch (e) {
      debugPrint('CurrencyService init error: $e');
    }

    notifyListeners();
    refreshRates();
  }

  Future<bool> refreshRates() async {
    bool success = false;

    try {
      final response = await http
          .get(Uri.parse('https://open.er-api.com/v6/latest/EUR'))
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['result'] == 'success' && data['rates'] is Map) {
          final raw = Map<String, dynamic>.from(data['rates'] as Map);
          final updated = <String, double>{'EUR': 1.0};
          for (final currency in supportedCurrencies) {
            final v = raw[currency.code];
            if (v is num) updated[currency.code] = v.toDouble();
          }
          if (updated.length > 1) {
            _ratesFromEur = {..._fallbackRatesFromEur, ...updated};
            _isLive = true;
            _lastUpdated = DateTime.now();
            success = true;
          }
        }
      }
    } catch (e) {
      debugPrint('API open.er-api error: $e');
    }

    if (!success) {
      try {
        final response = await http
            .get(Uri.parse('https://api.frankfurter.app/latest?from=EUR'))
            .timeout(const Duration(seconds: 6));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          if (data['rates'] is Map) {
            final raw = Map<String, dynamic>.from(data['rates'] as Map);
            final updated = <String, double>{'EUR': 1.0};
            for (final currency in supportedCurrencies) {
              final v = raw[currency.code];
              if (v is num) updated[currency.code] = v.toDouble();
            }
            if (updated.length > 1) {
              _ratesFromEur = {..._fallbackRatesFromEur, ...updated};
              _isLive = true;
              _lastUpdated = DateTime.now();
              success = true;
            }
          }
        }
      } catch (e) {
        debugPrint('API frankfurter error: $e');
      }
    }

    if (success) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefsRatesKey, jsonEncode(_ratesFromEur));
        await prefs.setInt(
          _prefsRatesUpdatedKey,
          _lastUpdated!.millisecondsSinceEpoch,
        );
      } catch (_) {}
    }

    notifyListeners();
    return success;
  }

  Future<void> setDisplayCurrency(String code) async {
    if (!supportedCurrencies.any((c) => c.code == code)) return;
    if (_displayCode == code) return;
    _displayCode = code;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsCurrencyKey, code);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsDarkModeKey, value);
    } catch (_) {}
    notifyListeners();
  }

  Future<bool> loadDarkMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _darkMode = prefs.getBool(_prefsDarkModeKey) ?? false;
      return _darkMode;
    } catch (_) {
      return false;
    }
  }

  double getRateFromEur(String code) {
    return _ratesFromEur[code] ?? _fallbackRatesFromEur[code] ?? 1.0;
  }

  double fromBase(double amountEur) {
    return amountEur * getRateFromEur(_displayCode);
  }

  double toBase(double amountDisplay) {
    final rate = getRateFromEur(_displayCode);
    if (rate <= 0) return amountDisplay;
    return amountDisplay / rate;
  }

  String formatDisplayAmount(double displayAmount, {String? codeOverride}) {
    final info = codeOverride != null ? infoFor(codeOverride) : displayInfo;
    final pattern = info.decimalDigits == 0
        ? '#,##0'
        : '#,##0.${'0' * info.decimalDigits}';
    final formatted = NumberFormat(pattern, 'fr_FR').format(displayAmount);
    return '$formatted ${info.symbol}';
  }

  String formatFromBase(double amountEur) {
    return formatDisplayAmount(fromBase(amountEur));
  }

  String inputFromBase(double amountEur) {
    final converted = fromBase(amountEur);
    final info = displayInfo;
    final pattern = info.decimalDigits == 0
        ? '#,##0'
        : '#,##0.${'0' * info.decimalDigits}';
    return NumberFormat(pattern, 'fr_FR')
        .format(converted)
        .replaceAll('\u202f', '')
        .replaceAll('\u00a0', '')
        .replaceAll(' ', '')
        .replaceAll(',', '.');
  }

  String get rateSummary {
    final rate = getRateFromEur(_displayCode);
    final target = displayInfo;
    return '1 EUR = ${NumberFormat('#,##0.00', 'fr_FR').format(rate)} ${target.code} (${target.symbol})';
  }

  String get lastUpdatedLabel {
    if (_lastUpdated == null) return 'Taux de secours hors ligne';
    final dt = _lastUpdated!;
    final formatted = DateFormat('dd/MM/yyyy à HH:mm').format(dt);
    return '${_isLive ? 'Taux en direct' : 'Cache'} • $formatted';
  }
}