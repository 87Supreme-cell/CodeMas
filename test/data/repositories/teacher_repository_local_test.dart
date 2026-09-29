import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/repositories/teacher/teacher_repository.dart';
import 'package:reading_good_code/data/repositories/teacher/teacher_repository_local.dart';
import 'package:reading_good_code/data/services/content_service.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/map_bundle.dart';
import '../../testing/teacher_json.dart';

/// Counts how often the repository asks for a lesson's notes.
class _CountingContentService extends ContentService {
  _CountingContentService(super.bundle);

  int teacherLoads = 0;

  @override
  Future<Result<TeacherNotes>> loadTeacherNotes(String lessonId) {
    teacherLoads++;
    return super.loadTeacherNotes(lessonId);
  }
}

TeacherRepositoryLocal _repositoryWith(Map<String, String> files) =>
    TeacherRepositoryLocal(contentService: ContentService(MapBundle(files)));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('returns the notes for a lesson', () async {
    final repository = _repositoryWith({
      'content/teacher/sample.json': jsonEncode(validTeacherNotesJson()),
    });

    final result = await repository.getNotes('sample');

    expect((result as Ok<TeacherNotes>).value.lessonId, 'sample');
  });

  test('keeps the notes after the first load', () async {
    final repository = _repositoryWith({
      'content/teacher/sample.json': jsonEncode(validTeacherNotesJson()),
    });

    final first = await repository.getNotes('sample');
    final second = await repository.getNotes('sample');

    expect(
      identical((first as Ok<TeacherNotes>).value,
          (second as Ok<TeacherNotes>).value),
      isTrue,
    );
  });

  test('reports a lesson without notes as TeacherNotesNotFound', () async {
    final result = await _repositoryWith(const {}).getNotes('sample');

    expect((result as Error<TeacherNotes>).error, isA<TeacherNotesNotFound>());
  });

  test('treats a file that fails to parse as not found', () async {
    final repository = _repositoryWith({
      'content/teacher/sample.json': '{"schemaVersion": 4',
    });

    final result = await repository.getNotes('sample');

    expect((result as Error<TeacherNotes>).error, isA<TeacherNotesNotFound>());
  });

  test('asks only once about a lesson without notes', () async {
    final service = _CountingContentService(MapBundle(const {}));
    final repository = TeacherRepositoryLocal(contentService: service);

    final first = await repository.getNotes('sample');
    final second = await repository.getNotes('sample');

    expect(first, isA<Error<TeacherNotes>>());
    expect((second as Error<TeacherNotes>).error, isA<TeacherNotesNotFound>());
    expect(service.teacherLoads, 1);
  });

  test('asks only once about a file that fails to parse', () async {
    final service = _CountingContentService(MapBundle({
      'content/teacher/sample.json': '{"schemaVersion": 4',
    }));
    final repository = TeacherRepositoryLocal(contentService: service);

    await repository.getNotes('sample');
    final second = await repository.getNotes('sample');

    expect((second as Error<TeacherNotes>).error, isA<TeacherNotesNotFound>());
    expect(service.teacherLoads, 1);
  });

  test('notesOrNull gives the notes, or null for a lesson without them',
      () async {
    final repository = _repositoryWith({
      'content/teacher/sample.json': jsonEncode(validTeacherNotesJson()),
    });

    expect((await repository.notesOrNull('sample'))?.lessonId, 'sample');
    expect(await repository.notesOrNull('other'), isNull);
  });
}
