import '../../../domain/ai_teacher/grounding.dart';
import '../../../domain/ai_teacher/tour_grounding.dart';
import '../../../domain/models/ai_provider.dart';
import '../../../domain/models/chat.dart';

/// Answers a learner's own questions with the active AI provider.
abstract class AiTeacherRepository {
  /// Where questions go; null when no provider is set up.
  AiProvider? get activeProvider;

  /// The prompt and citable ids for questions about [context]'s section.
  Future<Grounding> ground(AskContext context);

  /// The prompt and citable stop ids for questions about a tour stop.
  Future<Grounding> groundTour(TourAskContext context);

  /// The answer to the last of [turns], as it arrives. Never throws: a
  /// problem ends the stream with one [ReplyFailed].
  Stream<ReplyEvent> ask({
    required Grounding grounding,
    required List<ChatTurn> turns,
  });
}
