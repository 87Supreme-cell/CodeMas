import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/teacher/teacher_repository.dart';
import '../../../data/repositories/tutor_session/tutor_session_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/teacher_notes.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// A lesson on the Teacher tab. Null [notes] means "coming soon".
typedef TeacherLesson = ({Lesson lesson, TeacherNotes? notes});

/// A section and the teacher's help for it, for "Browse help".
typedef SectionWithHelp = ({Section section, SectionHelp help});

class TeacherViewModel extends ChangeNotifier {
  TeacherViewModel({
    required LessonRepository lessonRepository,
    required TeacherRepository teacherRepository,
    required TutorSessionRepository tutorSessionRepository,
    this.focus,
  })  : _lessonRepository = lessonRepository,
        _teacherRepository = teacherRepository,
        _tutorSessionRepository = tutorSessionRepository {
    load = Command0(_load)..execute();
  }

  final LessonRepository _lessonRepository;
  final TeacherRepository _teacherRepository;
  final TutorSessionRepository _tutorSessionRepository;

  /// Lists only lessons that include this language; all of them when null.
  final CodeLanguage? focus;

  late final Command0<void> load;

  List<TeacherLesson> _lessons = const [];
  List<TeacherLesson> get lessons => _lessons;

  Set<String> _finished = const {};

  /// Whether [lessonId]'s tutor session has reached its end at least once.
  bool isFinished(String lessonId) => _finished.contains(lessonId);

  /// The sections of [item] the learner works through that have help.
  List<SectionWithHelp> helpSections(TeacherLesson item) {
    final notes = item.notes;
    if (notes == null) return const [];
    return List<SectionWithHelp>.unmodifiable([
      for (final section in item.lesson.sectionsFor(focus))
        if (notes.helpFor(section.id) case final help?)
          (section: section, help: help),
    ]);
  }

  Future<Result<void>> _load() async {
    final result = await _lessonRepository.getLessons();
    if (result case Error(:final error)) return Result.error(error);
    final lessons = (result as Ok<List<Lesson>>).value;

    final items = <TeacherLesson>[];
    for (final lesson in lessons.where(_isFocused)) {
      // Missing or unreadable notes show as "coming soon", not an error.
      final notes = await _teacherRepository.notesOrNull(lesson.id);
      items.add((lesson: lesson, notes: notes));
    }
    _lessons = List.unmodifiable(items);
    _finished = await _finishedLessonIds();
    notifyListeners();
    return const Result.ok(null);
  }

  /// The "Finished" chips are a side line: if they can't be read, none
  /// show and the lessons are unaffected.
  Future<Set<String>> _finishedLessonIds() async {
    switch (await _tutorSessionRepository.finishedLessonIds()) {
      case Ok(:final value):
        return value;
      case Error(:final error):
        debugPrint('Could not read the finished tutor sessions: $error');
        return const {};
    }
  }

  bool _isFocused(Lesson lesson) =>
      focus == null || lesson.languages.contains(focus);
}
