import 'package:flutter/material.dart';
import 'evaluation_player_screen.dart';
import 'evaluation_guard.dart';

class EvaluationSelectScreen extends StatefulWidget {
  const EvaluationSelectScreen({super.key});

  @override
  State<EvaluationSelectScreen> createState() => _EvaluationSelectScreenState();
}

class _EvaluationSelectScreenState extends State<EvaluationSelectScreen> {
  int? _grade;
  int? _test;

  bool _starting = false;
  String? _msg;

  Future<void> _startTest() async {
    if (_grade == null || _test == null) return;

    setState(() {
      _starting = true;
      _msg = null;
    });

    try {
      final ok = await EvaluationGuard.canStart(_grade!, _test!);
      if (!ok) {
        final secs = await EvaluationGuard.cooldownSecondsLeft(_grade!, _test!);
        setState(() {
          _msg = secs > 0
              ? 'Cooldown active. Try again in ${secs}s.'
              : 'You already have an active test. Please resume it from Home.';
        });
        return;
      }

      await EvaluationGuard.markActive();

      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => EvaluationPlayerScreen(
            grade: _grade!,
            test: _test!,
          ),
        ),
      );
    } catch (e) {
      setState(() => _msg = 'Failed to start test: $e');
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Evaluation Module')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                DropdownButtonFormField<int>(
                  value: _grade,
                  decoration: const InputDecoration(
                    labelText: 'Select Grade',
                    border: OutlineInputBorder(),
                  ),
                  items: List.generate(
                    5,
                    (i) => DropdownMenuItem(
                      value: i + 1,
                      child: Text('Grade ${i + 1}'),
                    ),
                  ),
                  onChanged: (v) {
                    setState(() {
                      _grade = v;
                      _test = null;
                      _msg = null;
                    });
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  value: _test,
                  decoration: const InputDecoration(
                    labelText: 'Select Test',
                    border: OutlineInputBorder(),
                  ),
                  items: _grade == null
                      ? const []
                      : List.generate(
                          5,
                          (i) => DropdownMenuItem(
                            value: i + 1,
                            child: Text('Test ${i + 1}'),
                          ),
                        ),
                  onChanged: _grade == null
                      ? null
                      : (v) => setState(() {
                            _test = v;
                            _msg = null;
                          }),
                ),
                const SizedBox(height: 16),

                if (_msg != null) ...[
                  Text(_msg!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                ],

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: (_grade != null && _test != null && !_starting)
                        ? _startTest
                        : null,
                    child: _starting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Start Test'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
