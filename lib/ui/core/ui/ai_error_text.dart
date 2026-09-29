import '../../../domain/models/ai_provider.dart';
import '../../../domain/models/chat.dart';

/// What went wrong, in words a learner can act on.
String aiErrorText(AiError error, AiProvider? provider) {
  final name = provider?.name ?? 'The AI provider';
  final tip = provider?.preset.setupTip;
  return switch (error) {
    NotSetUp() => 'No AI teacher is set up yet. Add one in Settings.',
    KeyMissing() => '$name needs an API key. Add it in Settings.',
    KeyRejected() => '$name rejected the key. Check it in Settings.',
    ModelNotFound() =>
      "$name doesn't have that model. Try Fetch models in Settings.",
    RateLimited(retryAfter: final wait?) =>
      '$name says you hit a rate or free-tier limit. '
          'Try again in ${wait.inSeconds} seconds.',
    RateLimited() => '$name says you hit a rate or free-tier limit. '
        'Try again in a little while.',
    Unreachable(isLocal: true) => [
        "Can't reach $name. Is it running, and does it allow this site?",
        if (tip != null) tip,
      ].join(' '),
    Unreachable() => "Can't reach $name. Check your internet connection.",
    BadAddress() =>
      "The server address for $name isn't valid. Check it in Settings.",
    TimedOut() =>
      'The model took too long to answer. Try again, or try a smaller model.',
    BadResponse() => '$name sent a reply the app could not read.',
  };
}
