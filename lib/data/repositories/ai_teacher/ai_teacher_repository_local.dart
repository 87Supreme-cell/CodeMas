import '../../../domain/ai_teacher/grounding.dart';
import '../../../domain/ai_teacher/tour_grounding.dart';
import '../../../domain/models/ai_provider.dart';
import '../../../domain/models/chat.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/library_guide.dart';
import '../../../utils/result.dart';
import '../../services/ai/chat_client_factory.dart';
import '../ai_provider/ai_provider_repository.dart';
import '../library/library_repository.dart';
import 'ai_teacher_repository.dart';

// This repository reads two others (providers for the key, the Library for
// the reading key) rather than their services, because session-only keys
// live only inside the provider repository.
class AiTeacherRepositoryLocal implements AiTeacherRepository {
  AiTeacherRepositoryLocal({
    required AiProviderRepository providers,
    required LibraryRepository library,
    required ChatClientFactory clients,
  })  : _providers = providers,
        _library = library,
        _clients = clients;

  final AiProviderRepository _providers;
  final LibraryRepository _library;
  final ChatClientFactory _clients;

  @override
  AiProvider? get activeProvider => _providers.active;

  @override
  Future<Grounding> ground(AskContext context) async => buildGrounding(
        context,
        readingKey: await _readingKey(context.language),
      );

  @override
  Future<Grounding> groundTour(TourAskContext context) async =>
      buildTourGrounding(context);

  /// The `<language>-reading-key` guide, or the language's first guide.
  /// No guide only means a smaller prompt.
  Future<LibraryGuide?> _readingKey(CodeLanguage? language) async {
    if (language == null) return null;
    final result = await _library.getGuides(language);
    if (result case Ok(value: final guides)) {
      return guides
              .where((guide) => guide.id == '${language.name}-reading-key')
              .firstOrNull ??
          guides.firstOrNull;
    }
    return null;
  }

  @override
  Stream<ReplyEvent> ask({
    required Grounding grounding,
    required List<ChatTurn> turns,
  }) {
    final provider = _providers.active;
    if (provider == null) return Stream.value(const ReplyFailed(NotSetUp()));
    final key = _providers.keyFor(provider.id);
    if (provider.preset.keyRule == KeyRule.required &&
        (key == null || key.isEmpty)) {
      return Stream.value(const ReplyFailed(KeyMissing()));
    }
    return _clients
        .clientFor(provider, apiKey: key)
        .streamReply(system: grounding.system, turns: turns);
  }
}
