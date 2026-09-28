import 'dart:convert';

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

  test('has no language or recent lessons at first', () async {
    final service = await _serviceWith({});

    expect(service.readLanguage(), isNull);
    expect((service.readRecent() as Ok<List<ResumePoint>>).value, isEmpty);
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

  test('reads back the recent lessons it wrote, and clears them', () async {
    final service = await _serviceWith({});
    final other = ResumePoint(
      lessonId: 'errors',
      sectionId: 'errors.intro',
      updatedAt: DateTime.utc(2026, 9, 26),
    );

    await service.writeRecent([point, other]);
    expect(
        (service.readRecent() as Ok<List<ResumePoint>>).value, [point, other]);

    await service.clearRecent();
    expect((service.readRecent() as Ok<List<ResumePoint>>).value, isEmpty);
  });

  test('reads a resume point saved by an older build as a one-entry list',
      () async {
    final service = await _serviceWith({
      'session.resume': jsonEncode(point.toJson()),
    });

    expect((service.readRecent() as Ok<List<ResumePoint>>).value, [point]);
  });

  test('drops the older resume point once the list is written', () async {
    final service = await _serviceWith({
      'session.resume': jsonEncode(point.toJson()),
    });

    await service.writeRecent(const []);

    expect((service.readRecent() as Ok<List<ResumePoint>>).value, isEmpty);
  });

  test('returns an error for a corrupt list', () async {
    for (final raw in ['{not json', '{"a": 1}', '[1]', '[{"lessonId": 3}]']) {
      final service = await _serviceWith({'session.recent': raw});

      expect(service.readRecent(), isA<Error<List<ResumePoint>>>(),
          reason: raw);
    }
  });

  test('returns an error for a corrupt older resume point', () async {
    final service = await _serviceWith({'session.resume': '{not json'});

    expect(service.readRecent(), isA<Error<List<ResumePoint>>>());
  });

  test('clearing also removes an older resume point', () async {
    final service = await _serviceWith({'session.resume': '{not json'});

    await service.clearRecent();

    expect((service.readRecent() as Ok<List<ResumePoint>>).value, isEmpty);
  });
}
