import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/services/session_service.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';
import 'package:reading_good_code/utils/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SessionService> _serviceWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return SessionService(await SharedPreferences.getInstance());
}

void main() {
  final point = ResumePoint(
    lessonId: 'naming',
    sectionId: 'naming.dart',
    updatedAt: DateTime.utc(2026, 9, 27),
  );

  test('has no language or resume point at first', () async {
    final service = await _serviceWith({});

    expect(service.readLanguage(), isNull);
    expect((service.readResume() as Ok<ResumePoint?>).value, isNull);
  });

  test('reads back the language it wrote, and clears it', () async {
    final service = await _serviceWith({});

    await service.writeLanguage(CodeLanguage.csharp);
    expect(service.readLanguage(), CodeLanguage.csharp);

    await service.clearLanguage();
    expect(service.readLanguage(), isNull);
  });

  test('ignores a saved language this build does not have', () async {
    final service = await _serviceWith({'session.language': 'cobol'});

    expect(service.readLanguage(), isNull);
  });

  test('reads back the resume point it wrote, and clears it', () async {
    final service = await _serviceWith({});

    await service.writeResume(point);
    expect((service.readResume() as Ok<ResumePoint?>).value, point);

    await service.clearResume();
    expect((service.readResume() as Ok<ResumePoint?>).value, isNull);
  });

  test('returns an error for a corrupt resume point', () async {
    final service = await _serviceWith({'session.resume': '{not json'});

    expect(service.readResume(), isA<Error<ResumePoint?>>());
  });
}
