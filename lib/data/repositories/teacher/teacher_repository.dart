import '../../../domain/models/teacher_notes.dart';
import '../../../utils/result.dart';

/// The single source of truth for teacher notes.
abstract class TeacherRepository {
  /// The notes for [lessonId], or a [TeacherNotesNotFound] error when the
  /// lesson has none yet. The UI then hides that lesson's teacher.
  Future<Result<TeacherNotes>> getNotes(String lessonId);

  /// The notes for [lessonId], or null when it has none (or none that can
  /// be read): for screens that just hide the teacher then.
  Future<TeacherNotes?> notesOrNull(String lessonId);
}

/// A lesson has no usable teacher notes: none written yet, or a file that
/// could not be read.
class TeacherNotesNotFound implements Exception {
  const TeacherNotesNotFound(this.lessonId);

  final String lessonId;

  @override
  String toString() => 'No teacher notes for lesson "$lessonId"';
}
