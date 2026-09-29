enum ChatRole { user, assistant }

/// One message in the chat sent to a model.
class ChatTurn {
  const ChatTurn(this.role, this.text);

  final ChatRole role;
  final String text;
}

/// A piece of a model's reply as it arrives. A reply is some [ReplyText]s,
/// then either the end of the stream or one [ReplyFailed].
sealed class ReplyEvent {
  const ReplyEvent();
}

final class ReplyText extends ReplyEvent {
  const ReplyText(this.text);

  final String text;
}

final class ReplyFailed extends ReplyEvent {
  const ReplyFailed(this.error);

  final AiError error;
}

/// Why the AI teacher couldn't answer. The UI turns each case into words.
sealed class AiError implements Exception {
  const AiError();
}

/// No provider is set up.
final class NotSetUp extends AiError {
  const NotSetUp();
}

/// The provider needs a key and none is saved.
final class KeyMissing extends AiError {
  const KeyMissing();
}

/// The provider refused the key (HTTP 401 or 403).
final class KeyRejected extends AiError {
  const KeyRejected();
}

/// The provider doesn't know the model (HTTP 404).
final class ModelNotFound extends AiError {
  const ModelNotFound();
}

/// A rate or free-tier limit (HTTP 429).
final class RateLimited extends AiError {
  const RateLimited({this.retryAfter});

  final Duration? retryAfter;
}

/// The request never got an answer: offline, a stopped local server, or a
/// browser-access (CORS) block, which the browser reports the same way.
final class Unreachable extends AiError {
  const Unreachable({required this.isLocal});

  final bool isLocal;
}

/// The provider's server address isn't a valid URL.
final class BadAddress extends AiError {
  const BadAddress();
}

/// No data for too long.
final class TimedOut extends AiError {
  const TimedOut();
}

/// Anything else: another status, or a reply the app can't read.
final class BadResponse extends AiError {
  const BadResponse(this.detail);

  final String detail;

  @override
  String toString() => 'BadResponse($detail)';
}
