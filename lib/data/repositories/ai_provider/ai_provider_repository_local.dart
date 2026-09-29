import '../../../domain/models/ai_provider.dart';
import '../../../domain/models/chat.dart';
import '../../../utils/clock.dart';
import '../../../utils/result.dart';
import '../../services/ai/ai_provider_service.dart';
import '../../services/ai/chat_client.dart';
import '../../services/ai/chat_client_factory.dart';
import 'ai_provider_repository.dart';

const String _testSystem = 'Reply with the single word: ok';
const List<ChatTurn> _testTurns = [ChatTurn(ChatRole.user, 'ping')];

class AiProviderRepositoryLocal implements AiProviderRepository {
  AiProviderRepositoryLocal({
    required AiProviderService service,
    required ChatClientFactory clients,
    Clock clock = DateTime.now,
  })  : _service = service,
        _clients = clients,
        _clock = clock,
        _providers = service.readProviders(),
        _activeId = service.readActiveId();

  final AiProviderService _service;
  final ChatClientFactory _clients;
  final Clock _clock;

  List<AiProvider> _providers;
  String? _activeId;

  /// Keys the learner chose not to remember: gone when the page reloads.
  Map<String, String> _sessionKeys = const {};

  @override
  List<AiProvider> get providers => _providers;

  @override
  AiProvider? get active =>
      _providers.where((p) => p.id == _activeId).firstOrNull;

  @override
  bool hasKey(String providerId) => keyFor(providerId) != null;

  @override
  String? keyFor(String providerId) =>
      _sessionKeys[providerId] ?? _service.readKey(providerId);

  @override
  String newId() => 'p${_clock().microsecondsSinceEpoch}';

  @override
  Future<Result<void>> save(AiProvider provider, {String? key}) async {
    final exists = _providers.any((p) => p.id == provider.id);
    final updated = exists
        ? [for (final p in _providers) p.id == provider.id ? provider : p]
        : [..._providers, provider];
    final saved = await _service.writeProviders(updated);
    if (saved case Error(:final error)) return Result.error(error);
    _providers = List.unmodifiable(updated);
    final keySaved = await _storeKey(provider, key);
    if (keySaved case Error(:final error)) return Result.error(error);
    return active == null ? setActive(provider.id) : const Result.ok(null);
  }

  Future<Result<void>> _storeKey(AiProvider provider, String? key) {
    final typed = key?.trim();
    final current =
        (typed == null || typed.isEmpty) ? keyFor(provider.id) : typed;
    if (current == null) return Future.value(const Result.ok(null));
    if (provider.rememberKey) {
      _sessionKeys = _without(_sessionKeys, provider.id);
      return _service.writeKey(provider.id, current);
    }
    _sessionKeys = Map.unmodifiable({..._sessionKeys, provider.id: current});
    return _service.writeKey(provider.id, null);
  }

  @override
  Future<Result<void>> remove(String providerId) async {
    final remaining = [
      for (final p in _providers)
        if (p.id != providerId) p,
    ];
    final saved = await _service.writeProviders(remaining);
    if (saved case Error(:final error)) return Result.error(error);
    _providers = List.unmodifiable(remaining);
    final forgotten = await forgetKey(providerId);
    if (forgotten case Error(:final error)) return Result.error(error);
    if (_activeId != providerId) return const Result.ok(null);
    final next = remaining.firstOrNull?.id;
    final activeSaved = await _service.writeActiveId(next);
    if (activeSaved case Error(:final error)) return Result.error(error);
    _activeId = next;
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> setActive(String providerId) async {
    final saved = await _service.writeActiveId(providerId);
    if (saved case Error(:final error)) return Result.error(error);
    _activeId = providerId;
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> forgetKey(String providerId) {
    _sessionKeys = _without(_sessionKeys, providerId);
    return _service.writeKey(providerId, null);
  }

  @override
  Future<Result<void>> testConnection(AiProvider provider,
      {String? key}) async {
    final client = _clientOrError(provider, key);
    if (client case Error(:final error)) return Result.error(error);
    final chat = (client as Ok<ChatClient>).value;
    await for (final event
        in chat.streamReply(system: _testSystem, turns: _testTurns)) {
      switch (event) {
        case ReplyText():
          return const Result.ok(null);
        case ReplyFailed(:final error):
          return Result.error(error);
      }
    }
    return const Result.error(BadResponse('an empty reply'));
  }

  @override
  Future<Result<List<String>>> listModels(AiProvider provider,
      {String? key}) async {
    final client = _clientOrError(provider, key);
    return switch (client) {
      Ok(:final value) => value.listModels(),
      Error(:final error) => Result.error(error),
    };
  }

  /// The client for [provider], or [KeyMissing] when it needs a key and
  /// has none.
  Result<ChatClient> _clientOrError(AiProvider provider, String? key) {
    final typed = key?.trim();
    final apiKey =
        (typed == null || typed.isEmpty) ? keyFor(provider.id) : typed;
    if (provider.preset.keyRule == KeyRule.required &&
        (apiKey == null || apiKey.isEmpty)) {
      return const Result.error(KeyMissing());
    }
    return Result.ok(_clients.clientFor(provider, apiKey: apiKey));
  }
}

Map<String, String> _without(Map<String, String> keys, String providerId) =>
    Map.unmodifiable({
      for (final entry in keys.entries)
        if (entry.key != providerId) entry.key: entry.value,
    });
