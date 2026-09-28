import 'package:flutter/foundation.dart';

import '../../../domain/models/lesson.dart';
import '../../../domain/models/recent_lessons.dart';
import '../../../domain/models/resume_point.dart';
import '../../../utils/result.dart';
import '../../services/session_service.dart';
import 'session_repository.dart';

class SessionRepositoryLocal implements SessionRepository {
  SessionRepositoryLocal({required SessionService sessionService})
      : _sessionService = sessionService;

  final SessionService _sessionService;

  @override
  Future<Result<CodeLanguage?>> getLanguage() async =>
      Result.ok(_sessionService.readLanguage());

  @override
  Future<Result<void>> saveLanguage(CodeLanguage language) =>
      _sessionService.writeLanguage(language);

  @override
  Future<Result<void>> clearLanguage() => _sessionService.clearLanguage();

  @override
  Future<Result<List<ResumePoint>>> getRecent() async =>
      _sessionService.readRecent();

  @override
  Future<Result<void>> saveResumePoint(ResumePoint point) =>
      _sessionService.writeRecent(recentWith(_readableRecent(), point));

  @override
  Future<Result<void>> removeRecent(String lessonId) =>
      _sessionService.writeRecent(recentWithout(_readableRecent(), lessonId));

  @override
  Future<Result<void>> clearRecent() => _sessionService.clearRecent();

  /// The stored list, or none if it can't be read, so a write replaces an
  /// unreadable value instead of failing on it forever.
  List<ResumePoint> _readableRecent() => switch (_sessionService.readRecent()) {
        Ok(:final value) => value,
        Error(:final error) => _unreadable(error),
      };

  List<ResumePoint> _unreadable(Object error) {
    debugPrint('Unreadable recent lessons, starting a fresh list: $error');
    return const [];
  }
}
