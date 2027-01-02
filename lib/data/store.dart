import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../core/l10n.dart';
import 'content.dart';

/// One line in the log: a date, and what was recorded on it.
///
/// Both figures are optional so a person can record a weigh-in without an
/// activity figure, or the other way round. Nothing is ever invented for a
/// missing one: an empty weight is empty, not zero.
class LogEntry {
  LogEntry({required this.id, required this.date, this.weight, this.minutes});

  final String id;

  /// Date only, stored as yyyy-mm-dd so two devices sort the same way.
  final String date;
  final double? weight;
  final int? minutes;

  DateTime get when => DateTime.tryParse(date) ?? DateTime(2000);

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        if (weight != null) 'w': weight,
        if (minutes != null) 'm': minutes,
      };

  static LogEntry? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final date = raw['date'];
    if (id is! String || date is! String) return null;
    return LogEntry(
      id: id,
      date: date,
      weight: (raw['w'] as num?)?.toDouble(),
      minutes: (raw['m'] as num?)?.toInt(),
    );
  }
}

/// Everything the screens read and change, in one object.
class AppController extends ChangeNotifier {
  AppController({
    required this.content,
    required this.prefs,
    DateTime Function()? now,
  }) : _now = now ?? (() => clock.now());

  final Content content;
  final SharedPreferences prefs;
  final DateTime Function() _now;

  static const String _logKey = 'log_entries';
  static const String _bonusKey = 'log_bonus';
  static const String _doneKey = 'plan_done';
  static const String _plateKey = 'plate_selection';
  static const String _languageKey = 'language';
  static const String _reminderKey = 'reminder';
  static const String _reminderTimeKey = 'reminder_time';
  static const String _introKey = 'intro_seen';

  List<LogEntry> _entries = [];
  List<LogEntry> get entries => List.unmodifiable(_entries);

  int _bonus = 0;
  int get bonusEntries => _bonus;

  Set<int> _doneDays = {};
  Set<int> get doneDays => Set.unmodifiable(_doneDays);

  /// The plate being built: food ids per section.
  Map<String, Set<String>> _plate = {'veg': {}, 'carb': {}, 'pro': {}};
  Map<String, Set<String>> get plate => _plate;

  String _language = 'system';
  String get language => _language;
  String get resolvedLanguage => _language == 'system'
      ? (WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'ar' ? 'ar' : 'en')
      : _language;
  bool get arabic => resolvedLanguage == 'ar';

  bool _reminder = false;
  bool get reminder => _reminder;

  int _reminderHour = 8;
  int _reminderMinute = 0;
  int get reminderHour => _reminderHour;
  int get reminderMinute => _reminderMinute;

  bool _introSeen = false;
  bool get introSeen => _introSeen;

  L _stringsEn = const L('en', {});
  L _stringsAr = const L('ar', {});
  L get strings => arabic ? _stringsAr : _stringsEn;
  L stringsFor(String code) => code == 'ar' ? _stringsAr : _stringsEn;

  Future<void> load() async {
    _entries = [
      for (final raw in (jsonDecode(prefs.getString(_logKey) ?? '[]') as List))
        if (LogEntry.fromJson(raw) != null) LogEntry.fromJson(raw)!,
    ]..sort((a, b) => b.date.compareTo(a.date));
    _bonus = prefs.getInt(_bonusKey) ?? 0;
    _doneDays = {
      for (final v in (jsonDecode(prefs.getString(_doneKey) ?? '[]') as List))
        if (v is num) v.toInt(),
    };
    final plateRaw = jsonDecode(prefs.getString(_plateKey) ?? '{}');
    if (plateRaw is Map) {
      for (final section in ['veg', 'carb', 'pro']) {
        final list = plateRaw[section];
        if (list is List) _plate[section] = {for (final id in list) '$id'};
      }
    }
    _language = prefs.getString(_languageKey) ?? 'system';
    _reminder = prefs.getBool(_reminderKey) ?? false;
    final time = prefs.getString(_reminderTimeKey) ?? '08:00';
    final parts = time.split(':');
    _reminderHour = int.tryParse(parts.first) ?? 8;
    _reminderMinute = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    _introSeen = prefs.getBool(_introKey) ?? false;
    notifyListeners();
  }

  /// Called once at boot with both language tables, so a screen can be built
  /// in either language without reloading anything.
  void useStrings(Map<String, Map<String, String>> tables) {
    _stringsEn = L('en', tables['en'] ?? const {});
    _stringsAr = L('ar', tables['ar'] ?? const {});
  }

  Future<void> setLanguage(String value) async {
    _language = value;
    await prefs.setString(_languageKey, value);
    notifyListeners();
  }

  Future<void> markIntroSeen() async {
    _introSeen = true;
    await prefs.setBool(_introKey, true);
    notifyListeners();
  }

  // ---- the log -----------------------------------------------------------

  int get freeAllowance => AppConfig.freeLogLimit + _bonus;

  /// True when the next entry would be past the free allowance.
  bool get atFreeLimit => _entries.length >= freeAllowance;

