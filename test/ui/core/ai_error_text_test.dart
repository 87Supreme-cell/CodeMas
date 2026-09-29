import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/ui/core/ui/ai_error_text.dart';

import '../../testing/fakes.dart';

void main() {
  test('names the provider and says what to do', () {
    expect(aiErrorText(const KeyRejected(), sampleProvider),
        'Ollama rejected the key. Check it in Settings.');
    expect(
      aiErrorText(
          const RateLimited(retryAfter: Duration(seconds: 30)), sampleProvider),
      contains('30 seconds'),
    );
  });

  test('a local server that cannot be reached gets its setup tip', () {
    final text = aiErrorText(const Unreachable(isLocal: true), sampleProvider);
    expect(text, contains("Can't reach Ollama"));
    expect(text, contains('OLLAMA_ORIGINS'));
  });

  test('a bad server address says to check it', () {
    expect(aiErrorText(const BadAddress(), sampleProvider),
        "The server address for Ollama isn't valid. Check it in Settings.");
  });

  test('every error has words, even with no provider', () {
    for (final error in const <AiError>[
      NotSetUp(),
      KeyMissing(),
      KeyRejected(),
      ModelNotFound(),
      RateLimited(),
      Unreachable(isLocal: false),
      TimedOut(),
      BadAddress(),
      BadResponse('x'),
    ]) {
      expect(aiErrorText(error, null), isNotEmpty);
    }
  });
}
