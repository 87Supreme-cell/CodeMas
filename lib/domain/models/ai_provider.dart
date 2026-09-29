/// How the app talks to a provider.
enum ChatAdapter { openAiCompatible, anthropic }

/// Whether a provider takes an API key.
enum KeyRule { required, optional, none }

/// The ready-made setups offered in Settings. Stored by [name], so renaming
/// one drops saved providers that use it.
enum ProviderPresetId {
  anthropic,
  openAi,
  gemini,
  openRouter,
  groq,
  ollama,
  lmStudio,
  huggingFaceGguf,
  custom,
}

/// What the Add provider sheet fills in for a preset.
class ProviderPreset {
  const ProviderPreset({
    required this.id,
    required this.name,
    required this.adapter,
    required this.baseUrl,
    required this.keyRule,
    required this.isLocal,
    this.suggestedModels = const [],
    this.setupTip,
    this.helpUrl,
  });

  final ProviderPresetId id;
  final String name;
  final ChatAdapter adapter;
  final String baseUrl;
  final KeyRule keyRule;

  /// Runs on the learner's own computer.
  final bool isLocal;

  /// Model ids to offer, the default first; empty when the learner picks
  /// one with Fetch models.
  final List<String> suggestedModels;

  /// One line of setup help shown under the preset.
  final String? setupTip;

  /// Where to get a key or the runtime.
  final String? helpUrl;

  String get defaultModel =>
      suggestedModels.isEmpty ? '' : suggestedModels.first;
}

const List<ProviderPreset> providerPresets = [
  ProviderPreset(
    id: ProviderPresetId.anthropic,
    name: 'Anthropic (Claude)',
    adapter: ChatAdapter.anthropic,
    baseUrl: 'https://api.anthropic.com',
    keyRule: KeyRule.required,
    isLocal: false,
    suggestedModels: ['claude-haiku-4-5', 'claude-sonnet-5'],
    setupTip: 'Haiku is the cheapest; Sonnet gives fuller answers.',
    helpUrl: 'https://console.anthropic.com/settings/keys',
  ),
  ProviderPreset(
    id: ProviderPresetId.openAi,
    name: 'OpenAI',
    adapter: ChatAdapter.openAiCompatible,
    baseUrl: 'https://api.openai.com/v1',
    keyRule: KeyRule.required,
    isLocal: false,
    suggestedModels: ['gpt-5-mini'],
    helpUrl: 'https://platform.openai.com/api-keys',
  ),
  ProviderPreset(
    id: ProviderPresetId.gemini,
    name: 'Google Gemini',
    adapter: ChatAdapter.openAiCompatible,
    baseUrl: 'https://generativelanguage.googleapis.com/v1beta/openai',
    keyRule: KeyRule.required,
    isLocal: false,
    suggestedModels: ['gemini-3.5-flash-lite'],
    setupTip: 'Gemini has a free tier: create a key in Google AI Studio.',
    helpUrl: 'https://aistudio.google.com/apikey',
  ),
  ProviderPreset(
    id: ProviderPresetId.openRouter,
    name: 'OpenRouter (free models)',
    adapter: ChatAdapter.openAiCompatible,
    baseUrl: 'https://openrouter.ai/api/v1',
    keyRule: KeyRule.required,
    isLocal: false,
    suggestedModels: ['meta-llama/llama-3.3-70b-instruct:free'],
    setupTip: 'Models ending in :free cost nothing, with daily limits.',
    helpUrl: 'https://openrouter.ai/keys',
  ),
  ProviderPreset(
    id: ProviderPresetId.groq,
    name: 'Groq',
    adapter: ChatAdapter.openAiCompatible,
    baseUrl: 'https://api.groq.com/openai/v1',
    keyRule: KeyRule.required,
    isLocal: false,
    suggestedModels: ['llama-3.2-8b-instant'],
    setupTip: 'Groq has a free tier with rate limits.',
    helpUrl: 'https://console.groq.com/keys',
  ),
  ProviderPreset(
    id: ProviderPresetId.ollama,
    name: 'Ollama (on this computer)',
    adapter: ChatAdapter.openAiCompatible,
    baseUrl: 'http://localhost:11434/v1',
    keyRule: KeyRule.none,
    isLocal: true,
    setupTip: 'Start Ollama so it allows this site, for example '
        'OLLAMA_ORIGINS="*" ollama serve, then use Fetch models.',
    helpUrl: 'https://ollama.com/download',
  ),
  ProviderPreset(
    id: ProviderPresetId.lmStudio,
    name: 'LM Studio (on this computer)',
    adapter: ChatAdapter.openAiCompatible,
    baseUrl: 'http://localhost:1234/v1',
    keyRule: KeyRule.none,
    isLocal: true,
    setupTip: 'In LM Studio, start the local server and turn on '
        '"Enable CORS", then use Fetch models.',
    helpUrl: 'https://lmstudio.ai',
  ),
  ProviderPreset(
    id: ProviderPresetId.huggingFaceGguf,
    name: 'Hugging Face GGUF (on this computer)',
    adapter: ChatAdapter.openAiCompatible,
    baseUrl: 'http://localhost:11434/v1',
    keyRule: KeyRule.none,
    isLocal: true,
    setupTip: 'Runs a GGUF model from Hugging Face through Ollama or '
        'llama.cpp on this computer.',
    helpUrl: 'https://huggingface.co/models?library=gguf',
  ),
  ProviderPreset(
    id: ProviderPresetId.custom,
    name: 'Custom (OpenAI-compatible)',
    adapter: ChatAdapter.openAiCompatible,
    baseUrl: '',
    keyRule: KeyRule.optional,
    isLocal: false,
  ),
];

