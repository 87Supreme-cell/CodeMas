import 'package:flutter/foundation.dart';

import '../../../domain/models/teacher_notes.dart';
import '../../../utils/result.dart';
import '../../services/content_service.dart';
import 'teacher_repository.dart';

/// Serves bundled teacher notes, caching each lesson's after the first
/// successful load.
///
/// A file that fails to parse is logged and treated as missing, so a bad
/// file never breaks a lesson; the contract test stops one being committed.
class TeacherRepositoryLocal implements TeacherRepository {
  TeacherRepositoryLocal({required ContentService contentService})
      : _contentService = contentService;

  final ContentService _contentService;
  final Map<String, TeacherNotes> _notes = {};

  @override
  Future<Result<TeacherNotes>> getNotes(String lessonId) async {
    final cached = _notes[lessonId];
    if (cached != null) return Result.ok(cached);
    final result = await _contentService.loadTeacherNotes(lessonId);
    switch (result) {
      case Ok(:final value):
        _notes[lessonId] = value;
        return result;
      case Error(:final error):
        if (error is! ContentNotFoundException) {
          debugPrint('Unreadable teacher notes for $lessonId: $error');
        }
        return Result.error(TeacherNotesNotFound(lessonId));
    }
  }
}
