import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/lesson_content.dart';
import 'evaluation_guard.dart';

class EvaluationPlayerScreen extends StatefulWidget {
  final int grade;
  final int test; // 1..5 maps to lesson 1..5

  const EvaluationPlayerScreen({
    super.key,
    required this.grade,
    required this.test,
  });

  @override
  State<EvaluationPlayerScreen> createState() => _EvaluationPlayerScreenState();
}

class _EvaluationPlayerScreenState extends State<EvaluationPlayerScreen> {
  late final List<SignItem> _signs;

  int _index = 0;

  bool _isCorrect = false; // mock CNN output
  int _correctCount = 0;

  static const int _secondsPerSign = 60;
  int _secondsLeft = _secondsPerSign;

  Timer? _countdownTimer;
  Timer? _advanceTimer;

  bool _lockedThisSign = false;
  bool _restored = false;

  String get _stateKey => 'eval_state_${FirebaseAuth.instance.currentUser!.uid}';

  @override
  void initState() {
    super.initState();
    _signs = lessonContent[widget.grade]?[widget.test] ?? const [];
    _restoreOrStart();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _advanceTimer?.cancel();
    super.dispose();
  }

  Future<void> _restoreOrStart() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_stateKey);

    if (raw != null) {
      // Very simple encoding: grade|test|index|secondsLeft|correctCount
      final parts = raw.split('|');
      if (parts.length == 5) {
        final g = int.tryParse(parts[0]);
        final t = int.tryParse(parts[1]);
        final idx = int.tryParse(parts[2]);
        final secs = int.tryParse(parts[3]);
        final correct = int.tryParse(parts[4]);

        if (g == widget.grade &&
            t == widget.test &&
            idx != null &&
            secs != null &&
            correct != null &&
            idx >= 0 &&
            secs >= 0 &&
            idx < _signs.length) {
          setState(() {
            _index = idx;
            _secondsLeft = secs.clamp(0, _secondsPerSign);
            _correctCount = correct.clamp(0, _signs.length);
            _restored = true;
            _isCorrect = false;
            _lockedThisSign = false;
          });

          _startCountdown(resume: true);
          return;
        }
      }
    }

    // No valid restore => start fresh
    setState(() {
      _index = 0;
      _secondsLeft = _secondsPerSign;
      _correctCount = 0;
      _restored = false;
      _isCorrect = false;
      _lockedThisSign = false;
    });

    await _saveState();
    _startCountdown(resume: false);
  }

  Future<void> _saveState() async {
    final prefs = await SharedPreferences.getInstance();
    final raw =
        '${widget.grade}|${widget.test}|$_index|$_secondsLeft|$_correctCount';
    await prefs.setString(_stateKey, raw);
  }

  Future<void> _clearState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_stateKey);
  }

  void _startCountdown({required bool resume}) {
    _countdownTimer?.cancel();
    _advanceTimer?.cancel();

    if (!resume) {
      setState(() {
        _secondsLeft = _secondsPerSign;
        _isCorrect = false;
        _lockedThisSign = false;
      });
    } else {
      setState(() {
        _isCorrect = false;
        _lockedThisSign = false;
      });
    }

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) async {
      if (!mounted) return;
      if (_lockedThisSign) return;

      if (_secondsLeft <= 1) {
        t.cancel();
        _onTimeUp();
        return;
      }

      setState(() => _secondsLeft--);
      await _saveState();
    });
  }

  Future<void> _advanceToNextSignOrFinish() async {
    if (_index < _signs.length - 1) {
      setState(() {
        _index++;
      });
      _secondsLeft = _secondsPerSign;
      _isCorrect = false;
      _lockedThisSign = false;
      await _saveState();
      _startCountdown(resume: false);
    } else {
      await _finish();
    }
  }

  Future<void> _onTimeUp() async {
    if (_lockedThisSign) return;
    _lockedThisSign = true;

    // Time up counts as incorrect, move on
    await _advanceToNextSignOrFinish();
  }

  void _setCorrect(bool v) {
    if (_lockedThisSign) return;

    setState(() => _isCorrect = v);

    if (v) {
      _lockedThisSign = true;
      _countdownTimer?.cancel();

      _correctCount++;

      _advanceTimer = Timer(const Duration(milliseconds: 800), () async {
        if (!mounted) return;
        await _advanceToNextSignOrFinish();
      });
    }
  }

  Future<void> _finish() async {
    _countdownTimer?.cancel();
    _advanceTimer?.cancel();

    final total = _signs.length;
    final score = total == 0 ? 0 : ((_correctCount / total) * 100).round();

    final uid = FirebaseAuth.instance.currentUser!.uid;
    final db = FirebaseFirestore.instance;

    await db.collection('users').doc(uid).collection('test_attempts').add({
      'grade': widget.grade,
      'test': widget.test,
      'score': score,
      'correct': _correctCount,
      'total': total,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Guard integration
    await EvaluationGuard.clearActive();
    await EvaluationGuard.setCooldown(
      grade: widget.grade,
      test: widget.test,
      cooldown: const Duration(minutes: 5),
    );

    await _clearState();

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Test Complete'),
        content: Text('Score: $score%\nCorrect: $_correctCount / $total'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // dialog
              Navigator.of(context).pop(); // back
            },
            child: const Text('Done'),
          )
        ],
      ),
    );
  }

  Future<bool> _onWillPop() async {
    // If user exits mid-test, clear "active" so they can start again.
    // (Keeps saved state, so Home can still offer Resume if you want.)
    await EvaluationGuard.clearActive();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (_signs.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('Grade ${widget.grade} – Test ${widget.test}')),
        body: const Center(child: Text('No signs found for this test.')),
      );
    }

    final sign = _signs[_index];

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(title: Text('Grade ${widget.grade} – Test ${widget.test}')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;

              final left = _panel(
                title: 'Perform this sign',
                child: Center(
                  child: Text(
                    sign.name,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                    textAlign: TextAlign.center,
                  ),
                ),
              );

              final right = _panel(
                title: 'Webcam',
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
  height: 160, // increased size
  width: 160,
  child: Stack(
    alignment: Alignment.center,
    children: [
      SizedBox(
        height: 160,
        width: 160,
        child: CircularProgressIndicator(
          value: _secondsLeft / _secondsPerSign,
          strokeWidth: 12, // thicker ring
        ),
      ),
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$_secondsLeft',
            style: const TextStyle(
              fontSize: 36, // larger number
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'sec',
            style: TextStyle(fontSize: 14, color: Colors.black54),
          ),
        ],
      ),
    ],
  ),
),
const SizedBox(height: 10),
if (_restored)
  const Text(
    'Resumed after refresh',
    style: TextStyle(fontSize: 12, color: Colors.black54),
  ),
