import 'package:flutter/foundation.dart';

import '../../../utils/result.dart';
import '../../services/tutor_session_service.dart';
import 'tutor_session_repository.dart';

class TutorSessionRepositoryLocal implements TutorSessionRepository {
  TutorSessionRepositoryLocal({required TutorSessionService service})
      : _service = service;

  final TutorSessionService _service;

  @override
  Future<Result<Set<String>>> finishedLessonIds() async {
    switch (_service.read()) {
      case Ok(:final value):
        return Result.ok(value);
      case Error(:final error):
        debugPrint('Unreadable finished tutor sessions, starting fresh: '
            '$error');
        return Result.ok(Set.unmodifiable(<String>{}));
    }
  }

  @override
  Future<Result<void>> markFinished(String lessonId) =>
      _service.markFinished(lessonId);

  @override
  Future<Result<void>> resetAll() => _service.clear();
}
