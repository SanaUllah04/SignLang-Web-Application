import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  int _grade = 1;
  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;

    final learningDocRef = db
        .collection('users')
        .doc(_uid)
        .collection('learning_progress')
        .doc('grade_$_grade');

    // No composite indexes: order only, filter in Dart
    final allAttemptsQuery = db
        .collection('users')
        .doc(_uid)
        .collection('test_attempts')
        .orderBy('createdAt', descending: true);

    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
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
              onChanged: (v) => setState(() => _grade = v ?? 1),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                children: [
                  StreamBuilder<DocumentSnapshot>(
                    stream: learningDocRef.snapshots(),
                    builder: (context, snapshot) {
                      final data =
                          snapshot.data?.data() as Map<String, dynamic>?;

                      final lessonsCompleted =
                          (data?['lessonsCompleted'] as Map<String, dynamic>?) ??
                              {};
                      final completedCount =
                          (data?['lessonsCompletedCount'] as int?) ??
                              lessonsCompleted.values
                                  .where((v) => v == true)
                                  .length;

                      final lessonsTotal = 5;
                      final progress = lessonsTotal == 0
                          ? 0.0
                          : (completedCount / lessonsTotal).clamp(0.0, 1.0);

                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Lessons',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: LinearProgressIndicator(value: progress),
                                  ),
                                  const SizedBox(width: 12),
                                  Text('$completedCount/$lessonsTotal'),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: List.generate(lessonsTotal, (i) {
                                  final lessonNo = i + 1;
                                  final done =
                                      lessonsCompleted['$lessonNo'] == true;
                                  return Chip(
                                    label: Text('Lesson $lessonNo'),
                                    backgroundColor:
                                        done ? Colors.green.shade100 : null,
                                  );
                                }),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Rule: All signs correct at least once',
                                style: TextStyle(fontSize: 12, color: Colors.black54),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 12),

                  StreamBuilder<QuerySnapshot>(
                    stream: allAttemptsQuery.snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Text(
                              'Failed to load tests: ${snapshot.error}',
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        );
                      }

                      if (!snapshot.hasData) {
                        return const Card(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        );
                      }

                      final docs = snapshot.data!.docs.where((d) {
                        final data = d.data() as Map<String, dynamic>;
                        final g = (data['grade'] as num?)?.toInt();
                        return g == _grade;
                      }).toList();

                      // Latest per test
                      final Map<int, Map<String, dynamic>> latestByTest = {};
                      for (final d in docs) {
                        final data = d.data() as Map<String, dynamic>;
                        final t = (data['test'] as num?)?.toInt() ?? 0;
                        if (t >= 1 && t <= 5 && !latestByTest.containsKey(t)) {
                          latestByTest[t] = data;
                        }
                        if (latestByTest.length == 5) break;
                      }

                      final testsTotal = 5;
                      final taken = latestByTest.length;
                      final progress = testsTotal == 0
                          ? 0.0
                          : (taken / testsTotal).clamp(0.0, 1.0);

                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Tests',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: LinearProgressIndicator(value: progress),
                                  ),
                                  const SizedBox(width: 12),
                                  Text('$taken/$testsTotal'),
                                ],
                              ),
                              const SizedBox(height: 14),

                              ...List.generate(testsTotal, (i) {
                                final testNo = i + 1;
                                final entry = latestByTest[testNo];

                                if (entry == null) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      children: const [
                                        Expanded(child: Text('Test')),
                                        Text('Not taken'),
                                      ],
                                    ),
                                  ).copyWithLabel(testNo);
                                }

                                final score = (entry['score'] as num?)?.toInt() ?? 0;
                                final correct = (entry['correct'] as num?)?.toInt() ?? 0;
                                final total = (entry['total'] as num?)?.toInt() ?? 0;

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'Test $testNo',
                                          style: const TextStyle(fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      Text('$score% ($correct/$total)'),
                                    ],
                                  ),
                                );
                              }),
                              const SizedBox(height: 4),
                              Text(
                                'Attempts stored for Grade $_grade: ${docs.length}',
                                style: const TextStyle(fontSize: 12, color: Colors.black54),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension _RowLabel on Widget {
  Widget copyWithLabel(int testNo) {
    if (this is! Padding) return this;
    final p = this as Padding;
    return Padding(
      padding: p.padding,
      child: Row(
        children: [
          Expanded(child: Text('Test $testNo', style: const TextStyle(fontWeight: FontWeight.w600))),
          const Text('Not taken'),
        ],
      ),
    );
  }
}