const SizedBox(height: 12),

const Text(
  'seconds left',
  style: TextStyle(fontSize: 12, color: Colors.black54),
),
if (_restored) ...[
  const SizedBox(height: 4),
  const Text(
    'Resumed after refresh',
    style: TextStyle(fontSize: 12, color: Colors.black54),
  ),
],
const SizedBox(height: 10),

                    Container(
                      height: 260,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          width: 4,
                          color: _isCorrect ? Colors.green : Colors.red,
                        ),
                      ),
                      child: const Center(child: Text('Webcam feed here')),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _isCorrect
                          ? 'Correct (mock) → advancing...'
                          : (_lockedThisSign
                              ? 'Time up → advancing...'
                              : 'Waiting for correct sign...'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () => _setCorrect(!_isCorrect),
                      child: const Text('Toggle correct (mock)'),
                    ),
                    const SizedBox(height: 8),
                    Text('Sign ${_index + 1} / ${_signs.length}'),
                  ],
                ),
              );

              if (isWide) {
                return Row(
                  children: [
                    Expanded(child: left),
                    const SizedBox(width: 12),
                    Expanded(child: right),
                  ],
                );
              }

              return ListView(
                children: [
                  SizedBox(height: 240, child: left),
                  const SizedBox(height: 12),
                  SizedBox(height: 440, child: right),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _panel({required String title, required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              color: Colors.black12.withOpacity(0.05),
            ),
            child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
