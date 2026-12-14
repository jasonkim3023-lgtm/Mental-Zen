import 'package:flutter_test/flutter_test.dart';
import 'package:mental_zen/features/insights/sentiment.dart';
import 'package:mental_zen/features/insights/weekly.dart';
import 'package:mental_zen/models/checkin.dart';

void main() {
  test('scores and negation', () {
    expect(baselineScore('happy and calm'), 1);
    expect(baselineScore('not happy'), -1);
    expect(baselineScore('a lecture at noon'), 0);
    expect(riskFlag('I want to die'), true);
    expect(riskFlag('I want to rest'), false);
  });
  test('tag effects require four days and comparisons', () {
    Checkin d(int mood, String tag) => Checkin(
      dayKey: '',
      mood: mood,
      tags: [tag],
      note: '',
      createdAt: DateTime(2026),
    );
    final days = [d(5, 'sleep'), d(4, 'sleep'), d(1, 'exams'), d(2, 'exams')];
    expect(tagEffects(days.take(3).toList()), isEmpty);
    expect(tagEffects(days).first.tag, 'sleep');
    expect(tagEffects(days).first.difference, 3);
  });
}
