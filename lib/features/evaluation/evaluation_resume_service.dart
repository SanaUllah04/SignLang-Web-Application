import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EvaluationResumeState {
  final int grade;
  final int test;
  final int index;
  final int secondsLeft;
  final int correctCount;

  const EvaluationResumeState({
    required this.grade,
    required this.test,
    required this.index,
    required this.secondsLeft,
    required this.correctCount,
  });
}

class EvaluationResumeService {
  static String _stateKey() =>
      'eval_state_${FirebaseAuth.instance.currentUser!.uid}';

  static Future<EvaluationResumeState?> getState() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_stateKey());
    if (raw == null) return null;

    final parts = raw.split('|');
    if (parts.length != 5) return null;

    final g = int.tryParse(parts[0]);
    final t = int.tryParse(parts[1]);
    final idx = int.tryParse(parts[2]);
    final secs = int.tryParse(parts[3]);
    final correct = int.tryParse(parts[4]);

    if (g == null || t == null || idx == null || secs == null || correct == null) {
      return null;
    }

    return EvaluationResumeState(
      grade: g,
      test: t,
      index: idx,
      secondsLeft: secs,
      correctCount: correct,
    );
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_stateKey());
  }
}
