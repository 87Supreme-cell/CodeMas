import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/repositories/teacher/teacher_repository.dart';
import 'package:reading_good_code/data/repositories/teacher/teacher_repository_local.dart';
import 'package:reading_good_code/data/services/content_service.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/map_bundle.dart';
import '../../testing/teacher_json.dart';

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
}
