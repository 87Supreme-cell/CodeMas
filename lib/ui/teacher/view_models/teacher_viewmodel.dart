import 'package:flutter/foundation.dart';

import '../../../data/repositories/lesson/lesson_repository.dart';
import '../../../data/repositories/teacher/teacher_repository.dart';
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
    this.focus,
  })  : _lessonRepository = lessonRepository,
        _teacherRepository = teacherRepository {
    load = Command0(_load)..execute();
  }

  final LessonRepository _lessonRepository;
  final TeacherRepository _teacherRepository;

  /// Lists only lessons that include this language; all of them when null.
  final CodeLanguage? focus;

  late final Command0<void> load;

  List<TeacherLesson> _lessons = const [];
  List<TeacherLesson> get lessons => _lessons;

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
      final notes = switch (await _teacherRepository.getNotes(lesson.id)) {
        Ok(:final value) => value,
        Error() => null,
      };
      items.add((lesson: lesson, notes: notes));
    }
    _lessons = List.unmodifiable(items);
    notifyListeners();
    return const Result.ok(null);
  }

  bool _isFocused(Lesson lesson) =>
      focus == null || lesson.languages.contains(focus);
}
