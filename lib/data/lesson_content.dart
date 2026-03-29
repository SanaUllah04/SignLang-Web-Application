class SignItem {
  final String name;
  final String meaning;
  final String imageAsset; // placeholder for now
  final String label;      // model class label later

  const SignItem({
    required this.name,
    required this.meaning,
    required this.imageAsset,
    required this.label,
  });
}

/// grades 1..5
/// lessons 1..5
/// each lesson has 5 signs (sample placeholders; you will replace with real content)
final Map<int, Map<int, List<SignItem>>> lessonContent = {
  for (int grade = 1; grade <= 5; grade++)
    grade: {
      for (int lesson = 1; lesson <= 5; lesson++)
        lesson: List.generate(
          10,
          (i) => SignItem(
            name: 'G$grade L$lesson - Sign ${i + 1}',
            meaning: 'Meaning for G$grade L$lesson - Sign ${i + 1}',
            imageAsset: '', // add asset path later
            label: 'g${grade}_l${lesson}_s${i + 1}',
          ),
        ),
    },
};
