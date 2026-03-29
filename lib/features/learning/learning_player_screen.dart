import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/lesson_content.dart';

class LearningPlayerScreen extends StatefulWidget {
  final int grade;
  final int lesson;

  const LearningPlayerScreen({
    super.key,
    required this.grade,
    required this.lesson,
  });

  @override
  State<LearningPlayerScreen> createState() => _LearningPlayerScreenState();
}

class _LearningPlayerScreenState extends State<LearningPlayerScreen> {
  late final List<SignItem> _signs;
  int _index = 0;

  // Mock correctness (later: CNN result)
  bool _isCorrect = false;

  // Track which sign indices are correct at least once
  final Set<int> _correctIndices = {};

  bool _savingComplete = false;

  @override
  void initState() {
    super.initState();
    _signs = lessonContent[widget.grade]?[widget.lesson] ?? const [];
  }

  void _prev() {
    if (_index > 0) {
      setState(() {
        _index--;
        _isCorrect = false;
      });
    }
  }

  void _next() {
    if (_index < _signs.length - 1) {
      setState(() {
        _index++;
        _isCorrect = false;
      });
    }
  }

  // Call this when the current sign is recognized as correct (CNN >= 80 later)
  void _markCurrentSignCorrect() {
    setState(() {
      _isCorrect = true;
      _correctIndices.add(_index);
    });
  }

  // Mock only (for now): toggle correct/incorrect
  void _toggleCorrectMock() {
    if (_isCorrect) {
      setState(() => _isCorrect = false);
    } else {
      _markCurrentSignCorrect();
    }
  }

  Future<void> _markLessonComplete() async {
    if (_savingComplete) return;

    setState(() => _savingComplete = true);

    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;
      final db = FirebaseFirestore.instance;

      final grade = widget.grade;
      final lesson = widget.lesson;

      final docRef = db
          .collection('users')
          .doc(uid)
          .collection('learning_progress')
          .doc('grade_$grade');

      final snap = await docRef.get();
      final data = snap.data() ?? {};

      final Map<String, dynamic> lessonsCompleted =
          (data['lessonsCompleted'] as Map<String, dynamic>?) ?? {};

      lessonsCompleted['$lesson'] = true;

      final completedCount =
          lessonsCompleted.values.where((v) => v == true).length;

      await docRef.set({
        'grade': grade,
        'lessonsTotal': 5,
        'lessonsCompleted': lessonsCompleted,
        'lessonsCompletedCount': completedCount,
        'completionRule': 'all_signs_correct_once',
        'lessonSignCount': _signs.length,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lesson marked as completed.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save completion: $e')),
      );
    } finally {
      if (mounted) setState(() => _savingComplete = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_signs.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text('Grade ${widget.grade} – Lesson ${widget.lesson}'),
        ),
        body: const Center(
          child: Text('No signs found for this lesson.'),
        ),
      );
    }

    final sign = _signs[_index];
    final isLast = _index == _signs.length - 1;

    final allCorrect = _correctIndices.length == _signs.length;
    final canComplete = isLast && allCorrect && !_savingComplete;

    return Scaffold(
      appBar: AppBar(
        title: Text('Grade ${widget.grade} – Lesson ${widget.lesson}'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Polished lesson progress header
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Lesson progress',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value: _signs.isEmpty
                            ? 0
                            : (_correctIndices.length / _signs.length)
                                .clamp(0.0, 1.0),
                        minHeight: 10,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${_correctIndices.length}/${_signs.length}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (allCorrect)
                  const Text(
                    '✓ All signs completed — you can finish the lesson',
                    style:
                        TextStyle(color: Colors.green, fontWeight: FontWeight.w700),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 900;

                  final panels = [
                    _panel(
                      title: 'Sign Image',
                      child: Center(
                        child: Text(
                          sign.imageAsset.isEmpty
                              ? 'Image placeholder'
                              : 'Asset: ${sign.imageAsset}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    _panel(
                      title: 'Name & Meaning',
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sign.name,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              sign.meaning,
                              style: const TextStyle(fontSize: 16),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Sign ${_index + 1} / ${_signs.length}',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _correctIndices.contains(_index)
                                  ? 'Status: Correct at least once'
                                  : 'Status: Not correct yet',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: _correctIndices.contains(_index)
                                    ? Colors.green
                                    : Colors.red,
                              ),
                            ),

                            const SizedBox(height: 16),
                            // Polished checklist: one icon per sign
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: List.generate(_signs.length, (i) {
                                final done = _correctIndices.contains(i);
                                return Icon(
                                  done
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  size: 18,
                                  color: done ? Colors.green : Colors.grey,
                                );
                              }),
                            ),
                          ],
                        ),
                      ),
                    ),
                    _panel(
                      title: 'Webcam',
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            height: 220,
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
                          Text(_isCorrect ? 'Correct (mock)' : 'Not correct (mock)'),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: _toggleCorrectMock,
                            child: const Text('Toggle correct (mock)'),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Label: ${sign.label}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ];

                  if (isWide) {
                    return Row(
                      children: [
                        Expanded(child: panels[0]),
                        const SizedBox(width: 12),
                        Expanded(child: panels[1]),
                        const SizedBox(width: 12),
                        Expanded(child: panels[2]),
                      ],
                    );
                  }

                  return ListView.separated(
                    itemCount: panels.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => SizedBox(height: 260, child: panels[i]),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _index == 0 ? null : _prev,
                    child: const Text('Previous'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: isLast ? null : _next,
                    child: const Text('Next'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: canComplete ? _markLessonComplete : null,
                    child: _savingComplete
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Complete Lesson'),
                  ),
                ),
              ],
            ),

            if (!allCorrect) ...[
              const SizedBox(height: 10),
              const Text(
                'Completion rule: You must get ALL signs correct at least once.',
                textAlign: TextAlign.center,
              ),
            ],
          ],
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
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}
