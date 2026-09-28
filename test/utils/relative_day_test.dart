import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/utils/relative_day.dart';

void main() {
  final now = DateTime(2026, 9, 28, 9);

  test('names today and yesterday', () {
    expect(relativeDay(DateTime(2026, 9, 28, 0, 5), now), 'Today');
    expect(relativeDay(DateTime(2026, 9, 27, 23, 55), now), 'Yesterday');
  });

  test('shows a short date for older days', () {
    expect(relativeDay(DateTime(2026, 9, 25), now), 'Sep 25');
  });

  test('adds the year for another year', () {
    expect(relativeDay(DateTime(2025, 12, 31), now), 'Dec 31, 2025');
  });
}
