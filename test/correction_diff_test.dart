import 'package:flutter_test/flutter_test.dart';
import 'package:sadafm_mobile/design_system/correction_diff.dart';

void main() {
  test('highlights only changed English words and merges unchanged spans', () {
    final diff = computeCorrectionDiff(
      'I am very interesting in cinema.',
      'I am very interested in cinema.',
    );
    expect(diff.originalParts, const [
      CorrectionDiffPart(text: 'I am very ', changed: false),
      CorrectionDiffPart(text: 'interesting', changed: true),
      CorrectionDiffPart(text: ' in cinema.', changed: false),
    ]);
    expect(diff.correctedParts, const [
      CorrectionDiffPart(text: 'I am very ', changed: false),
      CorrectionDiffPart(text: 'interested', changed: true),
      CorrectionDiffPart(text: ' in cinema.', changed: false),
    ]);
  });

  test('handles Arabic Unicode words cleanly', () {
    final diff = computeCorrectionDiff(
      'أنا أذهب إلى المدرسة غدا',
      'أنا سأذهب إلى المدرسة غدا',
    );
    expect(diff.originalParts.where((p) => p.changed).map((p) => p.text), [
      'أذهب',
    ]);
    expect(diff.correctedParts.where((p) => p.changed).map((p) => p.text), [
      'سأذهب',
    ]);
  });

  test('handles identical sentences with no changed spans', () {
    final diff = computeCorrectionDiff(
      'Bonjour tout le monde',
      'Bonjour tout le monde',
    );
    expect(diff.originalParts.every((p) => !p.changed), isTrue);
    expect(diff.correctedParts.every((p) => !p.changed), isTrue);
  });
}
