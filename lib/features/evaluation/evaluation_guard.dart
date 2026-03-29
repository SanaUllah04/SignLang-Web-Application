import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EvaluationGuard {
  static String _uid() => FirebaseAuth.instance.currentUser!.uid;

  static String _activeKey(String uid) => 'eval_active_$uid';
  static String _cooldownKey(String uid, int grade, int test) =>
      'eval_cooldown_${uid}_g${grade}_t${test}';

  /// Returns true if the user can start a new test now:
  /// - no other active attempt
  /// - not in cooldown for this specific grade/test
  static Future<bool> canStart(int grade, int test) async {
    final uid = _uid();
    final prefs = await SharedPreferences.getInstance();

    final active = prefs.getBool(_activeKey(uid)) ?? false;
    if (active) return false;

    final until = prefs.getInt(_cooldownKey(uid, grade, test));
    if (until != null && DateTime.now().millisecondsSinceEpoch < until) {
      return false;
    }

    return true;
  }

  /// Mark that an evaluation attempt is active (prevents starting another).
  static Future<void> markActive() async {
    final uid = _uid();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_activeKey(uid), true);
  }

  /// Clear the active attempt flag.
  static Future<void> clearActive() async {
    final uid = _uid();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_activeKey(uid));
  }

  /// Start a cooldown for this grade/test after finishing.
  static Future<void> setCooldown({
    required int grade,
    required int test,
    Duration cooldown = const Duration(minutes: 5),
  }) async {
    final uid = _uid();
    final prefs = await SharedPreferences.getInstance();
    final until = DateTime.now().add(cooldown).millisecondsSinceEpoch;
    await prefs.setInt(_cooldownKey(uid, grade, test), until);
  }

  /// Optional helper: remaining cooldown seconds (0 if none).
  static Future<int> cooldownSecondsLeft(int grade, int test) async {
    final uid = _uid();
    final prefs = await SharedPreferences.getInstance();
    final until = prefs.getInt(_cooldownKey(uid, grade, test));
    if (until == null) return 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    final diffMs = until - now;
    if (diffMs <= 0) return 0;
    return (diffMs / 1000).ceil();
  }
}
