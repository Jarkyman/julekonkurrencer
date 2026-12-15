import 'package:shared_preferences/shared_preferences.dart';

/// Tracks which calendar entries are marked as "done today".
class DoneTodayService {
  static const _prefix = 'done_today_';

  Future<void> setDone(String entryId, DateTime day) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _keyFor(entryId);
    await prefs.setString(key, _dateKey(day));
  }

  Future<void> clearDone(String entryId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyFor(entryId));
  }

  Future<bool> isDone(String entryId, DateTime day) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyFor(entryId)) == _dateKey(day);
  }

  Future<Set<String>> doneIdsOn(DateTime day) async {
    final prefs = await SharedPreferences.getInstance();
    final dateKey = _dateKey(day);
    return {
      for (final key in prefs.getKeys())
        if (key.startsWith(_prefix) && prefs.getString(key) == dateKey)
          key.substring(_prefix.length),
    };
  }

  Future<void> clearAllNotToday() async {
    final prefs = await SharedPreferences.getInstance();
    final todayKey = _dateKey(DateTime.now());
    final keys = prefs.getKeys().where((k) => k.startsWith(_prefix));
    for (final key in keys) {
      final value = prefs.getString(key);
      if (value != todayKey) {
        await prefs.remove(key);
      }
    }
  }

  String _keyFor(String id) => '$_prefix$id';

  String _dateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
