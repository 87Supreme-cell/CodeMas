import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/recent_lessons.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';

ResumePoint _point(String lessonId, {String section = 'intro', int day = 1}) =>
    ResumePoint(
      lessonId: lessonId,
      sectionId: '$lessonId.$section',
      updatedAt: DateTime.utc(2026, 9, day),
    );

void main() {
  test('puts the newest point first', () {
    final recent = recentWith([_point('a')], _point('b'));

    expect(recent.map((p) => p.lessonId), ['b', 'a']);
  });

  test('keeps one entry per lesson, moving it to the front', () {
    final recent = recentWith(
      [_point('a'), _point('b')],
      _point('b', section: 'code', day: 2),
    );

    expect(recent.map((p) => p.lessonId), ['b', 'a']);
    expect(recent.first.sectionId, 'b.code');
  });

  test('keeps at most maxRecentLessons', () {
    var recent = <ResumePoint>[];
    for (var i = 0; i < maxRecentLessons + 2; i++) {
      recent = recentWith(recent, _point('l$i'));
    }

    expect(recent, hasLength(maxRecentLessons));
    expect(recent.first.lessonId, 'l${maxRecentLessons + 1}');
  });

  test('removes the entry for one lesson', () {
    final recent = recentWithout([_point('a'), _point('b')], 'a');

    expect(recent.map((p) => p.lessonId), ['b']);
  });

  test('returns lists that cannot be changed', () {
    expect(() => recentWith(const [], _point('a')).add(_point('b')),
        throwsUnsupportedError);
  });
}
