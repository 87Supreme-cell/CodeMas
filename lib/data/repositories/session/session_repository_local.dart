import '../../../domain/models/lesson.dart';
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
  Future<Result<ResumePoint?>> getResumePoint() async =>
      _sessionService.readResume();

  @override
  Future<Result<void>> saveResumePoint(ResumePoint point) =>
      _sessionService.writeResume(point);

  @override
  Future<Result<void>> clearResumePoint() => _sessionService.clearResume();
}
