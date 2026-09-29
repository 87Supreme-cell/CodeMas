import '../../../domain/models/ai_provider.dart';
import '../../../utils/result.dart';

/// The learner's AI providers, which one is active, and their keys.
abstract class AiProviderRepository {
  List<AiProvider> get providers;

  /// The provider questions go to; null when none is chosen.
  AiProvider? get active;

  bool hasKey(String providerId);

  /// The key for [providerId], remembered or for this visit only.
  String? keyFor(String providerId);

  /// An id for a provider that hasn't been saved yet.
  String newId();

  /// Adds [provider] or replaces the one with its id. A non-empty [key]
  /// replaces the saved one; null keeps it. Where the key is kept follows
  /// `provider.rememberKey`. The first provider saved becomes active.
  Future<Result<void>> save(AiProvider provider, {String? key});

  /// Removes a provider and its key. If it was active, the first remaining
  /// provider becomes active.
  Future<Result<void>> remove(String providerId);

  Future<Result<void>> setActive(String providerId);

  Future<Result<void>> forgetKey(String providerId);

  /// Sends a one-word question to [provider]. [key] overrides the saved
  /// key, for a provider that is still being edited.
  Future<Result<void>> testConnection(AiProvider provider, {String? key});

  /// The model ids [provider] offers.
  Future<Result<List<String>>> listModels(AiProvider provider, {String? key});
}
