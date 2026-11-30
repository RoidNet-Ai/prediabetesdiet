import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// A weight (kg) or activity (minutes) entry.
class Entry {
  Entry(this.date, this.weight, this.value);
  final DateTime date;
  final bool weight;
  final double value;
  Map<String, dynamic> toJson() => {'d': date.millisecondsSinceEpoch, 't': weight ? 'w' : 'a', 'v': value};
  static Entry fromJson(Map<String, dynamic> m) =>
      Entry(DateTime.fromMillisecondsSinceEpoch(m['d'] as int), m['t'] == 'w', (m['v'] as num).toDouble());
}

class Progress {
  Progress(this.start, this.latest);
  final double start, latest;
  double get changePct => (latest - start) / start * 100;
  double get goalLo => start * 0.05;
  double get goalHi => start * 0.07;
  double get lostKg => start - latest;
}

class LogStore {
  LogStore._();
  static const _key = 'pd_log';
  static const freeLimit = 30;
  static const weeklyGoal = 150;

  static Entry? weightOf(String s, DateTime now) {
    final v = double.tryParse(s.trim().replaceAll(',', '.'));
    return (v == null || v < 30 || v > 300) ? null : Entry(now, true, v);
  }

  static Entry? activityOf(String s, DateTime now) {
    final v = double.tryParse(s.trim().replaceAll(',', '.'));
    return (v == null || v < 1 || v > 600) ? null : Entry(now, false, v);
  }

  /// Newest first.
  static Future<List<Entry>> load() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null) return [];
    final l = [for (final m in jsonDecode(raw) as List) Entry.fromJson(m as Map<String, dynamic>)];
    l.sort((a, b) => b.date.compareTo(a.date));
    return l;
  }

  static Future<void> _save(List<Entry> l) async =>
      (await SharedPreferences.getInstance()).setString(_key, jsonEncode([for (final e in l) e.toJson()]));

  static Future<void> add(Entry e) async => _save([e, ...await load()]);

  static Future<void> removeAt(int i) async {
    final l = await load();
    if (i >= 0 && i < l.length) l.removeAt(i);
    await _save(l);
  }

  static Future<void> clear() async => (await SharedPreferences.getInstance()).remove(_key);

  static List<Entry> visible(List<Entry> all, bool pro) => pro ? all : all.take(freeLimit).toList();

  /// Minutes in the 7 days ending [now].
  static double weekMinutes(List<Entry> all, DateTime now) {
    final from = now.subtract(const Duration(days: 7));
    return all.where((e) => !e.weight && e.date.isAfter(from) && !e.date.isAfter(now)).fold(0.0, (a, e) => a + e.value);
  }

  /// First and latest weight; null with fewer than 1 weight entry.
  static Progress? progress(List<Entry> all) {
    final w = all.where((e) => e.weight).toList()..sort((a, b) => a.date.compareTo(b.date));
    return w.isEmpty ? null : Progress(w.first.value, w.last.value);
  }
}
