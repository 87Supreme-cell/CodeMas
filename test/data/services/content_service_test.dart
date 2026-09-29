import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/services/content_service.dart';
import 'package:reading_good_code/domain/models/language_profile.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/library_guide.dart';
import 'package:reading_good_code/domain/models/quiz.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/map_bundle.dart';
import '../../testing/teacher_json.dart';

/// Serves one fixed string for every asset, to simulate broken content.
class _BrokenBundle extends CachingAssetBundle {
  _BrokenBundle(this._contents);

  final String _contents;

  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(Uint8List.fromList(utf8.encode(_contents)));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads the bundled lessons sorted by order', () async {
    final service = ContentService(rootBundle);

    final result = await service.loadLessons();

    final lessons = (result as Ok<List<Lesson>>).value;
    expect(lessons, isNotEmpty);
    expect(lessons.first.id, 'missing-values');
    final orders = lessons.map((l) => l.order).toList();
    expect(orders, [...orders]..sort());
  });

  test('loads a bundled quiz by id', () async {
    final service = ContentService(rootBundle);

    final result = await service.loadQuiz('missing-values');

    expect((result as Ok<Quiz>).value.lessonId, 'missing-values');
  });

  test('returns an error for a quiz that does not exist', () async {
    final service = ContentService(rootBundle);

    final result = await service.loadQuiz('no-such-quiz');

    expect(result, isA<Error<Quiz>>());
  });

  test('returns an error, not a crash, for malformed quiz JSON', () async {
    final service = ContentService(_BrokenBundle('{"schemaVersion": 1'));

    final result = await service.loadQuiz('missing-values');

    expect(result, isA<Error<Quiz>>());
  });

  test('loads a profile for every language, in CodeLanguage order', () async {
    final service = ContentService(rootBundle);

    final result = await service.loadLanguages();

    final profiles = (result as Ok<List<LanguageProfile>>).value;
    expect(profiles.map((p) => p.language), CodeLanguage.values);
  });

  test('loads the bundled library guides', () async {
    final service = ContentService(rootBundle);

    final result = await service.loadGuides();

    final guides = (result as Ok<List<LibraryGuide>>).value;
    expect(guides.map((g) => g.id), contains('python-reading-key'));
    expect(guides, hasLength(CodeLanguage.values.length));
    expect(guides.map((g) => g.language).toSet(), CodeLanguage.values.toSet());
  });

  test('loads the teacher notes for a lesson', () async {
    final service = ContentService(MapBundle({
      'content/teacher/sample.json': jsonEncode(validTeacherNotesJson()),
    }));

    final result = await service.loadTeacherNotes('sample');

    expect((result as Ok<TeacherNotes>).value.lessonId, 'sample');
  });

  test('reports a lesson without teacher notes as content not found', () async {
    final service = ContentService(MapBundle(const {}));

    final result = await service.loadTeacherNotes('sample');

    expect(
        (result as Error<TeacherNotes>).error, isA<ContentNotFoundException>());
  });

  test('never requests a teacher file the bundle does not list', () async {
    final bundle = MapBundle(const {});
    final service = ContentService(bundle);

    await service.loadTeacherNotes('sample');

    expect(bundle.requested, isNot(contains('content/teacher/sample.json')));
  });
}
