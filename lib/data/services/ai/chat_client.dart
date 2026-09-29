import '../../../domain/models/chat.dart';
import '../../../utils/result.dart';

/// The most tokens a teacher answer may use: answers are short.
const int answerMaxTokens = 1024;

/// One provider's chat API. Implementations never throw: failures arrive
/// as a [ReplyFailed] event or a `Result.error` holding an `AiError`.
abstract class ChatClient {
  /// The model's answer to [turns], given the [system] prompt, as it
  /// arrives. Cancelling the subscription stops reading the reply.
  Stream<ReplyEvent> streamReply({
    required String system,
    required List<ChatTurn> turns,
  });

  /// The model ids this provider offers, sorted.
  Future<Result<List<String>>> listModels();
}
