import 'package:flutter/material.dart';
import 'learning_player_screen.dart';

class LearningSelectScreen extends StatefulWidget {
  const LearningSelectScreen({super.key});

  @override
  State<LearningSelectScreen> createState() => _LearningSelectScreenState();
}

class _LearningSelectScreenState extends State<LearningSelectScreen> {
  int? _grade;
  int? _lesson;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Learning Module')),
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
                      _lesson = null;
                    });
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  value: _lesson,
                  decoration: const InputDecoration(
                    labelText: 'Select Lesson',
                    border: OutlineInputBorder(),
                  ),
                  items: _grade == null
                      ? []
                      : List.generate(
                          5,
                          (i) => DropdownMenuItem(
                            value: i + 1,
                            child: Text('Lesson ${i + 1}'),
                          ),
                        ),
                  onChanged: _grade == null ? null : (v) => setState(() => _lesson = v),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: (_grade != null && _lesson != null)
                        ? () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => LearningPlayerScreen(
                                  grade: _grade!,
                                  lesson: _lesson!,
                                ),
                              ),
                            );
                          }
                        : null,
                    child: const Text('Start Learning'),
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