  int get freeLeft => (freeAllowance - _entries.length).clamp(0, 1 << 30);

  Future<void> addBonusEntries(int count) async {
    _bonus += count;
    await prefs.setInt(_bonusKey, _bonus);
    notifyListeners();
  }

  Future<bool> saveEntry(LogEntry entry) async {
    final index = _entries.indexWhere((e) => e.id == entry.id);
    final existing = index >= 0;
    if (!existing && atFreeLimit) return false;
    if (existing) {
      _entries[index] = entry;
    } else {
      _entries.add(entry);
    }
    _entries.sort((a, b) => b.date.compareTo(a.date));
    await _persistLog();
    notifyListeners();
    return true;
  }

  Future<void> deleteEntry(String id) async {
    _entries.removeWhere((e) => e.id == id);
    await _persistLog();
    notifyListeners();
  }

  Future<void> _persistLog() async {
    await prefs.setString(
      _logKey,
      jsonEncode([for (final e in _entries) e.toJson()]),
    );
  }

  /// The newest entry that carries a weight, and the first one: the two
  /// figures the change is measured between.
  LogEntry? get firstWeight {
    for (final e in _entries.reversed) {
      if (e.weight != null) return e;
    }
    return null;
  }

  LogEntry? get latestWeight {
    for (final e in _entries) {
      if (e.weight != null) return e;
    }
    return null;
  }

  double? get weightChange {
    final first = firstWeight;
    final latest = latestWeight;
    if (first == null || latest == null || first.id == latest.id) return null;
    return latest.weight! - first.weight!;
  }

  /// Minutes recorded in the seven days up to today, inclusive.
  int get minutesThisWeek {
    final today = DateTime(_now().year, _now().month, _now().day);
    final from = today.subtract(const Duration(days: 6));
    var total = 0;
    for (final e in _entries) {
      final day = DateTime(e.when.year, e.when.month, e.when.day);
      if (day.isBefore(from) || day.isAfter(today)) continue;
      total += e.minutes ?? 0;
    }
    return total;
  }

  /// The 5% to 7% band the CDC prevention programme works in, from the first
  /// recorded weight. Null until there is one.
  (double, double)? get targetBand {
    final first = firstWeight?.weight;
    if (first == null || first <= 0) return null;
    return (first * 0.95, first * 0.93);
  }

  // ---- the plan ----------------------------------------------------------

  bool dayDone(int day) => _doneDays.contains(day);

  Future<void> toggleDay(int day) async {
    if (!_doneDays.remove(day)) _doneDays.add(day);
    await prefs.setString(_doneKey, jsonEncode(_doneDays.toList()..sort()));
    notifyListeners();
  }

  MealDay day(int day) =>
      content.days.firstWhere((d) => d.day == day, orElse: () => content.days.first);

  /// Today's plan day: the first day not marked done, so the plan walks forward
  /// without asking anyone to remember where they were.
  int get currentDay {
    for (final d in content.days) {
      if (!_doneDays.contains(d.day)) return d.day;
    }
    return content.days.last.day;
  }

  // ---- the plate ---------------------------------------------------------

  Set<String> section(String key) => _plate[key] ?? {};

  bool onPlate(String section, String id) => _plate[section]?.contains(id) ?? false;

  Future<void> toggleFood(String section, String id) async {
    final set = _plate[section] ??= {};
    if (!set.remove(id)) set.add(id);
    await prefs.setString(
      _plateKey,
      jsonEncode({for (final e in _plate.entries) e.key: e.value.toList()}),
    );
    notifyListeners();
  }

  Future<void> clearPlate() async {
    _plate = {'veg': {}, 'carb': {}, 'pro': {}};
    await prefs.remove(_plateKey);
    notifyListeners();
  }

  /// The plate is balanced when all three parts are there and the vegetables
  /// are at least as many as the carbohydrate foods: the plate method asks for
  /// half vegetables against a quarter carbohydrate, and the count is the only
  /// thing an app can see without asking for portions.
  bool get plateBalanced {
    final veg = section('veg').length;
    final carb = section('carb').length;
    final pro = section('pro').length;
    if (veg == 0 || carb == 0 || pro == 0) return false;
    return veg >= carb;
  }

  /// The highest glycemic index among the carbohydrate foods on the plate.
  int? get plateTopGi {
    int? top;
    for (final id in section('carb')) {
      final food = content.food(id);
      final gi = food?.gi;
      if (gi == null) continue;
      if (top == null || gi > top) top = gi;
    }
    return top;
  }

  // ---- reminder ----------------------------------------------------------

  Future<void> setReminder({required bool on, int? hour, int? minute}) async {
    _reminder = on;
    if (hour != null) _reminderHour = hour;
    if (minute != null) _reminderMinute = minute;
    await prefs.setBool(_reminderKey, on);
    await prefs.setString(
      _reminderTimeKey,
      '${_reminderHour.toString().padLeft(2, '0')}:${_reminderMinute.toString().padLeft(2, '0')}',
    );
    notifyListeners();
  }
}
