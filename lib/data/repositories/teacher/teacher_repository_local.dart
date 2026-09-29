import 'package:flutter/foundation.dart';

import '../../../domain/models/teacher_notes.dart';
import '../../../utils/result.dart';
import '../../services/content_service.dart';
import 'teacher_repository.dart';

/// Serves bundled teacher notes, caching each lesson's after the first
/// load, and remembering which lessons have none so they aren't asked for
/// again (bundled assets don't change while the app runs).
///
/// A file that fails to parse is logged and treated as missing, so a bad
/// file never breaks a lesson; the contract test stops one being committed.
class TeacherRepositoryLocal implements TeacherRepository {
  TeacherRepositoryLocal({required ContentService contentService})
      : _contentService = contentService;

  final ContentService _contentService;
  final Map<String, TeacherNotes> _notes = {};
  final Set<String> _missing = {};

  @override
  Future<Result<TeacherNotes>> getNotes(String lessonId) async {
    final cached = _notes[lessonId];
    if (cached != null) return Result.ok(cached);
    if (_missing.contains(lessonId)) {
      return Result.error(TeacherNotesNotFound(lessonId));
    }
    final result = await _contentService.loadTeacherNotes(lessonId);
    switch (result) {
      case Ok(:final value):
        _notes[lessonId] = value;
        return result;
      case Error(:final error):
        if (error is! ContentNotFoundException) {
          debugPrint('Unreadable teacher notes for $lessonId: $error');
        }
        _missing.add(lessonId);
        return Result.error(TeacherNotesNotFound(lessonId));
    }
  }

  @override
  Future<TeacherNotes?> notesOrNull(String lessonId) async =>
      switch (await getNotes(lessonId)) {
        Ok(:final value) => value,
        Error() => null,
      };
}