ProviderPreset presetFor(ProviderPresetId id) =>
    providerPresets.firstWhere((preset) => preset.id == id);

const Set<String> _localHosts = {'localhost', '127.0.0.1', '::1'};

/// A provider the learner saved. Its key is stored apart from it.
class AiProvider {
  const AiProvider({
    required this.id,
    required this.presetId,
    required this.name,
    required this.baseUrl,
    required this.model,
    this.rememberKey = true,
  });

  /// Reads a saved provider; throws [FormatException] for anything else.
  factory AiProvider.fromJson(Map<String, Object?> json) {
    if (json
        case {
          'id': final String id,
          'preset': final String preset,
          'name': final String name,
          'baseUrl': final String baseUrl,
          'model': final String model,
          'rememberKey': final bool rememberKey,
        }) {
      final presetId = ProviderPresetId.values.asNameMap()[preset];
      if (presetId != null) {
        return AiProvider(
          id: id,
          presetId: presetId,
          name: name,
          baseUrl: baseUrl,
          model: model,
          rememberKey: rememberKey,
        );
      }
    }
    throw FormatException('Not a saved AI provider', json);
  }

  final String id;
  final ProviderPresetId presetId;
  final String name;
  final String baseUrl;
  final String model;

  /// Keep the key in this browser; otherwise only for this visit.
  final bool rememberKey;

  ProviderPreset get preset => presetFor(presetId);

  ChatAdapter get adapter => preset.adapter;

  /// On the learner's computer: a local preset, or a URL on localhost.
  bool get isLocal =>
      preset.isLocal || _localHosts.contains(Uri.tryParse(baseUrl)?.host);

  Map<String, Object?> toJson() => {
        'id': id,
        'preset': presetId.name,
        'name': name,
        'baseUrl': baseUrl,
        'model': model,
        'rememberKey': rememberKey,
      };

  AiProvider copyWith({
    String? name,
    String? baseUrl,
    String? model,
    bool? rememberKey,
  }) =>
      AiProvider(
        id: id,
        presetId: presetId,
        name: name ?? this.name,
        baseUrl: baseUrl ?? this.baseUrl,
        model: model ?? this.model,
        rememberKey: rememberKey ?? this.rememberKey,
      );
}
