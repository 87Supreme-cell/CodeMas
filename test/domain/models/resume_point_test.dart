import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';

void main() {
  final point = ResumePoint(
    lessonId: 'naming',
    sectionId: 'naming.dart',
    updatedAt: DateTime.utc(2026, 9, 27, 10, 30),
  );

  test('round-trips through JSON', () {
    expect(ResumePoint.fromJson(point.toJson()), point);
    expect(point.toJson()['updatedAt'], '2026-09-27T10:30:00.000Z');
  });

  test('rejects a date that is not ISO-8601', () {
    expect(
      () => ResumePoint.fromJson(point.toJson()..['updatedAt'] = 'yesterday'),
      throwsFormatException,
    );
  });
}
