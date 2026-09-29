# AI Teacher Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let learners ask their own questions in the Ask the teacher sheet and get short, cited answers from an AI provider they choose: a paid API, a free tier, a local runtime, or a GGUF model from Hugging Face run locally.

**Architecture:** Two chat clients (OpenAI-compatible and Anthropic Messages) call providers straight from the browser and turn replies into a stream of `ReplyEvent`s; they never throw. Provider setups and keys live in `shared_preferences` behind `AiProviderRepository` (session-only keys in memory). A pure `buildGrounding` turns a lesson section, its teacher notes and the language's Library reading key into a system prompt plus the ids the answer may cite; a pure `parseAnswer` turns the reply into text, code and "Beyond this lesson" segments and keeps only citations that were sent. `AskViewModel` drives the chat in the help sheet; Settings gains an AI teacher section, an Add provider sheet and a GGUF picker.

**Tech Stack:** Flutter 3.47 (web), go_router 14, provider, shared_preferences, `http` 1.x, `fetch_client` (web streaming), flutter_test with `package:http/testing.dart`.

**Spec:** `docs/superpowers/specs/2026-09-29-ai-teacher-design.md`

## Global Constraints

- User-visible app name: `CodeMas`. Imports are `package:reading_good_code/...`.
- Content schema is unchanged: no edits to `content/`, `docs/contract.md` or `schema_version.dart`.
- Layering (`test/architecture/layering_test.dart`): widgets never import repositories; nothing under `lib/ui` imports `lib/data/services`; `lib/domain` imports nothing from `data` or `ui`. Repositories and services return `Result` (`Ok` / `Error`) or, for replies, a `Stream<ReplyEvent>`; they never throw.
- Chat clients never throw: every failure is a `ReplyFailed(AiError)` event or a `Result.error(AiError)`.
- No test touches the network or a real key. HTTP tests use `MockClient` from `package:http/testing.dart`.
- Anthropic presets: `claude-haiku-4-5` (default) and `claude-sonnet-5`. Anthropic requests send `x-api-key`, `anthropic-version: 2023-06-01`, `anthropic-dangerous-direct-browser-access: true`, `stream: true`, `max_tokens: 1024`, and `thinking: {"type": "disabled"}` only for model ids starting `claude-haiku-` or `claude-sonnet-`.
- OpenAI-compatible requests: `POST <baseUrl>/chat/completions` with `stream: true`, `max_tokens: 1024`; `Authorization: Bearer <key>` only when a key is set; models from `GET <baseUrl>/models`.
- Chat limits: 10 questions per sheet; a reply with no data for 60 s is `TimedOut`; grounding budget 16,000 characters.
- Citation marker: `[[<section id>]]`. Beyond marker: a paragraph starting `Beyond this lesson:`.
- Keys: saved in `shared_preferences` under `ai.key.<providerId>` when "Remember this key" is on (default); otherwise in memory only. Providers under `ai.providers` (JSON list), active id under `ai.active`.
- Flutter 3.47: don't use deprecated APIs (`Radio.groupValue`, `DropdownButtonFormField.value`); `flutter analyze` treats infos as fatal.
- Flutter commands (`flutter test`, `flutter analyze`, `dart format`, `flutter pub`, `flutter build`) must run with the Claude Bash sandbox disabled. `flutter pub add` also needs network access to pub.dev.
- `dart format` only the files you change. Source files under 800 lines; functions under ~50 lines.
- Immutable models and lists (`List.unmodifiable`, `const`); view models are the only mutable state. Test fakes may hold mutable fields, as the existing fakes do.
- Commit messages: `<type>: <description>` (feat, fix, refactor, docs, test, chore).
- Widget tests: before tapping something found by scrolling, `await tester.ensureVisible(finder); await tester.pumpAndSettle();`.

## File map

| File | Responsibility |
|---|---|
| `pubspec.yaml` | adds `http`, `fetch_client` |
| `lib/data/services/ai/http_client.dart` (+ `_io`, `_web`) (new) | `createHttpClient()`: `FetchClient` on web, `http.Client` elsewhere |
| `lib/data/services/ai/sse_decoder.dart` (new) | `SseEvent`, `decodeSse` |
| `lib/domain/models/ai_provider.dart` (new) | `ChatAdapter`, `KeyRule`, `ProviderPresetId`, `ProviderPreset`, `providerPresets`, `presetFor`, `AiProvider` |
| `lib/domain/models/chat.dart` (new) | `ChatRole`, `ChatTurn`, `ReplyEvent` (`ReplyText`, `ReplyFailed`), `AiError` and its cases |
| `lib/data/services/ai/reply_stream.dart` (new) | `errorForStatus`, `replyStream`, `getJson`, `modelIds`, `endpoint` |
| `lib/data/services/ai/chat_client.dart` (new) | `ChatClient` interface, `answerMaxTokens` |
| `lib/data/services/ai/openai_compatible_client.dart` (new) | OpenAI-compatible adapter |
| `lib/data/services/ai/anthropic_client.dart` (new) | Anthropic Messages adapter |
| `lib/data/services/ai/chat_client_factory.dart` (new) | picks the adapter for an `AiProvider` |
| `lib/data/services/ai/ai_provider_service.dart` (new) | providers, active id and keys in `shared_preferences` |
| `lib/data/repositories/ai_provider/ai_provider_repository.dart` (+ `_local`) (new) | saved providers, keys, test connection, fetch models |
| `lib/domain/ai_teacher/grounding.dart` (new) | `AskContext`, `CitationTarget`, `Grounding`, `buildGrounding` |
| `lib/domain/ai_teacher/answer_parser.dart` (new) | `AnswerSegment` types, `ParsedAnswer`, `parseAnswer` |
| `lib/data/repositories/ai_teacher/ai_teacher_repository.dart` (+ `_local`) (new) | grounding with the reading key, asking the active provider |
| `lib/domain/models/gguf_file.dart` (new) | `GgufFile`, `ggufFilesFrom`, `quantOf`, `GgufRuntime`, commands, GGUF errors |
| `lib/data/services/ai/hugging_face_gguf_service.dart` (new) | lists a repo's files from the Hugging Face API |
| `lib/data/repositories/gguf/gguf_repository.dart` (+ `_remote`) (new) | a repo's GGUF files, validated |
| `lib/config/dependencies.dart` | provides the new services and repositories |
| `lib/ui/core/ui/ai_error_text.dart` (new) | `aiErrorText` |
| `lib/ui/teacher/view_models/ask_viewmodel.dart` (new) | `ChatExchange`, `AskViewModel` |
| `lib/ui/teacher/widgets/ask_panel.dart` (new) | the chat under the offline notes |
| `lib/ui/teacher/widgets/help_sheet.dart` | optional `createAsk`; shows `AskPanel`; opens citations |
| `lib/ui/lesson/view_models/lesson_viewmodel.dart`, `lib/ui/lesson/widgets/lesson_screen.dart` | `askFor(section)`; passes it to `AskTeacherButton` |
| `lib/ui/settings/view_models/ai_settings_viewmodel.dart` (new) | the AI teacher section's state |
| `lib/ui/settings/view_models/provider_form_viewmodel.dart` (new) | Add / Edit provider form |
| `lib/ui/settings/view_models/gguf_picker_viewmodel.dart` (new) | GGUF picker |
| `lib/ui/settings/widgets/ai_teacher_section.dart`, `provider_form_sheet.dart`, `gguf_picker_sheet.dart` (new) | Settings UI |
| `lib/ui/settings/view_models/settings_viewmodel.dart`, `lib/ui/settings/widgets/settings_screen.dart` | `aiSettings()` factory; shows the section |
| `lib/routing/router.dart` | wires the new repositories into lesson and settings view models |
| `test/testing/fakes.dart`, `test/testing/app.dart` | AI fakes and `testApp` parameters |
| `tool/fake_openai_server.py` (new) | a streaming, CORS-enabled stand-in server for the functional check |
| `docs/ai-teacher-setup.md` (new), `README.md` | setup help per provider; feature list |

---

### Task 1: HTTP client and SSE decoder

**Files:**
- Modify: `pubspec.yaml`
- Create: `lib/data/services/ai/http_client.dart`, `lib/data/services/ai/http_client_io.dart`, `lib/data/services/ai/http_client_web.dart`, `lib/data/services/ai/sse_decoder.dart`
- Test: `test/data/services/ai/sse_decoder_test.dart`

**Interfaces:**
- Produces: `http.Client createHttpClient()`; `class SseEvent { String? event; String data; }`; `Stream<SseEvent> decodeSse(Stream<List<int>> bytes)`.

- [ ] **Step 1: Add the packages**

Run (sandbox disabled, network to pub.dev): `flutter pub add http fetch_client`
Expected: `pubspec.yaml` lists `http: ^1.x` and `fetch_client: ^1.x` under dependencies.

- [ ] **Step 2: Write the failing test**

`test/data/services/ai/sse_decoder_test.dart`:

```dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/services/ai/sse_decoder.dart';

Stream<List<int>> _chunks(List<String> parts) =>
    Stream.fromIterable(parts.map(utf8.encode));

Future<List<(String?, String)>> _decode(Stream<List<int>> bytes) =>
    decodeSse(bytes).map((event) => (event.event, event.data)).toList();

void main() {
  test('decodes events split across chunks', () async {
    final events = await _decode(
      _chunks(['data: {"a":', '1}\n\nevent: ping\nda', 'ta: x\n\n']),
    );
    expect(events, [(null, '{"a":1}'), ('ping', 'x')]);
  });

  test('skips comments and joins multi-line data', () async {
    final events = await _decode(
      _chunks([': keep-alive\n\n', 'data: one\ndata: two\n\n']),
    );
    expect(events, [(null, 'one\ntwo')]);
  });

  test('handles CRLF and a last event with no blank line after it', () async {
    final events = await _decode(_chunks(['data: a\r\n\r\ndata: b']));
    expect(events, [(null, 'a'), (null, 'b')]);
  });

  test('keeps a character whose bytes are split across chunks', () async {
    final bytes = utf8.encode('data: é\n\n');
    final events = await _decode(
      Stream.fromIterable([bytes.sublist(0, 7), bytes.sublist(7)]),
    );
    expect(events, [(null, 'é')]);
  });
}
```

- [ ] **Step 3: Run it to see it fail**

Run: `flutter test test/data/services/ai/sse_decoder_test.dart`
Expected: FAIL, `sse_decoder.dart` doesn't exist.

- [ ] **Step 4: Write the decoder and the client factory**

`lib/data/services/ai/sse_decoder.dart`:

```dart
import 'dart:convert';

/// One server-sent event: its `event:` name, if any, and its `data:` lines
/// joined with newlines.
class SseEvent {
  const SseEvent({required this.data, this.event});

  final String? event;
  final String data;
}

/// Splits a `text/event-stream` body into events. Tolerates events split
/// across chunks, CRLF line endings, comment lines and a final event with
/// no blank line after it.
Stream<SseEvent> decodeSse(Stream<List<int>> bytes) async* {
  String? event;
  var data = <String>[];
  final lines = bytes.transform(utf8.decoder).transform(const LineSplitter());
  await for (final line in lines) {
    if (line.isEmpty) {
      if (data.isNotEmpty) yield SseEvent(event: event, data: data.join('\n'));
      event = null;
      data = [];
      continue;
    }
    if (line.startsWith(':')) continue;
    final colon = line.indexOf(':');
    final field = colon == -1 ? line : line.substring(0, colon);
    var value = colon == -1 ? '' : line.substring(colon + 1);
    if (value.startsWith(' ')) value = value.substring(1);
    if (field == 'event') event = value;
    if (field == 'data') data = [...data, value];
  }
  if (data.isNotEmpty) yield SseEvent(event: event, data: data.join('\n'));
}
```

`lib/data/services/ai/http_client.dart`:

```dart
import 'package:http/http.dart' as http;

import 'http_client_io.dart'
    if (dart.library.js_interop) 'http_client_web.dart' as platform;

/// The HTTP client the AI teacher uses. On the web it is a fetch-based
/// client, because the default browser client buffers the whole response
/// and so can't stream a reply.
http.Client createHttpClient() => platform.createHttpClient();
```

`lib/data/services/ai/http_client_io.dart`:

```dart
import 'package:http/http.dart' as http;

http.Client createHttpClient() => http.Client();
```

`lib/data/services/ai/http_client_web.dart`:

```dart
import 'package:fetch_client/fetch_client.dart';
import 'package:http/http.dart' as http;

http.Client createHttpClient() => FetchClient(mode: RequestMode.cors);
```

If `fetch_client`'s current version names the constructor or mode differently, follow its README on pub.dev; the file must still export `createHttpClient()`.

- [ ] **Step 5: Run the test and analyze**

Run: `dart format lib/data/services/ai test/data/services/ai && flutter test test/data/services/ai/sse_decoder_test.dart && flutter analyze`
Expected: all 4 tests pass; `No issues found!`

- [ ] **Step 6: Commit**

```bash
git add pubspec.yaml pubspec.lock lib/data/services/ai test/data/services/ai
git commit -m "feat: HTTP client and server-sent event decoder for the AI teacher"
```

---

### Task 2: Provider and chat models

**Files:**
- Create: `lib/domain/models/ai_provider.dart`, `lib/domain/models/chat.dart`
- Test: `test/domain/models/ai_provider_test.dart`

**Interfaces:**
- Produces, with exactly these names:
  - `enum ChatAdapter { openAiCompatible, anthropic }`, `enum KeyRule { required, optional, none }`
  - `enum ProviderPresetId { anthropic, openAi, gemini, openRouter, groq, ollama, lmStudio, huggingFaceGguf, custom }`
  - `ProviderPreset` fields `id, name, adapter, baseUrl, keyRule, isLocal, suggestedModels, setupTip, helpUrl`; getter `defaultModel`
  - `const List<ProviderPreset> providerPresets`; `ProviderPreset presetFor(ProviderPresetId id)`
  - `AiProvider(id, presetId, name, baseUrl, model, rememberKey)` with `fromJson`, `toJson`, `preset`, `adapter`, `isLocal`, `copyWith`
  - `ChatTurn(ChatRole role, String text)`; `ReplyText(String text)`, `ReplyFailed(AiError error)`
  - `AiError` cases: `NotSetUp()`, `KeyMissing()`, `KeyRejected()`, `ModelNotFound()`, `RateLimited({Duration? retryAfter})`, `Unreachable({required bool isLocal})`, `TimedOut()`, `BadResponse(String detail)`

- [ ] **Step 1: Write the failing test**

`test/domain/models/ai_provider_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';

void main() {
  const provider = AiProvider(
    id: 'p1',
    presetId: ProviderPresetId.ollama,
    name: 'Ollama',
    baseUrl: 'http://localhost:11434/v1',
    model: 'llama3.2',
    rememberKey: false,
  );

  test('round-trips through JSON', () {
    final copy = AiProvider.fromJson(provider.toJson());
    expect(copy.toJson(), provider.toJson());
  });

  test('rejects JSON with a missing field or an unknown preset', () {
    expect(() => AiProvider.fromJson({'id': 'p1'}), throwsFormatException);
    expect(
      () => AiProvider.fromJson({...provider.toJson(), 'preset': 'nope'}),
      throwsFormatException,
    );
  });

  test('a local preset or a localhost custom URL counts as local', () {
    expect(provider.isLocal, isTrue);
    const custom = AiProvider(
      id: 'p2',
      presetId: ProviderPresetId.custom,
      name: 'Mine',
      baseUrl: 'http://127.0.0.1:8080/v1',
      model: 'm',
    );
    expect(custom.isLocal, isTrue);
    expect(
      custom.copyWith(baseUrl: 'https://example.com/v1').isLocal,
      isFalse,
    );
  });

  test('every preset is listed once, and Anthropic defaults to Haiku', () {
    expect(
      providerPresets.map((p) => p.id).toSet(),
      ProviderPresetId.values.toSet(),
    );
    expect(providerPresets, hasLength(ProviderPresetId.values.length));
    final anthropic = presetFor(ProviderPresetId.anthropic);
    expect(anthropic.defaultModel, 'claude-haiku-4-5');
    expect(anthropic.suggestedModels, contains('claude-sonnet-5'));
    expect(anthropic.adapter, ChatAdapter.anthropic);
  });

  test('keys: cloud presets need one, local ones take none', () {
    expect(presetFor(ProviderPresetId.openRouter).keyRule, KeyRule.required);
    expect(presetFor(ProviderPresetId.ollama).keyRule, KeyRule.none);
    expect(presetFor(ProviderPresetId.custom).keyRule, KeyRule.optional);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/domain/models/ai_provider_test.dart`
Expected: FAIL, `ai_provider.dart` doesn't exist.

- [ ] **Step 3: Write the models**

Before writing the preset table, check with a web search that each suggested model id below is still offered (OpenAI `gpt-5-mini`, Gemini `gemini-2.5-flash`, OpenRouter `meta-llama/llama-3.3-70b-instruct:free`, Groq `llama-3.1-8b-instant`). If one has been retired, use that provider's current small or free model and say so in the task report. Keep the Anthropic ids exactly as written.

`lib/domain/models/ai_provider.dart`:

```dart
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
    suggestedModels: ['gemini-2.5-flash'],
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
    suggestedModels: ['llama-3.1-8b-instant'],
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
```

`lib/domain/models/chat.dart`:

```dart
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
```

- [ ] **Step 4: Run the tests and analyze**

Run: `dart format lib/domain/models/ai_provider.dart lib/domain/models/chat.dart test/domain/models/ai_provider_test.dart && flutter test test/domain/models/ai_provider_test.dart && flutter analyze`
Expected: 5 tests pass; no issues.

- [ ] **Step 5: Commit**

```bash
git add lib/domain/models/ai_provider.dart lib/domain/models/chat.dart test/domain/models/ai_provider_test.dart
git commit -m "feat: AI provider presets and chat models"
```

---

### Task 3: OpenAI-compatible client

**Files:**
- Create: `lib/data/services/ai/reply_stream.dart`, `lib/data/services/ai/chat_client.dart`, `lib/data/services/ai/openai_compatible_client.dart`
- Test: `test/data/services/ai/openai_compatible_client_test.dart`

**Interfaces:**
- Consumes: `decodeSse`, `SseEvent` (Task 1); `ChatTurn`, `ReplyEvent`, `AiError` cases (Task 2).
- Produces:
  - `abstract class ChatClient { Stream<ReplyEvent> streamReply({required String system, required List<ChatTurn> turns}); Future<Result<List<String>>> listModels(); }`
  - `const int answerMaxTokens = 1024;` `const Duration replyIdleTimeout = Duration(seconds: 60);`
  - `AiError errorForStatus(int status, Map<String, String> headers)`
  - `Stream<ReplyEvent> replyStream({required http.Client client, required http.BaseRequest request, required bool isLocal, required ReplyEvent? Function(SseEvent) fromEvent, required String? Function(Object?) fromWholeBody, Duration idleTimeout})`
  - `Future<Result<Object?>> getJson({required http.Client client, required Uri uri, required Map<String, String> headers, required bool isLocal})`
  - `List<String> modelIds(Object? json)`; `Uri endpoint(String baseUrl, String path)`
  - `OpenAiCompatibleClient({required http.Client httpClient, required String baseUrl, required String model, required bool isLocal, String? apiKey, Duration idleTimeout = replyIdleTimeout})`

- [ ] **Step 1: Write the failing test**

`test/data/services/ai/openai_compatible_client_test.dart`:

```dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reading_good_code/data/services/ai/openai_compatible_client.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/utils/result.dart';

http.StreamedResponse _sse(List<String> events) => http.StreamedResponse(
      Stream.fromIterable(
          [for (final e in events) utf8.encode('data: $e\n\n')]),
      200,
      headers: {'content-type': 'text/event-stream'},
    );

OpenAiCompatibleClient _client(
  http.Client mock, {
  String? key = 'sk-test',
  bool isLocal = false,
  Duration idleTimeout = const Duration(seconds: 60),
}) =>
    OpenAiCompatibleClient(
      httpClient: mock,
      baseUrl: 'https://api.example.com/v1/',
      model: 'm1',
      apiKey: key,
      isLocal: isLocal,
      idleTimeout: idleTimeout,
    );

const _turns = [ChatTurn(ChatRole.user, 'Why?')];

Future<List<ReplyEvent>> _reply(OpenAiCompatibleClient client) =>
    client.streamReply(system: 'Rules', turns: _turns).toList();

Matcher _failedWith(Matcher error) =>
    isA<ReplyFailed>().having((e) => e.error, 'error', error);

void main() {
  test('streams text and sends the prompt, turns, model and key', () async {
    late http.BaseRequest sent;
    late Map<String, Object?> body;
    final mock = MockClient.streaming((request, bodyStream) async {
      sent = request;
      body = jsonDecode(await bodyStream.bytesToString())
          as Map<String, Object?>;
      return _sse([
        '{"choices":[{"delta":{"content":"Hel"}}]}',
        '{"choices":[{"delta":{"role":"assistant"}}]}',
        '{"choices":[{"delta":{"content":"lo"}}]}',
        '[DONE]',
      ]);
    });

    final events = await _reply(_client(mock));

    expect(events.whereType<ReplyText>().map((e) => e.text).join(), 'Hello');
    expect(events.whereType<ReplyFailed>(), isEmpty);
    expect(sent.url.toString(),
        'https://api.example.com/v1/chat/completions');
    expect(sent.headers['authorization'], 'Bearer sk-test');
    expect(body['model'], 'm1');
    expect(body['stream'], true);
    expect(body['max_tokens'], 1024);
    expect(body['messages'], [
      {'role': 'system', 'content': 'Rules'},
      {'role': 'user', 'content': 'Why?'},
    ]);
  });

  test('sends no authorization header without a key', () async {
    late http.BaseRequest sent;
    final mock = MockClient.streaming((request, _) async {
      sent = request;
      return _sse(['[DONE]']);
    });
    await _reply(_client(mock, key: null));
    expect(sent.headers.containsKey('authorization'), isFalse);
  });

  test('reads a whole JSON reply when the server does not stream', () async {
    final mock = MockClient.streaming((_, __) async => http.StreamedResponse(
          Stream.value(utf8.encode(
              '{"choices":[{"message":{"role":"assistant","content":"Hi"}}]}')),
          200,
          headers: {'content-type': 'application/json'},
        ));
    final events = await _reply(_client(mock));
    expect(events.single,
        isA<ReplyText>().having((e) => e.text, 'text', 'Hi'));
  });

  test('maps HTTP statuses to AI errors', () async {
    final cases = <(int, Map<String, String>, Matcher)>[
      (401, {}, isA<KeyRejected>()),
      (403, {}, isA<KeyRejected>()),
      (404, {}, isA<ModelNotFound>()),
      (
        429,
        {'retry-after': '7'},
        isA<RateLimited>().having(
            (e) => e.retryAfter, 'retryAfter', const Duration(seconds: 7)),
      ),
      (500, {}, isA<BadResponse>()),
    ];
    for (final (status, headers, matcher) in cases) {
      final mock = MockClient.streaming((_, __) async => http.StreamedResponse(
            Stream.value(utf8.encode('{}')),
            status,
            headers: headers,
          ));
      final events = await _reply(_client(mock));
      expect(events.single, _failedWith(matcher), reason: 'status $status');
    }
  });

  test('a network failure is Unreachable, marked local for local servers',
      () async {
    final mock = MockClient.streaming(
        (_, __) async => throw http.ClientException('refused'));
    final events = await _reply(_client(mock, isLocal: true));
    expect(
      events.single,
      _failedWith(
          isA<Unreachable>().having((e) => e.isLocal, 'isLocal', true)),
    );
  });

  test('an error event ends the reply', () async {
    final mock = MockClient.streaming((_, __) async => _sse([
          '{"choices":[{"delta":{"content":"Par"}}]}',
          '{"error":{"message":"overloaded"}}',
          '{"choices":[{"delta":{"content":"never"}}]}',
        ]));
    final events = await _reply(_client(mock));
    expect(events, hasLength(2));
    expect(events.last, _failedWith(isA<BadResponse>()));
  });

  test('no data for too long is TimedOut', () async {
    final silent = StreamController<List<int>>();
    addTearDown(silent.close);
    final mock = MockClient.streaming((_, __) async => http.StreamedResponse(
          silent.stream,
          200,
          headers: {'content-type': 'text/event-stream'},
        ));
    final events = await _reply(
        _client(mock, idleTimeout: const Duration(milliseconds: 50)));
    expect(events.single, _failedWith(isA<TimedOut>()));
  });

  test('listModels returns the ids, sorted', () async {
    late Uri asked;
    final mock = MockClient((request) async {
      asked = request.url;
      return http.Response('{"data":[{"id":"b"},{"id":"a"},{"x":1}]}', 200);
    });
    final result = await _client(mock).listModels();
    expect(asked.toString(), 'https://api.example.com/v1/models');
    expect((result as Ok<List<String>>).value, ['a', 'b']);
  });

  test('listModels maps a rejected key', () async {
    final mock = MockClient((_) async => http.Response('{}', 401));
    final result = await _client(mock).listModels();
    expect((result as Error<List<String>>).error, isA<KeyRejected>());
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/data/services/ai/openai_compatible_client_test.dart`
Expected: FAIL, `openai_compatible_client.dart` doesn't exist.

- [ ] **Step 3: Write the shared reply plumbing**

`lib/data/services/ai/chat_client.dart`:

```dart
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
```

`lib/data/services/ai/reply_stream.dart`:

```dart
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../domain/models/chat.dart';
import '../../../utils/result.dart';
import 'sse_decoder.dart';

/// How long a reply may go with no data before it counts as timed out.
const Duration replyIdleTimeout = Duration(seconds: 60);

const Duration _listTimeout = Duration(seconds: 15);

/// The [AiError] for a non-200 [status].
AiError errorForStatus(int status, Map<String, String> headers) =>
    switch (status) {
      401 || 403 => const KeyRejected(),
      404 => const ModelNotFound(),
      429 => RateLimited(retryAfter: _seconds(headers['retry-after'])),
      _ => BadResponse('HTTP $status'),
    };

Duration? _seconds(String? value) {
  final seconds = int.tryParse(value?.trim() ?? '');
  return seconds == null ? null : Duration(seconds: seconds);
}

/// [baseUrl] with any trailing slashes removed, then [path].
Uri endpoint(String baseUrl, String path) =>
    Uri.parse('${baseUrl.trim().replaceFirst(RegExp(r'/+$'), '')}$path');

/// Sends [request] and turns the reply into [ReplyEvent]s. A streamed reply
/// goes through [fromEvent] (null means "nothing to show"); a plain JSON
/// reply, from a server or proxy that ignores `stream`, goes through
/// [fromWholeBody]. Never throws.
Stream<ReplyEvent> replyStream({
  required http.Client client,
  required http.BaseRequest request,
  required bool isLocal,
  required ReplyEvent? Function(SseEvent event) fromEvent,
  required String? Function(Object? json) fromWholeBody,
  Duration idleTimeout = replyIdleTimeout,
}) async* {
  try {
    final response = await client.send(request).timeout(idleTimeout);
    if (response.statusCode != 200) {
      yield ReplyFailed(errorForStatus(response.statusCode, response.headers));
      return;
    }
    final type = response.headers['content-type'] ?? '';
    if (!type.contains('text/event-stream')) {
      final body = await response.stream.bytesToString().timeout(idleTimeout);
      final text = fromWholeBody(jsonDecode(body));
      yield text == null
          ? const ReplyFailed(BadResponse('no text in the reply'))
          : ReplyText(text);
      return;
    }
    await for (final event
        in decodeSse(response.stream.timeout(idleTimeout))) {
      final reply = fromEvent(event);
      if (reply == null) continue;
      yield reply;
      if (reply is ReplyFailed) return;
    }
  } on TimeoutException {
    yield const ReplyFailed(TimedOut());
  } on http.ClientException {
    yield ReplyFailed(Unreachable(isLocal: isLocal));
  } on FormatException {
    yield const ReplyFailed(BadResponse('unreadable reply'));
  }
}

/// GETs [uri] and decodes its JSON body. Never throws.
Future<Result<Object?>> getJson({
  required http.Client client,
  required Uri uri,
  required Map<String, String> headers,
  required bool isLocal,
}) async {
  try {
    final response =
        await client.get(uri, headers: headers).timeout(_listTimeout);
    if (response.statusCode != 200) {
      return Result.error(
          errorForStatus(response.statusCode, response.headers));
    }
    return Result.ok(jsonDecode(response.body));
  } on TimeoutException {
    return const Result.error(TimedOut());
  } on http.ClientException {
    return Result.error(Unreachable(isLocal: isLocal));
  } on FormatException {
    return const Result.error(BadResponse('unreadable reply'));
  }
}

/// The `data[].id` values of a model list, sorted. Both adapters' model
/// lists have this shape.
List<String> modelIds(Object? json) {
  if (json case {'data': final List<Object?> models}) {
    final ids = [
      for (final model in models)
        if (model case {'id': final String id}) id,
    ]..sort();
    return List.unmodifiable(ids);
  }
  return const [];
}
```

- [ ] **Step 4: Write the OpenAI-compatible client**

`lib/data/services/ai/openai_compatible_client.dart`:

```dart
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../domain/models/chat.dart';
import '../../../utils/result.dart';
import 'chat_client.dart';
import 'reply_stream.dart';
import 'sse_decoder.dart';

/// The chat-completions API that OpenAI, Gemini's OpenAI endpoint,
/// OpenRouter, Groq, Ollama, LM Studio and llama.cpp's server all speak.
class OpenAiCompatibleClient implements ChatClient {
  OpenAiCompatibleClient({
    required http.Client httpClient,
    required String baseUrl,
    required String model,
    required bool isLocal,
    String? apiKey,
    Duration idleTimeout = replyIdleTimeout,
  })  : _http = httpClient,
        _baseUrl = baseUrl,
        _model = model,
        _isLocal = isLocal,
        _apiKey = apiKey,
        _idleTimeout = idleTimeout;

  final http.Client _http;
  final String _baseUrl;
  final String _model;
  final bool _isLocal;
  final String? _apiKey;
  final Duration _idleTimeout;

  Map<String, String> get _headers => {
        'content-type': 'application/json',
        if (_apiKey case final key? when key.isNotEmpty)
          'authorization': 'Bearer $key',
      };

  @override
  Stream<ReplyEvent> streamReply({
    required String system,
    required List<ChatTurn> turns,
  }) {
    final request =
        http.Request('POST', endpoint(_baseUrl, '/chat/completions'))
          ..headers.addAll(_headers)
          ..body = jsonEncode({
            'model': _model,
            'stream': true,
            'max_tokens': answerMaxTokens,
            'messages': [
              {'role': 'system', 'content': system},
              for (final turn in turns)
                {'role': turn.role.name, 'content': turn.text},
            ],
          });
    return replyStream(
      client: _http,
      request: request,
      isLocal: _isLocal,
      fromEvent: _fromEvent,
      fromWholeBody: _fromWholeBody,
      idleTimeout: _idleTimeout,
    );
  }

  static ReplyEvent? _fromEvent(SseEvent event) {
    if (event.data.trim() == '[DONE]') return null;
    final json = jsonDecode(event.data);
    if (json case {'error': {'message': final String message}}) {
      return ReplyFailed(BadResponse(message));
    }
    if (json
        case {'choices': [{'delta': {'content': final String text}}, ...]}
        when text.isNotEmpty) {
      return ReplyText(text);
    }
    return null;
  }

  static String? _fromWholeBody(Object? json) => switch (json) {
        {'choices': [{'message': {'content': final String text}}, ...]} =>
          text,
        _ => null,
      };

  @override
  Future<Result<List<String>>> listModels() async {
    final result = await getJson(
      client: _http,
      uri: endpoint(_baseUrl, '/models'),
      headers: _headers,
      isLocal: _isLocal,
    );
    return switch (result) {
      Ok(:final value) => Result.ok(modelIds(value)),
      Error(:final error) => Result.error(error),
    };
  }
}
```

- [ ] **Step 5: Run the tests and analyze**

Run: `dart format lib/data/services/ai test/data/services/ai && flutter test test/data/services/ai && flutter analyze`
Expected: all pass; no issues.

- [ ] **Step 6: Commit**

```bash
git add lib/data/services/ai test/data/services/ai
git commit -m "feat: OpenAI-compatible chat client with streaming and error mapping"
```

---

### Task 4: Anthropic client

**Files:**
- Create: `lib/data/services/ai/anthropic_client.dart`
- Test: `test/data/services/ai/anthropic_client_test.dart`

**Interfaces:**
- Consumes: `ChatClient`, `answerMaxTokens`, `replyStream`, `getJson`, `modelIds`, `endpoint`, `replyIdleTimeout` (Task 3).
- Produces: `AnthropicClient({required http.Client httpClient, required String baseUrl, required String model, required String apiKey, Duration idleTimeout = replyIdleTimeout})`; `const String anthropicVersion = '2023-06-01';`

- [ ] **Step 1: Write the failing test**

`test/data/services/ai/anthropic_client_test.dart`:

```dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reading_good_code/data/services/ai/anthropic_client.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/utils/result.dart';

http.StreamedResponse _sse(List<(String, String)> events) =>
    http.StreamedResponse(
      Stream.fromIterable([
        for (final (name, data) in events)
          utf8.encode('event: $name\ndata: $data\n\n'),
      ]),
      200,
      headers: {'content-type': 'text/event-stream; charset=utf-8'},
    );

AnthropicClient _client(http.Client mock,
        {String model = 'claude-haiku-4-5'}) =>
    AnthropicClient(
      httpClient: mock,
      baseUrl: 'https://api.anthropic.com',
      model: model,
      apiKey: 'sk-ant-test',
    );

const _turns = [
  ChatTurn(ChatRole.user, 'Why?'),
  ChatTurn(ChatRole.assistant, 'Because.'),
  ChatTurn(ChatRole.user, 'And?'),
];

const _delta = '{"type":"content_block_delta","index":0,'
    '"delta":{"type":"text_delta","text":"';

void main() {
  test('streams text deltas with the browser-access headers', () async {
    late http.BaseRequest sent;
    late Map<String, Object?> body;
    final mock = MockClient.streaming((request, bodyStream) async {
      sent = request;
      body = jsonDecode(await bodyStream.bytesToString())
          as Map<String, Object?>;
      return _sse([
        ('message_start', '{"type":"message_start","message":{"id":"m"}}'),
        ('content_block_delta', '${_delta}Hel"}}'),
        ('ping', '{"type":"ping"}'),
        ('content_block_delta', '${_delta}lo"}}'),
        ('message_stop', '{"type":"message_stop"}'),
      ]);
    });

    final events = await _client(mock)
        .streamReply(system: 'Rules', turns: _turns)
        .toList();

    expect(events.whereType<ReplyText>().map((e) => e.text).join(), 'Hello');
    expect(sent.url.toString(), 'https://api.anthropic.com/v1/messages');
    expect(sent.headers['x-api-key'], 'sk-ant-test');
    expect(sent.headers['anthropic-version'], '2023-06-01');
    expect(sent.headers['anthropic-dangerous-direct-browser-access'], 'true');
    expect(body['model'], 'claude-haiku-4-5');
    expect(body['system'], 'Rules');
    expect(body['stream'], true);
    expect(body['max_tokens'], 1024);
    expect(body['thinking'], {'type': 'disabled'});
    expect(body['messages'], [
      {'role': 'user', 'content': 'Why?'},
      {'role': 'assistant', 'content': 'Because.'},
      {'role': 'user', 'content': 'And?'},
    ]);
  });

  test('leaves thinking unset for other model families', () async {
    late Map<String, Object?> body;
    final mock = MockClient.streaming((_, bodyStream) async {
      body = jsonDecode(await bodyStream.bytesToString())
          as Map<String, Object?>;
      return _sse([]);
    });
    await _client(mock, model: 'claude-opus-5')
        .streamReply(system: 'Rules', turns: _turns)
        .toList();
    expect(body.containsKey('thinking'), isFalse);
  });

  test('a rate-limit error event is RateLimited; others are BadResponse',
      () async {
    for (final (type, matcher) in [
      ('rate_limit_error', isA<RateLimited>()),
      ('overloaded_error', isA<BadResponse>()),
    ]) {
      final mock = MockClient.streaming((_, __) async => _sse([
            (
              'error',
              '{"type":"error","error":{"type":"$type","message":"busy"}}'
            ),
          ]));
      final events = await _client(mock)
          .streamReply(system: 'R', turns: _turns)
          .toList();
      expect(events.single,
          isA<ReplyFailed>().having((e) => e.error, 'error', matcher));
    }
  });

  test('reads a whole JSON reply when not streamed', () async {
    final mock = MockClient.streaming((_, __) async => http.StreamedResponse(
          Stream.value(utf8.encode('{"content":[{"type":"text","text":"Hi "},'
              '{"type":"text","text":"there"}]}')),
          200,
          headers: {'content-type': 'application/json'},
        ));
    final events =
        await _client(mock).streamReply(system: 'R', turns: _turns).toList();
    expect(events.single,
        isA<ReplyText>().having((e) => e.text, 'text', 'Hi there'));
  });

  test('listModels reads /v1/models with the same headers', () async {
    late http.Request asked;
    final mock = MockClient((request) async {
      asked = request;
      return http.Response(
          '{"data":[{"id":"claude-sonnet-5"},{"id":"claude-haiku-4-5"}]}',
          200);
    });
    final result = await _client(mock).listModels();
    expect(asked.url.toString(), 'https://api.anthropic.com/v1/models');
    expect(asked.headers['x-api-key'], 'sk-ant-test');
    expect((result as Ok<List<String>>).value,
        ['claude-haiku-4-5', 'claude-sonnet-5']);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/data/services/ai/anthropic_client_test.dart`
Expected: FAIL, `anthropic_client.dart` doesn't exist.

- [ ] **Step 3: Write the client**

`lib/data/services/ai/anthropic_client.dart`:

```dart
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../domain/models/chat.dart';
import '../../../utils/result.dart';
import 'chat_client.dart';
import 'reply_stream.dart';
import 'sse_decoder.dart';

const String anthropicVersion = '2023-06-01';

/// Anthropic's Messages API, called straight from the browser. There is no
/// official Dart SDK, so this is plain HTTP.
class AnthropicClient implements ChatClient {
  AnthropicClient({
    required http.Client httpClient,
    required String baseUrl,
    required String model,
    required String apiKey,
    Duration idleTimeout = replyIdleTimeout,
  })  : _http = httpClient,
        _baseUrl = baseUrl,
        _model = model,
        _apiKey = apiKey,
        _idleTimeout = idleTimeout;

  final http.Client _http;
  final String _baseUrl;
  final String _model;
  final String _apiKey;
  final Duration _idleTimeout;

  Map<String, String> get _headers => {
        'content-type': 'application/json',
        'x-api-key': _apiKey,
        'anthropic-version': anthropicVersion,
        // Anthropic refuses browser calls without this opt-in.
        'anthropic-dangerous-direct-browser-access': 'true',
      };

  /// Haiku and Sonnet accept thinking turned off, which keeps these short
  /// answers cheap. Other families (Opus 5.5, Fable) reject it, so they get
  /// no `thinking` field at all.
  bool get _canDisableThinking =>
      _model.startsWith('claude-haiku-') ||
      _model.startsWith('claude-sonnet-');

  @override
  Stream<ReplyEvent> streamReply({
    required String system,
    required List<ChatTurn> turns,
  }) {
    final request = http.Request('POST', endpoint(_baseUrl, '/v1/messages'))
      ..headers.addAll(_headers)
      ..body = jsonEncode({
        'model': _model,
        'max_tokens': answerMaxTokens,
        'stream': true,
        'system': system,
        if (_canDisableThinking) 'thinking': {'type': 'disabled'},
        'messages': [
          for (final turn in turns)
            {'role': turn.role.name, 'content': turn.text},
        ],
      });
    return replyStream(
      client: _http,
      request: request,
      isLocal: false,
      fromEvent: _fromEvent,
      fromWholeBody: _fromWholeBody,
      idleTimeout: _idleTimeout,
    );
  }

  static ReplyEvent? _fromEvent(SseEvent event) =>
      switch (jsonDecode(event.data)) {
        {
          'type': 'content_block_delta',
          'delta': {'type': 'text_delta', 'text': final String text},
        } =>
          ReplyText(text),
        {'type': 'error', 'error': {'type': 'rate_limit_error'}} =>
          const ReplyFailed(RateLimited()),
        {'type': 'error', 'error': {'message': final String message}} =>
          ReplyFailed(BadResponse(message)),
        _ => null,
      };

  static String? _fromWholeBody(Object? json) {
    if (json case {'content': final List<Object?> blocks}) {
      final text = [
        for (final block in blocks)
          if (block case {'type': 'text', 'text': final String part}) part,
      ].join();
      return text.isEmpty ? null : text;
    }
    return null;
  }

  @override
  Future<Result<List<String>>> listModels() async {
    final result = await getJson(
      client: _http,
      uri: endpoint(_baseUrl, '/v1/models'),
      headers: _headers,
      isLocal: false,
    );
    return switch (result) {
      Ok(:final value) => Result.ok(modelIds(value)),
      Error(:final error) => Result.error(error),
    };
  }
}
```

- [ ] **Step 4: Run the tests and analyze**

Run: `dart format lib/data/services/ai/anthropic_client.dart test/data/services/ai/anthropic_client_test.dart && flutter test test/data/services/ai && flutter analyze`
Expected: all pass; no issues.

- [ ] **Step 5: Commit**

```bash
git add lib/data/services/ai/anthropic_client.dart test/data/services/ai/anthropic_client_test.dart
git commit -m "feat: Anthropic Messages client for the AI teacher"
```

---

### Task 5: Saved providers and keys

**Files:**
- Create: `lib/data/services/ai/chat_client_factory.dart`, `lib/data/services/ai/ai_provider_service.dart`, `lib/data/repositories/ai_provider/ai_provider_repository.dart`, `lib/data/repositories/ai_provider/ai_provider_repository_local.dart`
- Test: `test/data/repositories/ai_provider_repository_test.dart`

**Interfaces:**
- Consumes: `AiProvider`, `KeyRule` (Task 2); `ChatClient`, `OpenAiCompatibleClient` (Task 3); `AnthropicClient` (Task 4); `createHttpClient` (Task 1); `Clock` from `lib/utils/clock.dart`.
- Produces:
  - `ChatClientFactory({http.Client? httpClient})` with `ChatClient clientFor(AiProvider provider, {String? apiKey})`
  - `AiProviderService(SharedPreferences prefs)`: `readProviders()`, `writeProviders(List<AiProvider>)`, `readActiveId()`, `writeActiveId(String?)`, `readKey(String providerId)`, `writeKey(String providerId, String? key)`
  - `abstract class AiProviderRepository` with: `List<AiProvider> get providers`, `AiProvider? get active`, `bool hasKey(String providerId)`, `String? keyFor(String providerId)`, `String newId()`, `Future<Result<void>> save(AiProvider provider, {String? key})`, `Future<Result<void>> remove(String providerId)`, `Future<Result<void>> setActive(String providerId)`, `Future<Result<void>> forgetKey(String providerId)`, `Future<Result<void>> testConnection(AiProvider provider, {String? key})`, `Future<Result<List<String>>> listModels(AiProvider provider, {String? key})`
  - `AiProviderRepositoryLocal({required AiProviderService service, required ChatClientFactory clients, Clock clock = DateTime.now})`

- [ ] **Step 1: Write the failing test**

`test/data/repositories/ai_provider_repository_test.dart`:

```dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reading_good_code/data/repositories/ai_provider/ai_provider_repository_local.dart';
import 'package:reading_good_code/data/services/ai/ai_provider_service.dart';
import 'package:reading_good_code/data/services/ai/chat_client_factory.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/utils/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _ollama = AiProvider(
  id: 'p1',
  presetId: ProviderPresetId.ollama,
  name: 'Ollama',
  baseUrl: 'http://localhost:11434/v1',
  model: 'llama3.2',
);
const _groq = AiProvider(
  id: 'p2',
  presetId: ProviderPresetId.groq,
  name: 'Groq',
  baseUrl: 'https://api.groq.com/openai/v1',
  model: 'llama-3.1-8b-instant',
);

http.StreamedResponse _sse(String text) => http.StreamedResponse(
      Stream.value(utf8.encode('data: {"choices":[{"delta":{"content":'
          '"$text"}}]}\n\ndata: [DONE]\n\n')),
      200,
      headers: {'content-type': 'text/event-stream'},
    );

Future<(AiProviderRepositoryLocal, SharedPreferences)> _repository({
  Map<String, Object> saved = const {},
  http.Client? client,
}) async {
  SharedPreferences.setMockInitialValues(saved);
  final prefs = await SharedPreferences.getInstance();
  final repository = AiProviderRepositoryLocal(
    service: AiProviderService(prefs),
    clients: ChatClientFactory(
      httpClient:
          client ?? MockClient.streaming((_, __) async => _sse('ok')),
    ),
  );
  return (repository, prefs);
}

void main() {
  test('the first saved provider becomes active and its key is remembered',
      () async {
    final (repository, prefs) = await _repository();
    await repository.save(_groq, key: 'gsk-1');
    expect(repository.active?.id, 'p2');
    expect(repository.keyFor('p2'), 'gsk-1');
    expect(prefs.getString('ai.key.p2'), 'gsk-1');
  });

  test('a session-only key stays in memory, not in preferences', () async {
    final (repository, prefs) = await _repository();
    await repository.save(_groq.copyWith(rememberKey: false), key: 'gsk-1');
    expect(repository.keyFor('p2'), 'gsk-1');
    expect(prefs.getString('ai.key.p2'), isNull);
  });

  test('switching a remembered key to session-only removes it from storage',
      () async {
    final (repository, prefs) = await _repository();
    await repository.save(_groq, key: 'gsk-1');
    await repository.save(_groq.copyWith(rememberKey: false));
    expect(repository.keyFor('p2'), 'gsk-1');
    expect(prefs.getString('ai.key.p2'), isNull);
  });

  test('a new repository reads the saved providers and active one', () async {
    final (first, prefs) = await _repository();
    await first.save(_ollama);
    await first.save(_groq, key: 'gsk-1');
    await first.setActive('p2');
    final second = AiProviderRepositoryLocal(
      service: AiProviderService(prefs),
      clients: ChatClientFactory(
          httpClient: MockClient((_) async => http.Response('', 200))),
    );
    expect(second.providers.map((p) => p.id), ['p1', 'p2']);
    expect(second.active?.id, 'p2');
    expect(second.keyFor('p2'), 'gsk-1');
  });

  test('removing the active provider makes the first remaining one active',
      () async {
    final (repository, prefs) = await _repository();
    await repository.save(_ollama);
    await repository.save(_groq, key: 'gsk-1');
    await repository.setActive('p2');
    await repository.remove('p2');
    expect(repository.providers.map((p) => p.id), ['p1']);
    expect(repository.active?.id, 'p1');
    expect(prefs.getString('ai.key.p2'), isNull);
  });

  test('forgetKey removes the key', () async {
    final (repository, _) = await _repository();
    await repository.save(_groq, key: 'gsk-1');
    await repository.forgetKey('p2');
    expect(repository.hasKey('p2'), isFalse);
  });

  test('an unreadable saved list is ignored', () async {
    final (repository, _) =
        await _repository(saved: {'ai.providers': 'not json'});
    expect(repository.providers, isEmpty);
    expect(repository.active, isNull);
  });

  test('testConnection succeeds when the model answers', () async {
    final (repository, _) = await _repository();
    expect(await repository.testConnection(_ollama), isA<Ok<void>>());
  });

  test('testConnection needs a key for a key-only preset', () async {
    final (repository, _) = await _repository();
    final result = await repository.testConnection(_groq);
    expect((result as Error<void>).error, isA<KeyMissing>());
  });

  test('testConnection reports the provider error', () async {
    final (repository, _) = await _repository(
      client: MockClient.streaming((_, __) async =>
          http.StreamedResponse(Stream.value(utf8.encode('{}')), 401)),
    );
    final result = await repository.testConnection(_groq, key: 'bad');
    expect((result as Error<void>).error, isA<KeyRejected>());
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/data/repositories/ai_provider_repository_test.dart`
Expected: FAIL, missing files.

- [ ] **Step 3: Write the factory and the service**

`lib/data/services/ai/chat_client_factory.dart`:

```dart
import 'package:http/http.dart' as http;

import '../../../domain/models/ai_provider.dart';
import 'anthropic_client.dart';
import 'chat_client.dart';
import 'http_client.dart';
import 'openai_compatible_client.dart';

/// Builds the right [ChatClient] for a saved provider, sharing one HTTP
/// client between them.
class ChatClientFactory {
  ChatClientFactory({http.Client? httpClient})
      : _http = httpClient ?? createHttpClient();

  final http.Client _http;

  ChatClient clientFor(AiProvider provider, {String? apiKey}) =>
      switch (provider.adapter) {
        ChatAdapter.anthropic => AnthropicClient(
            httpClient: _http,
            baseUrl: provider.baseUrl,
            model: provider.model,
            apiKey: apiKey ?? '',
          ),
        ChatAdapter.openAiCompatible => OpenAiCompatibleClient(
            httpClient: _http,
            baseUrl: provider.baseUrl,
            model: provider.model,
            apiKey: apiKey,
            isLocal: provider.isLocal,
          ),
      };
}
```

`lib/data/services/ai/ai_provider_service.dart`:

```dart
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../domain/models/ai_provider.dart';
import '../../../utils/result.dart';

const String _providersKey = 'ai.providers';
const String _activeKey = 'ai.active';
String _keyKey(String providerId) => 'ai.key.$providerId';

/// Stores AI providers, the active one and remembered keys in this
/// browser's storage. Keys are stored apart from providers, one entry each.
class AiProviderService {
  AiProviderService(this._prefs);

  final SharedPreferences _prefs;

  /// The saved providers. An unreadable list, or an unreadable entry in it,
  /// is skipped rather than failing the app.
  List<AiProvider> readProviders() {
    final raw = _prefs.getString(_providersKey);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<Object?>) return const [];
      return List.unmodifiable([
        for (final entry in decoded)
          if (_tryProvider(entry) case final provider?) provider,
      ]);
    } on FormatException catch (error) {
      debugPrint('Ignoring unreadable saved AI providers: $error');
      return const [];
    }
  }

  AiProvider? _tryProvider(Object? entry) {
    if (entry is! Map<String, Object?>) return null;
    try {
      return AiProvider.fromJson(entry);
    } on FormatException catch (error) {
      debugPrint('Ignoring an unreadable saved AI provider: $error');
      return null;
    }
  }

  Future<Result<void>> writeProviders(List<AiProvider> providers) => _saved(
        _prefs.setString(
          _providersKey,
          jsonEncode([for (final provider in providers) provider.toJson()]),
        ),
        'AI providers',
      );

  String? readActiveId() => _prefs.getString(_activeKey);

  Future<Result<void>> writeActiveId(String? providerId) => _saved(
        providerId == null
            ? _prefs.remove(_activeKey)
            : _prefs.setString(_activeKey, providerId),
        'the active AI provider',
      );

  String? readKey(String providerId) => _prefs.getString(_keyKey(providerId));

  /// Saves [key] for [providerId]; null removes it.
  Future<Result<void>> writeKey(String providerId, String? key) => _saved(
        key == null
            ? _prefs.remove(_keyKey(providerId))
            : _prefs.setString(_keyKey(providerId), key),
        'the API key',
      );

  Future<Result<void>> _saved(Future<bool> write, String what) async =>
      await write
          ? const Result.ok(null)
          : Result.error(Exception('Could not save $what'));
}
```

- [ ] **Step 4: Write the repository**

`lib/data/repositories/ai_provider/ai_provider_repository.dart`:

```dart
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
```

`lib/data/repositories/ai_provider/ai_provider_repository_local.dart`:

```dart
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
```

- [ ] **Step 5: Run the tests and analyze**

Run: `dart format lib/data test/data && flutter test test/data/repositories/ai_provider_repository_test.dart && flutter analyze`
Expected: all 10 tests pass; no issues.

- [ ] **Step 6: Commit**

```bash
git add lib/data test/data/repositories/ai_provider_repository_test.dart
git commit -m "feat: saved AI providers with remembered or session-only keys"
```

---

### Task 6: Grounding

**Files:**
- Create: `lib/domain/ai_teacher/grounding.dart`
- Test: `test/domain/ai_teacher/grounding_test.dart`

**Interfaces:**
- Consumes: `Lesson`, `Section`, `CodeLanguage`, `SectionKind` (`lesson.dart`); `SectionHelp`, `codeLines` (`teacher_notes.dart`); `LibraryGuide`.
- Produces:
  - `class AskContext { const AskContext({required Lesson lesson, required Section section, SectionHelp? help, CodeLanguage? language, bool roundAnswered = false}); }`
  - `class CitationTarget { const CitationTarget({required String id, required String title, String? lessonId, String? guideId}); }`
  - `class Grounding { const Grounding({required String system, required Map<String, CitationTarget> citable}); }`
  - `const int groundingCharBudget = 16000;`
  - `Grounding buildGrounding(AskContext context, {LibraryGuide? readingKey, int budget = groundingCharBudget})`

- [ ] **Step 1: Write the failing test**

`test/domain/ai_teacher/grounding_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/ai_teacher/grounding.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../../testing/fakes.dart';

final _codeSection = sampleLesson.sections[1]; // sample.code
final _codeHelp = sampleTeacherNotes.helpFor('sample.code')!;
final _round = sampleRoundLesson.sections
    .firstWhere((s) => s.kind == SectionKind.findMistake);

void main() {
  test('includes the section, its code, output and notes, and the others', () {
    final system = buildGrounding(
      AskContext(
        lesson: sampleLesson,
        section: _codeSection,
        help: _codeHelp,
        language: CodeLanguage.dart,
      ),
      readingKey: sampleGuide,
    ).system;
    expect(system, contains('[[sample.code]] Some code'));
    expect(system, contains("void main() => print('hi');"));
    expect(system, contains('Verified output:'));
    expect(system, contains('Look at what print is given.'));
    expect(system, contains('[[sample.intro]] Intro'));
    expect(system, contains('[[dart-sample-guide.key]] Key'));
    expect(system, contains('Beyond this lesson:'));
  });

  test('citable ids are the lesson sections and the reading key sections', () {
    final grounding = buildGrounding(
      AskContext(lesson: sampleLesson, section: _codeSection),
      readingKey: sampleGuide,
    );
    expect(grounding.citable.keys.toSet(), {
      'sample.intro',
      'sample.code',
      'sample.python',
      'dart-sample-guide.key',
    });
    expect(grounding.citable['sample.intro']!.lessonId, 'sample');
    expect(grounding.citable['dart-sample-guide.key']!.guideId,
        'dart-sample-guide');
  });

  test('an unanswered round hides the mistake and adds the hint-only rule', () {
    final system = buildGrounding(
      AskContext(lesson: sampleRoundLesson, section: _round),
    ).system;
    expect(system, contains('Give hints only'));
    expect(system, isNot(contains(_round.mistake!.explanation)));
    expect(system, isNot(contains(_round.mistake!.fixed)));
  });

  test('an answered round includes the mistake and the fix', () {
    final system = buildGrounding(
      AskContext(
          lesson: sampleRoundLesson, section: _round, roundAnswered: true),
    ).system;
    expect(system, isNot(contains('Give hints only')));
    expect(system, contains(_round.mistake!.explanation));
    expect(system, contains('line ${_round.mistake!.line}'));
  });

  test('over budget: drops the reading key and notes, never the section', () {
    final grounding = buildGrounding(
      AskContext(
        lesson: sampleLesson,
        section: _codeSection,
        help: _codeHelp,
        language: CodeLanguage.dart,
      ),
      readingKey: sampleGuide,
      budget: 10,
    );
    expect(grounding.system, contains("void main() => print('hi');"));
    expect(grounding.system, isNot(contains('dart-sample-guide.key')));
    expect(grounding.system, isNot(contains('main calls print')));
    expect(grounding.citable.containsKey('dart-sample-guide.key'), isFalse);
    expect(grounding.citable.containsKey('sample.code'), isTrue);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/domain/ai_teacher/grounding_test.dart`
Expected: FAIL, `grounding.dart` doesn't exist.

- [ ] **Step 3: Write the builder**

`lib/domain/ai_teacher/grounding.dart` (if `codeLines` isn't in `teacher_notes.dart`, find it with `grep -rn "List<String> codeLines" lib` and import that file):

```dart
import '../models/lesson.dart';
import '../models/library_guide.dart';
import '../models/teacher_notes.dart';

/// About 4,000 tokens at 4 characters a token: small enough for local
/// models with short context windows.
const int groundingCharBudget = 16000;

const String _rules = '''
You are the teacher in CodeMas, an app that teaches beginners to read code.
Answer the learner's question using the lesson material below.
- After each fact you take from the material, cite its section id in double square brackets, like [[<id>]]. Only cite ids that appear in the material.
- If you need to go beyond the material, put that part in its own paragraph that starts with "Beyond this lesson:".
- If the question is not about code, programming or this lesson, say in one friendly sentence that you can only help with the lesson.
- Never say what a program prints unless you quote its verified output from the material.
- Keep answers short (under 150 words) and simple. Use plain text; put code in backticks or fenced code blocks.''';

const String _roundRule = '- The learner is still looking for the mistake '
    'in this round. Give hints only. Never name the line number, the '
    'mistake or the fix.';

/// What the learner is asking about.
class AskContext {
  const AskContext({
    required this.lesson,
    required this.section,
    this.help,
    this.language,
    this.roundAnswered = false,
  });

  final Lesson lesson;
  final Section section;

  /// The section's teacher notes, when it has any.
  final SectionHelp? help;

  /// The learner's language, for its Library reading key.
  final CodeLanguage? language;

  /// For a find-the-mistake round: whether the learner has tapped a line.
  final bool roundAnswered;
}

/// Something an answer may cite: a lesson section or a Library section.
class CitationTarget {
  const CitationTarget({
    required this.id,
    required this.title,
    this.lessonId,
    this.guideId,
  });

  final String id;
  final String title;

  /// Set for a lesson section.
  final String? lessonId;

  /// Set for a Library guide section.
  final String? guideId;
}

/// The system prompt for one question, and the ids it made citable.
class Grounding {
  const Grounding({required this.system, required this.citable});

  final String system;
  final Map<String, CitationTarget> citable;
}

/// What is left out when the prompt is over budget, least useful first.
/// Each level also leaves out everything the earlier ones did.
enum _Trim { none, guideCode, walkthrough, questions, guide }

Grounding buildGrounding(
  AskContext context, {
  LibraryGuide? readingKey,
  int budget = groundingCharBudget,
}) {
  var trim = _Trim.none;
  var system = _prompt(context, readingKey, trim);
  while (system.length > budget && trim != _Trim.guide) {
    trim = _Trim.values[trim.index + 1];
    system = _prompt(context, readingKey, trim);
  }
  final guide = trim == _Trim.guide ? null : readingKey;
  return Grounding(system: system, citable: _citable(context.lesson, guide));
}

String _prompt(AskContext context, LibraryGuide? guide, _Trim trim) {
  final section = context.section;
  final isOpenRound = section.mistake != null && !context.roundAnswered;
  final out = StringBuffer()..writeln(_rules);
  if (isOpenRound) out.writeln(_roundRule);
  out
    ..writeln()
    ..writeln('# The section the learner is on')
    ..writeln(_sectionText(section, showMistake: context.roundAnswered));
  if (context.help case final help?) {
    out.writeln(_notesText(help, trim, isOpenRound: isOpenRound));
  }
  out
    ..writeln()
    ..writeln('# Other sections of this lesson (${context.lesson.title})');
  for (final other in context.lesson.sections) {
    if (other.id != section.id) out.writeln('[[${other.id}]] ${other.title}');
  }
  if (guide != null && trim != _Trim.guide) {
    out
      ..writeln()
      ..writeln('# Reading key: ${guide.title}');
    for (final part in guide.sections) {
      out.writeln(_sectionText(
        part,
        showMistake: false,
        includeCode: trim == _Trim.none,
      ));
    }
  }
  return out.toString().trim();
}

String _sectionText(
  Section section, {
  required bool showMistake,
  bool includeCode = true,
}) {
  final out = StringBuffer()
    ..writeln('[[${section.id}]] ${section.title}')
    ..writeln(section.body);
  for (final item in section.items ?? const <String>[]) {
    out.writeln('- $item');
  }
  final code = section.code;
  if (code != null && includeCode) {
    final numbered = section.mistake == null
        ? code.source
        : [
            for (final (i, line) in codeLines(code.source).indexed)
              '${i + 1} | $line',
          ].join('\n');
    out
      ..writeln('Code (${code.language.label}, ${code.variant.name} version):')
      ..writeln('```${code.language.name}')
      ..writeln(numbered)
      ..writeln('```');
    if (code.expectedOutput case final output?) {
      out
        ..writeln('Verified output:')
        ..writeln('```')
        ..write(output.endsWith('\n') ? output : '$output\n')
        ..writeln('```');
    }
    if (code.explanation case final why?) out.writeln('Why: $why');
  }
  if (section.mistake case final mistake? when showMistake) {
    out
      ..writeln(
          'The mistake is on line ${mistake.line}: ${mistake.explanation}')
      ..writeln('Fixed version:')
      ..writeln('```')
      ..writeln(mistake.fixed)
      ..writeln('```');
  }
  return out.toString().trimRight();
}

String _notesText(SectionHelp help, _Trim trim, {required bool isOpenRound}) {
  // In an open round the last hint names the line, and the walkthrough and
  // common mistakes can give the answer away.
  final hints = isOpenRound && help.hints.isNotEmpty
      ? help.hints.sublist(0, help.hints.length - 1)
      : help.hints;
  final keepWalkthrough =
      !isOpenRound && trim.index < _Trim.walkthrough.index;
  final keepQuestions = trim.index < _Trim.questions.index;
  final out = StringBuffer()..writeln('## Teacher notes for this section');
  if (hints.isNotEmpty) {
    out.writeln('Hints:');
    for (final hint in hints) {
      out.writeln('- $hint');
    }
  }
  if (keepWalkthrough && help.walkthrough.isNotEmpty) {
    out.writeln('Walkthrough:');
    for (final step in help.walkthrough) {
      out.writeln('- lines ${step.lines}: ${step.text}');
    }
  }
  if (!isOpenRound && help.mistakes.isNotEmpty) {
    out.writeln('Common mistakes:');
    for (final mistake in help.mistakes) {
      out.writeln('- ${mistake.mistake} ${mistake.why}');
    }
  }
  if (keepQuestions && help.questions.isNotEmpty) {
    out.writeln('Questions learners ask:');
    for (final question in help.questions) {
      out.writeln('- Q: ${question.question} A: ${question.answer}');
    }
  }
  return out.toString().trimRight();
}

Map<String, CitationTarget> _citable(Lesson lesson, LibraryGuide? guide) =>
    Map.unmodifiable({
      for (final section in lesson.sections)
        section.id: CitationTarget(
          id: section.id,
          title: section.title,
          lessonId: lesson.id,
        ),
      if (guide != null)
        for (final section in guide.sections)
          section.id: CitationTarget(
            id: section.id,
            title: '${guide.title}: ${section.title}',
            guideId: guide.id,
          ),
    });
```

`LineRange.toString()` already prints `start-end`, so the walkthrough reads "lines 1-1".

- [ ] **Step 4: Run the tests and analyze**

Run: `dart format lib/domain/ai_teacher test/domain/ai_teacher && flutter test test/domain/ai_teacher/grounding_test.dart test/architecture && flutter analyze`
Expected: all pass; no issues.

- [ ] **Step 5: Commit**

```bash
git add lib/domain/ai_teacher/grounding.dart test/domain/ai_teacher/grounding_test.dart
git commit -m "feat: ground AI answers in the section, its notes and the reading key"
```

---

### Task 7: Answer parser

**Files:**
- Create: `lib/domain/ai_teacher/answer_parser.dart`
- Test: `test/domain/ai_teacher/answer_parser_test.dart`

**Interfaces:**
- Consumes: `CitationTarget` (Task 6).
- Produces: `sealed class AnswerSegment`; `TextSegment(String text)`, `CodeSegment(String code, {String? language})`, `BeyondSegment(String text)`; `class ParsedAnswer { List<AnswerSegment> segments; List<CitationTarget> citations; }`; `const String beyondPrefix = 'Beyond this lesson:';`; `ParsedAnswer parseAnswer(String raw, Map<String, CitationTarget> citable)`.

- [ ] **Step 1: Write the failing test**

`test/domain/ai_teacher/answer_parser_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/ai_teacher/answer_parser.dart';
import 'package:reading_good_code/domain/ai_teacher/grounding.dart';

const _citable = {
  'l.code': CitationTarget(id: 'l.code', title: 'Some code', lessonId: 'l'),
  'g.key': CitationTarget(id: 'g.key', title: 'Guide: Key', guideId: 'g'),
};

List<Object?> _shape(ParsedAnswer answer) => [
      for (final segment in answer.segments)
        switch (segment) {
          TextSegment(:final text) => ('text', text),
          CodeSegment(:final code, :final language) =>
            ('code', code, language),
          BeyondSegment(:final text) => ('beyond', text),
        },
    ];

void main() {
  test('keeps known citations in order, once, and removes every marker', () {
    final answer = parseAnswer(
      'It checks first [[l.code]]. See the key [[g.key]] and [[l.code]], '
      'not [[made.up]].',
      _citable,
    );
    expect(_shape(answer), [
      ('text', 'It checks first. See the key and, not.'),
    ]);
    expect(answer.citations.map((c) => c.id), ['l.code', 'g.key']);
  });

  test('splits paragraphs and puts Beyond this lesson in its own segment', () {
    final answer = parseAnswer(
      'First.\n\nBeyond this lesson: Rust does it too.\n\nLast.',
      _citable,
    );
    expect(_shape(answer), [
      ('text', 'First.'),
      ('beyond', 'Rust does it too.'),
      ('text', 'Last.'),
    ]);
  });

  test('reads fenced code, with or without a language', () {
    final answer = parseAnswer(
      'Look:\n```dart\nfinal x = 1;\n```\nand\n```\nplain\n```',
      _citable,
    );
    expect(_shape(answer), [
      ('text', 'Look:'),
      ('code', 'final x = 1;', 'dart'),
      ('text', 'and'),
      ('code', 'plain', null),
    ]);
  });

  test('an unclosed fence while streaming is code so far', () {
    final answer = parseAnswer('Look:\n```python\nprint(1)', _citable);
    expect(_shape(answer), [
      ('text', 'Look:'),
      ('code', 'print(1)', 'python'),
    ]);
  });

  test('hides a citation that is still arriving', () {
    final answer = parseAnswer('It checks first [[l.co', _citable);
    expect(_shape(answer), [('text', 'It checks first')]);
  });

  test('an empty reply has no segments', () {
    expect(parseAnswer('', _citable).segments, isEmpty);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/domain/ai_teacher/answer_parser_test.dart`
Expected: FAIL, `answer_parser.dart` doesn't exist.

- [ ] **Step 3: Write the parser**

`lib/domain/ai_teacher/answer_parser.dart`:

```dart
import 'grounding.dart';

const String beyondPrefix = 'Beyond this lesson:';

sealed class AnswerSegment {
  const AnswerSegment();
}

final class TextSegment extends AnswerSegment {
  const TextSegment(this.text);

  final String text;
}

final class CodeSegment extends AnswerSegment {
  const CodeSegment(this.code, {this.language});

  final String code;
  final String? language;
}

/// A paragraph the model marked as going beyond the lesson material.
final class BeyondSegment extends AnswerSegment {
  const BeyondSegment(this.text);

  final String text;
}

class ParsedAnswer {
  const ParsedAnswer({required this.segments, required this.citations});

  final List<AnswerSegment> segments;

  /// Known sections the answer cited, in first-cited order.
  final List<CitationTarget> citations;
}

// A fence runs to its closing ``` or, while a reply is still arriving, to
// the end of the text.
final RegExp _fence = RegExp(r'```([\w+#.-]*)[ \t]*\n([\s\S]*?)(?:```|$)');
final RegExp _citation = RegExp(r'\[\[([^\[\]\s]+)\]\]');
final RegExp _citationArriving = RegExp(r'\s*\[\[[^\]]*$');
final RegExp _spaceBeforePunctuation = RegExp(r'[ \t]+([.,;:!?])');
final RegExp _doubleSpaces = RegExp(r'[ \t]{2,}');
final RegExp _paragraphBreak = RegExp(r'\n\s*\n');

/// Splits a (possibly partial) reply into segments. Citation markers are
/// removed from the text; only ids in [citable] are kept as citations.
ParsedAnswer parseAnswer(String raw, Map<String, CitationTarget> citable) {
  final cited = <String>{};
  String clean(String text) => text
      .replaceAllMapped(_citation, (match) {
        final id = match[1]!;
        if (citable.containsKey(id)) cited.add(id);
        return '';
      })
      .replaceFirst(_citationArriving, '')
      .replaceAllMapped(_spaceBeforePunctuation, (match) => match[1]!)
      .replaceAll(_doubleSpaces, ' ');

  final segments = <AnswerSegment>[];
  var start = 0;
  for (final match in _fence.allMatches(raw)) {
    segments.addAll(_prose(clean(raw.substring(start, match.start))));
    final code = match[2]!.replaceFirst(RegExp(r'\n$'), '');
    if (code.trim().isNotEmpty) {
      final language = match[1]!;
      segments.add(
          CodeSegment(code, language: language.isEmpty ? null : language));
    }
    start = match.end;
  }
  segments.addAll(_prose(clean(raw.substring(start))));
  return ParsedAnswer(
    segments: List.unmodifiable(segments),
    citations: List.unmodifiable([for (final id in cited) citable[id]!]),
  );
}

Iterable<AnswerSegment> _prose(String text) sync* {
  for (final paragraph in text.split(_paragraphBreak)) {
    final trimmed = paragraph.trim();
    if (trimmed.isEmpty) continue;
    yield trimmed.startsWith(beyondPrefix)
        ? BeyondSegment(trimmed.substring(beyondPrefix.length).trim())
        : TextSegment(trimmed);
  }
}
```

- [ ] **Step 4: Run the tests and analyze**

Run: `dart format lib/domain/ai_teacher/answer_parser.dart test/domain/ai_teacher/answer_parser_test.dart && flutter test test/domain/ai_teacher && flutter analyze`
Expected: all pass; no issues.

- [ ] **Step 5: Commit**

```bash
git add lib/domain/ai_teacher/answer_parser.dart test/domain/ai_teacher/answer_parser_test.dart
git commit -m "feat: parse AI answers into text, code, beyond and checked citations"
```

---

### Task 8: AI teacher repository

**Files:**
- Create: `lib/data/repositories/ai_teacher/ai_teacher_repository.dart`, `lib/data/repositories/ai_teacher/ai_teacher_repository_local.dart`
- Test: `test/data/repositories/ai_teacher_repository_test.dart`

**Interfaces:**
- Consumes: `AiProviderRepository` (Task 5), `LibraryRepository` (existing: `getGuides(CodeLanguage)`), `ChatClientFactory` (Task 5), `buildGrounding`, `AskContext`, `Grounding` (Task 6).
- Produces:
  - `abstract class AiTeacherRepository { AiProvider? get activeProvider; Future<Grounding> ground(AskContext context); Stream<ReplyEvent> ask({required Grounding grounding, required List<ChatTurn> turns}); }`
  - `AiTeacherRepositoryLocal({required AiProviderRepository providers, required LibraryRepository library, required ChatClientFactory clients})`

- [ ] **Step 1: Write the failing test**

`test/data/repositories/ai_teacher_repository_test.dart`:

```dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reading_good_code/data/repositories/ai_provider/ai_provider_repository_local.dart';
import 'package:reading_good_code/data/repositories/ai_teacher/ai_teacher_repository_local.dart';
import 'package:reading_good_code/data/services/ai/ai_provider_service.dart';
import 'package:reading_good_code/data/services/ai/chat_client_factory.dart';
import 'package:reading_good_code/domain/ai_teacher/grounding.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../testing/fakes.dart';

const _ollama = AiProvider(
  id: 'p1',
  presetId: ProviderPresetId.ollama,
  name: 'Ollama',
  baseUrl: 'http://localhost:11434/v1',
  model: 'llama3.2',
);

const _question = [ChatTurn(ChatRole.user, 'Why?')];

Future<(AiTeacherRepositoryLocal, AiProviderRepositoryLocal, List<String>)>
    _repositories() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final systems = <String>[];
  final clients = ChatClientFactory(
    httpClient: MockClient.streaming((_, body) async {
      final json =
          jsonDecode(await body.bytesToString()) as Map<String, Object?>;
      final messages = json['messages']! as List<Object?>;
      systems.add(
          (messages.first! as Map<String, Object?>)['content']! as String);
      return http.StreamedResponse(
        Stream.value(utf8.encode('data: {"choices":[{"delta":'
            '{"content":"Yes [[sample.code]]"}}]}\n\n')),
        200,
        headers: {'content-type': 'text/event-stream'},
      );
    }),
  );
  final providers = AiProviderRepositoryLocal(
    service: AiProviderService(prefs),
    clients: clients,
  );
  final teacher = AiTeacherRepositoryLocal(
    providers: providers,
    library: FakeLibraryRepository(),
    clients: clients,
  );
  return (teacher, providers, systems);
}

final _context = AskContext(
  lesson: sampleLesson,
  section: sampleLesson.sections[1],
  help: sampleTeacherNotes.helpFor('sample.code'),
  language: CodeLanguage.dart,
);

Matcher _failedWith(Matcher error) =>
    isA<ReplyFailed>().having((e) => e.error, 'error', error);

void main() {
  test('grounds with the language reading key', () async {
    final (teacher, _, _) = await _repositories();
    final grounding = await teacher.ground(_context);
    expect(grounding.citable.containsKey('dart-sample-guide.key'), isTrue);
  });

  test('with no provider set up, the reply is NotSetUp', () async {
    final (teacher, _, _) = await _repositories();
    final grounding = await teacher.ground(_context);
    final events =
        await teacher.ask(grounding: grounding, turns: _question).toList();
    expect(events.single, _failedWith(isA<NotSetUp>()));
  });

  test('asks the active provider with the grounding as the system prompt',
      () async {
    final (teacher, providers, systems) = await _repositories();
    await providers.save(_ollama);
    final grounding = await teacher.ground(_context);
    final events =
        await teacher.ask(grounding: grounding, turns: _question).toList();
    expect(events.whereType<ReplyText>().single.text, 'Yes [[sample.code]]');
    expect(systems.single, grounding.system);
    expect(teacher.activeProvider?.id, 'p1');
  });

  test('a key-only provider with no key is KeyMissing', () async {
    final (teacher, providers, _) = await _repositories();
    await providers.save(const AiProvider(
      id: 'p2',
      presetId: ProviderPresetId.groq,
      name: 'Groq',
      baseUrl: 'https://api.groq.com/openai/v1',
      model: 'm',
    ));
    final grounding = await teacher.ground(_context);
    final events =
        await teacher.ask(grounding: grounding, turns: _question).toList();
    expect(events.single, _failedWith(isA<KeyMissing>()));
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/data/repositories/ai_teacher_repository_test.dart`
Expected: FAIL, missing files.

- [ ] **Step 3: Write the repository**

`lib/data/repositories/ai_teacher/ai_teacher_repository.dart`:

```dart
import '../../../domain/ai_teacher/grounding.dart';
import '../../../domain/models/ai_provider.dart';
import '../../../domain/models/chat.dart';

/// Answers a learner's own questions with the active AI provider.
abstract class AiTeacherRepository {
  /// Where questions go; null when no provider is set up.
  AiProvider? get activeProvider;

  /// The prompt and citable ids for questions about [context]'s section.
  Future<Grounding> ground(AskContext context);

  /// The answer to the last of [turns], as it arrives. Never throws: a
  /// problem ends the stream with one [ReplyFailed].
  Stream<ReplyEvent> ask({
    required Grounding grounding,
    required List<ChatTurn> turns,
  });
}
```

`lib/data/repositories/ai_teacher/ai_teacher_repository_local.dart`:

```dart
import '../../../domain/ai_teacher/grounding.dart';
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
```

- [ ] **Step 4: Run the tests and analyze**

Run: `dart format lib/data/repositories/ai_teacher test/data/repositories/ai_teacher_repository_test.dart && flutter test test/data test/architecture && flutter analyze`
Expected: all pass; no issues.

- [ ] **Step 5: Commit**

```bash
git add lib/data/repositories/ai_teacher test/data/repositories/ai_teacher_repository_test.dart
git commit -m "feat: AI teacher repository that grounds and asks the active provider"
```

---

### Task 9: GGUF files from Hugging Face

**Files:**
- Create: `lib/domain/models/gguf_file.dart`, `lib/data/services/ai/hugging_face_gguf_service.dart`, `lib/data/repositories/gguf/gguf_repository.dart`, `lib/data/repositories/gguf/gguf_repository_remote.dart`
- Test: `test/domain/models/gguf_file_test.dart`, `test/data/repositories/gguf_repository_test.dart`

**Interfaces:**
- Produces:
  - `typedef RepoFile = ({String path, int size});`
  - `class GgufFile { const GgufFile({required String path, required String quant, required int sizeBytes, int parts = 1}); bool get isRecommended; bool get isLarge; String get sizeLabel; }`
  - `List<GgufFile> ggufFilesFrom(List<RepoFile> files)`; `String quantOf(String path)`
  - `enum GgufRuntime { ollama, llamaCpp }`; `String ggufCommand(GgufRuntime runtime, String repo, String quant)`; `String ggufBaseUrl(GgufRuntime runtime)`; `String ggufModelName(GgufRuntime runtime, String repo, String quant)`; `final RegExp ggufRepoPattern`
  - Errors: `GgufRepoNotFound(String repo)`, `GgufNoFiles(String repo)`, `GgufUnreachable(String detail)` (all `implements Exception`)
  - `HuggingFaceGgufService(http.Client client)` with `Future<Result<List<RepoFile>>> listFiles(String repo)`
  - `abstract class GgufRepository { Future<Result<List<GgufFile>>> filesIn(String repo); }`; `GgufRepositoryRemote({required HuggingFaceGgufService service})`

- [ ] **Step 1: Write the failing tests**

`test/domain/models/gguf_file_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/gguf_file.dart';

const _gib = 1024 * 1024 * 1024;

void main() {
  test('reads quants from common file names', () {
    expect(quantOf('Llama-3.2-3B-Instruct-Q4_K_M.gguf'), 'Q4_K_M');
    expect(quantOf('sub/model.IQ3_XS.gguf'), 'IQ3_XS');
    expect(quantOf('model-f16.gguf'), 'F16');
    expect(quantOf('weird.gguf'), 'weird');
  });

  test('groups split files, skips projectors and other files, sorts by size',
      () {
    final files = ggufFilesFrom([
      (path: 'README.md', size: 10),
      (path: 'm-Q8_0-00001-of-00002.gguf', size: 5 * _gib),
      (path: 'm-Q8_0-00002-of-00002.gguf', size: 4 * _gib),
      (path: 'm-Q4_K_M.gguf', size: 2 * _gib),
      (path: 'mmproj-m-f16.gguf', size: 1 * _gib),
    ]);
    expect(
        files.map((f) => (f.quant, f.parts)), [('Q4_K_M', 1), ('Q8_0', 2)]);
    expect(files.last.sizeBytes, 9 * _gib);
    expect(files.first.isRecommended, isTrue);
    expect(files.last.isLarge, isTrue);
    expect(files.first.sizeLabel, '2.0 GB');
  });

  test('builds the runtime commands and connection details', () {
    const repo = 'bartowski/Llama-3.2-3B-Instruct-GGUF';
    expect(ggufCommand(GgufRuntime.ollama, repo, 'Q4_K_M'),
        'ollama pull hf.co/$repo:Q4_K_M');
    expect(ggufCommand(GgufRuntime.llamaCpp, repo, 'Q4_K_M'),
        'llama-server -hf $repo:Q4_K_M --port 8080');
    expect(ggufModelName(GgufRuntime.ollama, repo, 'Q4_K_M'),
        'hf.co/$repo:Q4_K_M');
    expect(ggufBaseUrl(GgufRuntime.ollama), 'http://localhost:11434/v1');
    expect(ggufBaseUrl(GgufRuntime.llamaCpp), 'http://localhost:8080/v1');
  });

  test('repo ids look like owner/name', () {
    expect(ggufRepoPattern.hasMatch('bartowski/Llama-3.2-3B-Instruct-GGUF'),
        isTrue);
    expect(ggufRepoPattern.hasMatch('no-slash'), isFalse);
    expect(ggufRepoPattern.hasMatch('a/b/c'), isFalse);
    expect(ggufRepoPattern.hasMatch('../x'), isFalse);
  });
}
```

`test/data/repositories/gguf_repository_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reading_good_code/data/repositories/gguf/gguf_repository_remote.dart';
import 'package:reading_good_code/data/services/ai/hugging_face_gguf_service.dart';
import 'package:reading_good_code/domain/models/gguf_file.dart';
import 'package:reading_good_code/utils/result.dart';

GgufRepositoryRemote _repository(MockClient mock) =>
    GgufRepositoryRemote(service: HuggingFaceGgufService(mock));

void main() {
  test('lists GGUF files using LFS sizes', () async {
    late Uri asked;
    final repository = _repository(MockClient((request) async {
      asked = request.url;
      return http.Response(
        '[{"type":"directory","path":"sub"},'
        '{"type":"file","path":"m-Q4_K_M.gguf","size":134,'
        '"lfs":{"size":2000}},'
        '{"type":"file","path":"README.md","size":5}]',
        200,
      );
    }));
    final result = await repository.filesIn('owner/model-GGUF');
    expect(asked.toString(),
        'https://huggingface.co/api/models/owner/model-GGUF/tree/main?recursive=true');
    final files = (result as Ok<List<GgufFile>>).value;
    expect(files.single.quant, 'Q4_K_M');
    expect(files.single.sizeBytes, 2000);
  });

  test('a bad repo id fails without a request', () async {
    var requests = 0;
    final repository = _repository(MockClient((_) async {
      requests++;
      return http.Response('[]', 200);
    }));
    final result = await repository.filesIn('not a repo');
    expect((result as Error<List<GgufFile>>).error, isA<GgufRepoNotFound>());
    expect(requests, 0);
  });

  test('a missing or gated repo is GgufRepoNotFound', () async {
    final repository =
        _repository(MockClient((_) async => http.Response('{}', 404)));
    final result = await repository.filesIn('owner/missing');
    expect((result as Error<List<GgufFile>>).error, isA<GgufRepoNotFound>());
  });

  test('a repo with no GGUF files is GgufNoFiles', () async {
    final repository = _repository(MockClient((_) async => http.Response(
        '[{"type":"file","path":"model.safetensors","size":9}]', 200)));
    final result = await repository.filesIn('owner/model');
    expect((result as Error<List<GgufFile>>).error, isA<GgufNoFiles>());
  });

  test('a network failure is GgufUnreachable', () async {
    final repository = _repository(
        MockClient((_) async => throw http.ClientException('offline')));
    final result = await repository.filesIn('owner/model');
    expect((result as Error<List<GgufFile>>).error, isA<GgufUnreachable>());
  });
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/domain/models/gguf_file_test.dart test/data/repositories/gguf_repository_test.dart`
Expected: FAIL, missing files.

- [ ] **Step 3: Write the domain model**

`lib/domain/models/gguf_file.dart`:

```dart
/// A file in a Hugging Face repo, as listed by its API.
typedef RepoFile = ({String path, int size});

const int _bytesPerGib = 1024 * 1024 * 1024;

/// One downloadable GGUF model: a single file, or the parts of a split one.
class GgufFile {
  const GgufFile({
    required this.path,
    required this.quant,
    required this.sizeBytes,
    this.parts = 1,
  });

  /// Files over this need a strong machine.
  static const int largeBytes = 8 * _bytesPerGib;

  final String path;

  /// The quantisation tag runtimes use, e.g. `Q4_K_M`.
  final String quant;
  final int sizeBytes;
  final int parts;

  /// A good first choice: small, and close to the full model's quality.
  bool get isRecommended => quant == 'Q4_K_M';

  bool get isLarge => sizeBytes > largeBytes;

  String get sizeLabel =>
      '${(sizeBytes / _bytesPerGib).toStringAsFixed(1)} GB';
}

final RegExp _splitPart =
    RegExp(r'-\d{5}-of-\d{5}\.gguf$', caseSensitive: false);
final RegExp _quantTag = RegExp(
  r'[-._]((?:IQ|Q)\d[A-Z0-9_]*|BF16|F16|F32)$',
  caseSensitive: false,
);

/// The GGUF models in [files], split parts grouped, vision projectors
/// (`mmproj`) skipped, smallest first.
List<GgufFile> ggufFilesFrom(List<RepoFile> files) {
  final groups = <String, List<RepoFile>>{};
  for (final file in files) {
    final lower = file.path.toLowerCase();
    if (!lower.endsWith('.gguf') || lower.contains('mmproj')) continue;
    final base = file.path.replaceFirst(_splitPart, '.gguf');
    groups[base] = [...?groups[base], file];
  }
  final models = [
    for (final MapEntry(key: base, value: parts) in groups.entries)
      GgufFile(
        path: base,
        quant: quantOf(base),
        sizeBytes: parts.fold(0, (total, part) => total + part.size),
        parts: parts.length,
      ),
  ]..sort((a, b) => a.sizeBytes.compareTo(b.sizeBytes));
  return List.unmodifiable(models);
}

/// The quant tag in a GGUF file name, upper-cased, or the bare name when
/// it has none.
String quantOf(String path) {
  final name = path
      .split('/')
      .last
      .replaceFirst(RegExp(r'\.gguf$', caseSensitive: false), '');
  final match = _quantTag.firstMatch(name);
  return match == null ? name : match[1]!.toUpperCase();
}

/// Hugging Face repo ids: `owner/name`. Each part starts with a letter,
/// digit, `_` or `-`, so `..` can't sneak in.
final RegExp ggufRepoPattern = RegExp(r'^[\w-][\w.-]*/[\w-][\w.-]*$');

/// The local programs that can serve a GGUF file.
enum GgufRuntime { ollama, llamaCpp }

String ggufCommand(GgufRuntime runtime, String repo, String quant) =>
    switch (runtime) {
      GgufRuntime.ollama => 'ollama pull hf.co/$repo:$quant',
      GgufRuntime.llamaCpp => 'llama-server -hf $repo:$quant --port 8080',
    };

String ggufBaseUrl(GgufRuntime runtime) => switch (runtime) {
      GgufRuntime.ollama => 'http://localhost:11434/v1',
      GgufRuntime.llamaCpp => 'http://localhost:8080/v1',
    };

/// The model name to request. llama-server serves one model and ignores
/// the name, so any label works there.
String ggufModelName(GgufRuntime runtime, String repo, String quant) =>
    switch (runtime) {
      GgufRuntime.ollama => 'hf.co/$repo:$quant',
      GgufRuntime.llamaCpp => '$repo:$quant',
    };

class GgufRepoNotFound implements Exception {
  const GgufRepoNotFound(this.repo);

  final String repo;

  @override
  String toString() => 'No Hugging Face repo "$repo"';
}

class GgufNoFiles implements Exception {
  const GgufNoFiles(this.repo);

  final String repo;

  @override
  String toString() => 'No GGUF files in "$repo"';
}

class GgufUnreachable implements Exception {
  const GgufUnreachable(this.detail);

  final String detail;

  @override
  String toString() => "Couldn't reach Hugging Face: $detail";
}
```

- [ ] **Step 4: Write the service and repository**

`lib/data/services/ai/hugging_face_gguf_service.dart`:

```dart
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../domain/models/gguf_file.dart';
import '../../../utils/result.dart';

const Duration _timeout = Duration(seconds: 20);

/// Reads a repo's file list from the public Hugging Face API.
class HuggingFaceGgufService {
  HuggingFaceGgufService(this._client);

  final http.Client _client;

  Future<Result<List<RepoFile>>> listFiles(String repo) async {
    final uri = Uri.https(
      'huggingface.co',
      '/api/models/$repo/tree/main',
      {'recursive': 'true'},
    );
    try {
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode == 401 || response.statusCode == 404) {
        return Result.error(GgufRepoNotFound(repo));
      }
      if (response.statusCode != 200) {
        return Result.error(GgufUnreachable('HTTP ${response.statusCode}'));
      }
      final json = jsonDecode(response.body);
      if (json is! List<Object?>) {
        return const Result.error(GgufUnreachable('an unexpected reply'));
      }
      return Result.ok(List.unmodifiable([
        for (final entry in json)
          if (entry case {'type': 'file', 'path': final String path})
            (path: path, size: _size(entry)),
      ]));
    } on TimeoutException {
      return const Result.error(GgufUnreachable('timed out'));
    } on http.ClientException catch (error) {
      return Result.error(GgufUnreachable(error.message));
    } on FormatException {
      return const Result.error(GgufUnreachable('an unexpected reply'));
    }
  }

  /// Large files are stored with LFS; their real size is under `lfs`.
  static int _size(Map<Object?, Object?> entry) => switch (entry) {
        {'lfs': {'size': final int size}} => size,
        {'size': final int size} => size,
        _ => 0,
      };
}
```

`lib/data/repositories/gguf/gguf_repository.dart`:

```dart
import '../../../domain/models/gguf_file.dart';
import '../../../utils/result.dart';

/// GGUF models available in a Hugging Face repo.
abstract class GgufRepository {
  /// The repo's GGUF files, smallest first. Errors: [GgufRepoNotFound]
  /// (bad id, missing or gated repo), [GgufNoFiles], [GgufUnreachable].
  Future<Result<List<GgufFile>>> filesIn(String repo);
}
```

`lib/data/repositories/gguf/gguf_repository_remote.dart`:

```dart
import '../../../domain/models/gguf_file.dart';
import '../../../utils/result.dart';
import '../../services/ai/hugging_face_gguf_service.dart';
import 'gguf_repository.dart';

class GgufRepositoryRemote implements GgufRepository {
  GgufRepositoryRemote({required HuggingFaceGgufService service})
      : _service = service;

  final HuggingFaceGgufService _service;

  @override
  Future<Result<List<GgufFile>>> filesIn(String repo) async {
    final id = repo.trim();
    if (!ggufRepoPattern.hasMatch(id)) {
      return Result.error(GgufRepoNotFound(id));
    }
    final listed = await _service.listFiles(id);
    if (listed case Error(:final error)) return Result.error(error);
    final files = ggufFilesFrom((listed as Ok<List<RepoFile>>).value);
    return files.isEmpty ? Result.error(GgufNoFiles(id)) : Result.ok(files);
  }
}
```

- [ ] **Step 5: Run the tests and analyze**

Run: `dart format lib/domain/models/gguf_file.dart lib/data test/domain/models test/data && flutter test test/domain/models/gguf_file_test.dart test/data/repositories/gguf_repository_test.dart && flutter analyze`
Expected: all pass; no issues.

- [ ] **Step 6: Commit**

```bash
git add lib/domain/models/gguf_file.dart lib/data/services/ai/hugging_face_gguf_service.dart lib/data/repositories/gguf test/domain/models/gguf_file_test.dart test/data/repositories/gguf_repository_test.dart
git commit -m "feat: list GGUF models in a Hugging Face repo"
```

---

### Task 10: Wiring, fakes and error text

**Files:**
- Modify: `lib/config/dependencies.dart`, `test/testing/fakes.dart`, `test/testing/app.dart`
- Create: `lib/ui/core/ui/ai_error_text.dart`, `test/ui/core/ai_error_text_test.dart`

**Interfaces:**
- Consumes: Tasks 5, 8, 9.
- Produces:
  - Providers for `ChatClientFactory`, `AiProviderService`, `HuggingFaceGgufService`, `AiProviderRepository`, `AiTeacherRepository`, `GgufRepository`.
  - Fakes: `sampleProvider` (an Ollama `AiProvider`, id `p1`), `FakeAiProviderRepository`, `FakeAiTeacherRepository`, `FakeGgufRepository`, `sampleGgufFiles`.
  - `testApp(..., FakeAiProviderRepository? aiProviders, FakeAiTeacherRepository? aiTeacher, FakeGgufRepository? gguf)`.
  - `String aiErrorText(AiError error, AiProvider? provider)`.

- [ ] **Step 1: Write the failing test**

`test/ui/core/ai_error_text_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/ui/core/ui/ai_error_text.dart';

import '../../testing/fakes.dart';

void main() {
  test('names the provider and says what to do', () {
    expect(aiErrorText(const KeyRejected(), sampleProvider),
        'Ollama rejected the key. Check it in Settings.');
    expect(
      aiErrorText(const RateLimited(retryAfter: Duration(seconds: 30)),
          sampleProvider),
      contains('30 seconds'),
    );
  });

  test('a local server that cannot be reached gets its setup tip', () {
    final text = aiErrorText(const Unreachable(isLocal: true), sampleProvider);
    expect(text, contains("Can't reach Ollama"));
    expect(text, contains('OLLAMA_ORIGINS'));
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
      BadResponse('x'),
    ]) {
      expect(aiErrorText(error, null), isNotEmpty);
    }
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/ui/core/ai_error_text_test.dart`
Expected: FAIL, missing `ai_error_text.dart` and `sampleProvider`.

- [ ] **Step 3: Write the error text**

`lib/ui/core/ui/ai_error_text.dart`:

```dart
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
    TimedOut() =>
      'The model took too long to answer. Try again, or try a smaller model.',
    BadResponse() => '$name sent a reply the app could not read.',
  };
}
```

- [ ] **Step 4: Add the fakes**

Add to the imports at the top of `test/testing/fakes.dart`:

```dart
import 'dart:async';

import 'package:reading_good_code/data/repositories/ai_provider/ai_provider_repository.dart';
import 'package:reading_good_code/data/repositories/ai_teacher/ai_teacher_repository.dart';
import 'package:reading_good_code/data/repositories/gguf/gguf_repository.dart';
import 'package:reading_good_code/domain/ai_teacher/grounding.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/domain/models/gguf_file.dart';
```

Append to the end of `test/testing/fakes.dart`:

```dart
const sampleProvider = AiProvider(
  id: 'p1',
  presetId: ProviderPresetId.ollama,
  name: 'Ollama',
  baseUrl: 'http://localhost:11434/v1',
  model: 'llama3.2',
);

/// In-memory providers. Set [testResult] and [modelsResult] to script
/// Test connection and Fetch models.
class FakeAiProviderRepository implements AiProviderRepository {
  FakeAiProviderRepository({
    List<AiProvider> providers = const [],
    String? activeId,
    Map<String, String> keys = const {},
  })  : _providers = providers,
        _activeId = activeId ?? providers.firstOrNull?.id,
        _keys = keys;

  List<AiProvider> _providers;
  String? _activeId;
  Map<String, String> _keys;
  int _nextId = 100;

  Result<void> testResult = const Result.ok(null);
  Result<List<String>> modelsResult = const Result.ok(['model-a', 'model-b']);

  /// The key each Test connection or Fetch models call was given.
  final List<String?> keysUsed = [];

  @override
  List<AiProvider> get providers => _providers;

  @override
  AiProvider? get active =>
      _providers.where((p) => p.id == _activeId).firstOrNull;

  @override
  bool hasKey(String providerId) => _keys.containsKey(providerId);

  @override
  String? keyFor(String providerId) => _keys[providerId];

  @override
  String newId() => 'p${_nextId++}';

  @override
  Future<Result<void>> save(AiProvider provider, {String? key}) async {
    final exists = _providers.any((p) => p.id == provider.id);
    _providers = exists
        ? [for (final p in _providers) p.id == provider.id ? provider : p]
        : [..._providers, provider];
    if (key != null && key.isNotEmpty) _keys = {..._keys, provider.id: key};
    _activeId ??= provider.id;
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> remove(String providerId) async {
    _providers = [
      for (final p in _providers)
        if (p.id != providerId) p,
    ];
    await forgetKey(providerId);
    if (_activeId == providerId) _activeId = _providers.firstOrNull?.id;
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> setActive(String providerId) async {
    _activeId = providerId;
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> forgetKey(String providerId) async {
    _keys = {
      for (final entry in _keys.entries)
        if (entry.key != providerId) entry.key: entry.value,
    };
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> testConnection(AiProvider provider,
      {String? key}) async {
    keysUsed.add(key);
    return testResult;
  }

  @override
  Future<Result<List<String>>> listModels(AiProvider provider,
      {String? key}) async {
    keysUsed.add(key);
    return modelsResult;
  }
}

/// Answers every question with [reply]. With [holdReply], each reply comes
/// from a fresh [held] controller instead, so a test can add events or
/// leave the reply open.
class FakeAiTeacherRepository implements AiTeacherRepository {
  FakeAiTeacherRepository({
    this.provider = sampleProvider,
    this.reply = const [
      ReplyText('Check for it first '),
      ReplyText('[[sample.code]].'),
    ],
  });

  AiProvider? provider;
  List<ReplyEvent> reply;
  bool holdReply = false;
  StreamController<ReplyEvent>? held;

  /// The turns sent with each question.
  final List<List<ChatTurn>> asked = [];

  @override
  AiProvider? get activeProvider => provider;

  @override
  Future<Grounding> ground(AskContext context) async =>
      buildGrounding(context);

  @override
  Stream<ReplyEvent> ask({
    required Grounding grounding,
    required List<ChatTurn> turns,
  }) {
    asked.add(turns);
    if (!holdReply) return Stream.fromIterable(reply);
    final controller = StreamController<ReplyEvent>();
    held = controller;
    return controller.stream;
  }
}

const sampleGgufFiles = [
  GgufFile(path: 'm-Q4_K_M.gguf', quant: 'Q4_K_M', sizeBytes: 2000000000),
  GgufFile(path: 'm-Q8_0.gguf', quant: 'Q8_0', sizeBytes: 9000000000),
];

class FakeGgufRepository implements GgufRepository {
  Result<List<GgufFile>> result = const Result.ok(sampleGgufFiles);
  final List<String> asked = [];

  @override
  Future<Result<List<GgufFile>>> filesIn(String repo) async {
    asked.add(repo);
    return result;
  }
}
```

In `test/testing/app.dart`, import the three repository interfaces and add three parameters to `testApp`:

```dart
  FakeAiProviderRepository? aiProviders,
  FakeAiTeacherRepository? aiTeacher,
  FakeGgufRepository? gguf,
```

and three providers before `...appViewModels`:

```dart
        Provider<AiProviderRepository>.value(
            value: aiProviders ?? FakeAiProviderRepository()),
        Provider<AiTeacherRepository>.value(
            value: aiTeacher ?? FakeAiTeacherRepository()),
        Provider<GgufRepository>.value(value: gguf ?? FakeGgufRepository()),
```

- [ ] **Step 5: Wire the real app**

In `lib/config/dependencies.dart`, add after the existing `Provider(create: (_) => SessionService(preferences)),`:

```dart
      Provider(create: (_) => ChatClientFactory()),
      Provider(create: (_) => AiProviderService(preferences)),
      Provider(create: (_) => HuggingFaceGgufService(createHttpClient())),
```

and after the `TeacherRepository` provider:

```dart
      Provider<AiProviderRepository>(
        create: (context) => AiProviderRepositoryLocal(
          service: context.read(),
          clients: context.read(),
        ),
      ),
      Provider<AiTeacherRepository>(
        create: (context) => AiTeacherRepositoryLocal(
          providers: context.read(),
          library: context.read(),
          clients: context.read(),
        ),
      ),
      Provider<GgufRepository>(
        create: (context) => GgufRepositoryRemote(service: context.read()),
      ),
```

with imports for `ai_provider_repository.dart`, `ai_provider_repository_local.dart`, `ai_teacher_repository.dart`, `ai_teacher_repository_local.dart`, `gguf_repository.dart`, `gguf_repository_remote.dart`, `ai_provider_service.dart`, `chat_client_factory.dart`, `hugging_face_gguf_service.dart` and `http_client.dart`.

- [ ] **Step 6: Run the whole suite and analyze**

Run: `dart format lib/config lib/ui/core/ui/ai_error_text.dart test/testing test/ui/core/ai_error_text_test.dart && flutter test && flutter analyze`
Expected: all tests pass (the existing 451 plus the new ones); no issues.

- [ ] **Step 7: Commit**

```bash
git add lib/config/dependencies.dart lib/ui/core/ui/ai_error_text.dart test/testing test/ui/core/ai_error_text_test.dart
git commit -m "feat: wire the AI teacher repositories, fakes and error text"
```

---

### Task 11: Ask view model

**Files:**
- Create: `lib/ui/teacher/view_models/ask_viewmodel.dart`
- Test: `test/ui/teacher/ask_viewmodel_test.dart`

**Interfaces:**
- Consumes: `AiTeacherRepository` (Task 8), `AskContext`, `Grounding` (Task 6), `parseAnswer`, `ParsedAnswer` (Task 7), fakes (Task 10).
- Produces:
  - `class ChatExchange { const ChatExchange({required String question, String answer = '', AiError? error, bool finished = false, bool stopped = false}); ChatExchange copyWith({String? answer, AiError? error, bool? finished, bool? stopped}); }`
  - `class AskViewModel extends ChangeNotifier`: `AskViewModel({required AiTeacherRepository repository, required AskContext context})`, `static const int maxQuestions = 10`, `AiProvider? get provider`, `bool get isSetUp`, `List<ChatExchange> get exchanges`, `bool get isAnswering`, `bool get isFull`, `bool get canAsk`, `ParsedAnswer parsed(ChatExchange exchange)`, `Future<void> ask(String question)`, `void stop()`, `void startOver()`.

- [ ] **Step 1: Write the failing test**

`test/ui/teacher/ask_viewmodel_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/ai_teacher/grounding.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/ui/teacher/view_models/ask_viewmodel.dart';

import '../../testing/fakes.dart';

final _context = AskContext(
  lesson: sampleLesson,
  section: sampleLesson.sections[1],
  help: sampleTeacherNotes.helpFor('sample.code'),
);

AskViewModel _viewModel(FakeAiTeacherRepository repository) {
  final viewModel = AskViewModel(repository: repository, context: _context);
  addTearDown(viewModel.dispose);
  return viewModel;
}

void main() {
  test('answers a question and parses its citations', () async {
    final viewModel = _viewModel(FakeAiTeacherRepository());
    await viewModel.ask('  Why check first?  ');
    await pumpEventQueue();

    final exchange = viewModel.exchanges.single;
    expect(exchange.question, 'Why check first?');
    expect(exchange.answer, 'Check for it first [[sample.code]].');
    expect(exchange.finished, isTrue);
    expect(viewModel.isAnswering, isFalse);
    expect(viewModel.parsed(exchange).citations.single.id, 'sample.code');
  });

  test('sends earlier questions and answers with the next one', () async {
    final repository = FakeAiTeacherRepository();
    final viewModel = _viewModel(repository);
    await viewModel.ask('One');
    await pumpEventQueue();
    await viewModel.ask('Two');
    await pumpEventQueue();

    expect(repository.asked.last.map((t) => (t.role, t.text)), [
      (ChatRole.user, 'One'),
      (ChatRole.assistant, 'Check for it first [[sample.code]].'),
      (ChatRole.user, 'Two'),
    ]);
  });

  test('a failed reply keeps its error and is left out of the history',
      () async {
    final repository = FakeAiTeacherRepository(
        reply: const [ReplyFailed(KeyRejected())]);
    final viewModel = _viewModel(repository);
    await viewModel.ask('One');
    await pumpEventQueue();
    expect(viewModel.exchanges.single.error, isA<KeyRejected>());

    repository.reply = const [ReplyText('ok')];
    await viewModel.ask('Two');
    await pumpEventQueue();
    expect(repository.asked.last.map((t) => t.text), ['Two']);
  });

  test('Stop keeps the partial answer and ends answering', () async {
    final repository = FakeAiTeacherRepository()..holdReply = true;
    final viewModel = _viewModel(repository);
    await viewModel.ask('One');
    repository.held!.add(const ReplyText('Half'));
    await pumpEventQueue();
    expect(viewModel.isAnswering, isTrue);

    viewModel.stop();
    expect(viewModel.isAnswering, isFalse);
    expect(viewModel.exchanges.single.answer, 'Half');
    expect(viewModel.exchanges.single.stopped, isTrue);
  });

  test('ignores blank questions and questions while answering', () async {
    final repository = FakeAiTeacherRepository()..holdReply = true;
    final viewModel = _viewModel(repository);
    await viewModel.ask('   ');
    expect(viewModel.exchanges, isEmpty);
    await viewModel.ask('One');
    await viewModel.ask('Two');
    expect(viewModel.exchanges, hasLength(1));
  });

  test('is full after ten questions; Start over clears it', () async {
    final viewModel = _viewModel(FakeAiTeacherRepository());
    for (var i = 0; i < AskViewModel.maxQuestions; i++) {
      await viewModel.ask('Q$i');
      await pumpEventQueue();
    }
    expect(viewModel.isFull, isTrue);
    expect(viewModel.canAsk, isFalse);
    viewModel.startOver();
    expect(viewModel.exchanges, isEmpty);
    expect(viewModel.canAsk, isTrue);
  });

  test('is not set up without an active provider', () {
    final viewModel = _viewModel(FakeAiTeacherRepository(provider: null));
    expect(viewModel.isSetUp, isFalse);
    expect(viewModel.canAsk, isFalse);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/ui/teacher/ask_viewmodel_test.dart`
Expected: FAIL, missing `ask_viewmodel.dart`.

- [ ] **Step 3: Write the view model**

`lib/ui/teacher/view_models/ask_viewmodel.dart`:

```dart
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/ai_teacher/ai_teacher_repository.dart';
import '../../../domain/ai_teacher/answer_parser.dart';
import '../../../domain/ai_teacher/grounding.dart';
import '../../../domain/models/ai_provider.dart';
import '../../../domain/models/chat.dart';

/// One question and the answer so far.
class ChatExchange {
  const ChatExchange({
    required this.question,
    this.answer = '',
    this.error,
    this.finished = false,
    this.stopped = false,
  });

  final String question;

  /// The raw reply text so far, citation markers included.
  final String answer;
  final AiError? error;
  final bool finished;

  /// The learner pressed Stop.
  final bool stopped;

  ChatExchange copyWith({
    String? answer,
    AiError? error,
    bool? finished,
    bool? stopped,
  }) =>
      ChatExchange(
        question: question,
        answer: answer ?? this.answer,
        error: error ?? this.error,
        finished: finished ?? this.finished,
        stopped: stopped ?? this.stopped,
      );
}

/// The learner's own questions about one section, for as long as the
/// Ask the teacher sheet is open.
class AskViewModel extends ChangeNotifier {
  AskViewModel({
    required AiTeacherRepository repository,
    required AskContext context,
  })  : _repository = repository,
        _context = context;

  static const int maxQuestions = 10;

  final AiTeacherRepository _repository;
  final AskContext _context;

  Grounding? _grounding;
  List<ChatExchange> _exchanges = const [];
  StreamSubscription<ReplyEvent>? _reply;
  bool _answering = false;
  bool _disposed = false;

  AiProvider? get provider => _repository.activeProvider;

  bool get isSetUp => provider != null;

  List<ChatExchange> get exchanges => _exchanges;

  bool get isAnswering => _answering;

  bool get isFull => _exchanges.length >= maxQuestions;

  bool get canAsk => isSetUp && !isAnswering && !isFull;

  ParsedAnswer parsed(ChatExchange exchange) =>
      parseAnswer(exchange.answer, _grounding?.citable ?? const {});

  Future<void> ask(String question) async {
    final text = question.trim();
    if (text.isEmpty || !canAsk) return;
    final turns = [..._history(), ChatTurn(ChatRole.user, text)];
    _exchanges =
        List.unmodifiable([..._exchanges, ChatExchange(question: text)]);
    _answering = true;
    notifyListeners();
    final grounding = _grounding ??= await _repository.ground(_context);
    if (_disposed || !_answering) return;
    _reply = _repository.ask(grounding: grounding, turns: turns).listen(
          _onEvent,
          onDone: _finish,
          onError: (Object error) =>
              _fail(BadResponse('an unexpected error: $error')),
        );
  }

  /// Earlier questions with complete answers, oldest first.
  List<ChatTurn> _history() => [
        for (final exchange in _exchanges)
          if (exchange.error == null &&
              !exchange.stopped &&
              exchange.answer.isNotEmpty) ...[
            ChatTurn(ChatRole.user, exchange.question),
            ChatTurn(ChatRole.assistant, exchange.answer),
          ],
      ];

  void _onEvent(ReplyEvent event) {
    switch (event) {
      case ReplyText(:final text):
        _updateLast((e) => e.copyWith(answer: e.answer + text));
      case ReplyFailed(:final error):
        _fail(error);
    }
  }

  void _fail(AiError error) {
    _updateLast((e) => e.copyWith(error: error));
    _finish();
  }

  void _finish() {
    if (!_answering) return;
    _reply?.cancel();
    _reply = null;
    _answering = false;
    _updateLast((e) => e.copyWith(finished: true));
  }

  void stop() {
    if (!_answering) return;
    _reply?.cancel();
    _reply = null;
    _answering = false;
    _updateLast((e) => e.copyWith(finished: true, stopped: true));
  }

  void startOver() {
    stop();
    _exchanges = const [];
    notifyListeners();
  }

  void _updateLast(ChatExchange Function(ChatExchange last) change) {
    if (_exchanges.isEmpty || _disposed) return;
    _exchanges = List.unmodifiable([
      ..._exchanges.take(_exchanges.length - 1),
      change(_exchanges.last),
    ]);
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _reply?.cancel();
    super.dispose();
  }
}
```

- [ ] **Step 4: Run the tests and analyze**

Run: `dart format lib/ui/teacher/view_models/ask_viewmodel.dart test/ui/teacher/ask_viewmodel_test.dart && flutter test test/ui/teacher/ask_viewmodel_test.dart test/architecture && flutter analyze`
Expected: all pass; no issues.

- [ ] **Step 5: Commit**

```bash
git add lib/ui/teacher/view_models/ask_viewmodel.dart test/ui/teacher/ask_viewmodel_test.dart
git commit -m "feat: ask view model with streaming, stop and a ten-question chat"
```

---

### Task 12: The chat in the Ask the teacher sheet

**Files:**
- Create: `lib/ui/teacher/widgets/ask_panel.dart`
- Modify: `lib/ui/teacher/widgets/help_sheet.dart`, `lib/ui/lesson/view_models/lesson_viewmodel.dart`, `lib/ui/lesson/widgets/lesson_screen.dart`, `lib/routing/router.dart`
- Test: `test/ui/teacher/ask_panel_test.dart`, `test/ui/ai_teacher_flow_test.dart`

**Interfaces:**
- Consumes: `AskViewModel`, `ChatExchange` (Task 11); `AnswerSegment` types, `ParsedAnswer`, `CitationTarget` (Tasks 6, 7); `aiErrorText` (Task 10); `codeFontFamily` (`lib/ui/core/themes/app_theme.dart`); `Routes.lesson`, `Routes.newJump`, `Routes.guide`, `Routes.settings`.
- Produces:
  - `AskPanel({required AskViewModel viewModel, required ValueChanged<CitationTarget> onCite, required VoidCallback onOpenSettings})`
  - `showHelpSheet(context, {required Section section, required SectionHelp help, AskViewModel Function()? createAsk})`; `AskTeacherButton(..., createAsk)`; `HelpSheet(..., createAsk)`
  - `LessonViewModel(..., AiTeacherRepository? aiTeacherRepository)` and `AskViewModel Function()? askFor(Section section)`
  - Widget keys: `ask-panel`, `ask-setup`, `ask-provider`, `ask-input`, `ask-send`, `ask-stop`, `ask-start-over`, `ask-error`, `ask-beyond`, `ask-disclaimer`, `cite-<sectionId>`, `ask-exchange-<index>`.

- [ ] **Step 1: Write the failing widget test**

`test/ui/teacher/ask_panel_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/ai_teacher/grounding.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/ui/teacher/view_models/ask_viewmodel.dart';
import 'package:reading_good_code/ui/teacher/widgets/ask_panel.dart';

import '../../testing/fakes.dart';

Future<(List<CitationTarget>, List<String>)> _pump(
  WidgetTester tester,
  FakeAiTeacherRepository repository,
) async {
  final viewModel = AskViewModel(
    repository: repository,
    context: AskContext(
      lesson: sampleLesson,
      section: sampleLesson.sections[1],
      help: sampleTeacherNotes.helpFor('sample.code'),
    ),
  );
  addTearDown(viewModel.dispose);
  final cited = <CitationTarget>[];
  final opened = <String>[];
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: AskPanel(
          viewModel: viewModel,
          onCite: cited.add,
          onOpenSettings: () => opened.add('settings'),
        ),
      ),
    ),
  ));
  return (cited, opened);
}

Future<void> _ask(WidgetTester tester, String question) async {
  await tester.enterText(find.byKey(const ValueKey('ask-input')), question);
  await tester.tap(find.byKey(const ValueKey('ask-send')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the answer, a citation chip and the disclaimer',
      (tester) async {
    final (cited, _) = await _pump(tester, FakeAiTeacherRepository());
    expect(find.byKey(const ValueKey('ask-provider')), findsOneWidget);

    await _ask(tester, 'Why check first?');

    expect(find.text('Why check first?'), findsOneWidget);
    expect(find.text('Check for it first.'), findsOneWidget);
    expect(find.byKey(const ValueKey('ask-disclaimer')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cite-sample.code')));
    expect(cited.single.id, 'sample.code');
  });

  testWidgets('a Beyond paragraph gets its own labelled box', (tester) async {
    await _pump(
      tester,
      FakeAiTeacherRepository(reply: const [
        ReplyText('Yes.\n\nBeyond this lesson: Kotlin has this too.'),
      ]),
    );
    await _ask(tester, 'Others?');
    expect(find.byKey(const ValueKey('ask-beyond')), findsOneWidget);
    expect(find.text('Kotlin has this too.'), findsOneWidget);
  });

  testWidgets('an error shows in words', (tester) async {
    await _pump(
      tester,
      FakeAiTeacherRepository(reply: const [ReplyFailed(KeyRejected())]),
    );
    await _ask(tester, 'Why?');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('ask-error')),
        matching: find.textContaining('rejected the key'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Stop appears while answering and ends the answer',
      (tester) async {
    final repository = FakeAiTeacherRepository()..holdReply = true;
    await _pump(tester, repository);
    await tester.enterText(find.byKey(const ValueKey('ask-input')), 'Why?');
    await tester.tap(find.byKey(const ValueKey('ask-send')));
    await tester.pump();
    await tester.pump();
    repository.held!.add(const ReplyText('Half'));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('ask-stop')));
    await tester.pump();
    expect(find.byKey(const ValueKey('ask-send')), findsOneWidget);
    expect(find.text('Half'), findsOneWidget);
    expect(find.text('(Stopped)'), findsOneWidget);
  });

  testWidgets('without a provider it offers Settings instead', (tester) async {
    final (_, opened) =
        await _pump(tester, FakeAiTeacherRepository(provider: null));
    expect(find.byKey(const ValueKey('ask-input')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('ask-setup')));
    expect(opened, ['settings']);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/ui/teacher/ask_panel_test.dart`
Expected: FAIL, missing `ask_panel.dart`.

- [ ] **Step 3: Write the panel**

`lib/ui/teacher/widgets/ask_panel.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../domain/ai_teacher/answer_parser.dart';
import '../../../domain/ai_teacher/grounding.dart';
import '../../../domain/models/ai_provider.dart';
import '../../core/themes/app_theme.dart';
import '../../core/ui/ai_error_text.dart';
import '../view_models/ask_viewmodel.dart';

const String _disclaimer =
    'AI answer. It can be wrong; the lesson is the source of truth.';

/// "Ask your own question": a short chat with the learner's AI provider,
/// under the offline notes in the Ask the teacher sheet.
class AskPanel extends StatefulWidget {
  const AskPanel({
    required this.viewModel,
    required this.onCite,
    required this.onOpenSettings,
    super.key,
  });

  final AskViewModel viewModel;
  final ValueChanged<CitationTarget> onCite;
  final VoidCallback onOpenSettings;

  @override
  State<AskPanel> createState() => _AskPanelState();
}

class _AskPanelState extends State<AskPanel> {
  final TextEditingController _question = TextEditingController();

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  void _send() {
    final text = _question.text;
    if (text.trim().isEmpty) return;
    _question.clear();
    widget.viewModel.ask(text);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final viewModel = widget.viewModel;
          final provider = viewModel.provider;
          final textTheme = Theme.of(context).textTheme;
          return Column(
            key: const ValueKey('ask-panel'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Ask your own question', style: textTheme.titleMedium),
              const SizedBox(height: 4),
              if (provider == null)
                _SetUpCard(onOpenSettings: widget.onOpenSettings)
              else ...[
                Text(
                  'Answers from ${provider.name} (${provider.model})',
                  key: const ValueKey('ask-provider'),
                  style: textTheme.bodySmall,
                ),
                for (final (index, exchange) in viewModel.exchanges.indexed)
                  _ExchangeView(
                    key: ValueKey('ask-exchange-$index'),
                    exchange: exchange,
                    answer: viewModel.parsed(exchange),
                    provider: provider,
                    onCite: widget.onCite,
                  ),
                const SizedBox(height: 8),
                if (viewModel.isFull)
                  _FullRow(onStartOver: viewModel.startOver)
                else
                  _InputRow(
                    controller: _question,
                    isAnswering: viewModel.isAnswering,
                    onSend: _send,
                    onStop: viewModel.stop,
                  ),
              ],
            ],
          );
        },
      );
}

class _SetUpCard extends StatelessWidget {
  const _SetUpCard({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Set up an AI teacher in Settings to ask your own questions. '
                'It can use a free or local model.',
              ),
              const SizedBox(height: 8),
              FilledButton.tonal(
                key: const ValueKey('ask-setup'),
                onPressed: onOpenSettings,
                child: const Text('Open Settings'),
              ),
            ],
          ),
        ),
      );
}

class _InputRow extends StatelessWidget {
  const _InputRow({
    required this.controller,
    required this.isAnswering,
    required this.onSend,
    required this.onStop,
  });

  final TextEditingController controller;
  final bool isAnswering;
  final VoidCallback onSend;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: TextField(
              key: const ValueKey('ask-input'),
              controller: controller,
              enabled: !isAnswering,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: const InputDecoration(
                hintText: 'Type a question about this section',
              ),
            ),
          ),
          if (isAnswering)
            IconButton(
              key: const ValueKey('ask-stop'),
              tooltip: 'Stop',
              onPressed: onStop,
              icon: const Icon(Icons.stop_circle_outlined),
            )
          else
            IconButton(
              key: const ValueKey('ask-send'),
              tooltip: 'Send',
              onPressed: onSend,
              icon: const Icon(Icons.send),
            ),
        ],
      );
}

class _FullRow extends StatelessWidget {
  const _FullRow({required this.onStartOver});

  final VoidCallback onStartOver;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          const Expanded(child: Text('This chat is full.')),
          TextButton(
            key: const ValueKey('ask-start-over'),
            onPressed: onStartOver,
            child: const Text('Start over'),
          ),
        ],
      );
}

class _ExchangeView extends StatelessWidget {
  const _ExchangeView({
    required this.exchange,
    required this.answer,
    required this.provider,
    required this.onCite,
    super.key,
  });

  final ChatExchange exchange;
  final ParsedAnswer answer;
  final AiProvider provider;
  final ValueChanged<CitationTarget> onCite;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final error = exchange.error;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                exchange.question,
                style: TextStyle(color: scheme.onPrimaryContainer),
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final segment in answer.segments)
            _SegmentView(segment: segment),
          if (!exchange.finished && exchange.answer.isEmpty)
            const Text('Thinking…'),
          if (exchange.stopped) const Text('(Stopped)'),
          if (error != null)
            Text(
              aiErrorText(error, provider),
              key: const ValueKey('ask-error'),
              style: TextStyle(color: scheme.error),
            ),
          if (answer.citations.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final citation in answer.citations)
                  ActionChip(
                    key: ValueKey('cite-${citation.id}'),
                    avatar: const Icon(Icons.bookmark_outline, size: 18),
                    label: Text('See: ${citation.title}'),
                    onPressed: () => onCite(citation),
                  ),
              ],
            ),
          if (exchange.finished &&
              error == null &&
              exchange.answer.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _disclaimer,
                key: const ValueKey('ask-disclaimer'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class _SegmentView extends StatelessWidget {
  const _SegmentView({required this.segment});

  final AnswerSegment segment;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: switch (segment) {
        TextSegment(:final text) => Text.rich(_withInlineCode(text)),
        CodeSegment(:final code) => Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(
              code,
              style: const TextStyle(fontFamily: codeFontFamily),
            ),
          ),
        BeyondSegment(:final text) => Container(
            key: const ValueKey('ask-beyond'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: scheme.outline),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Beyond this lesson',
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 4),
                Text(text),
              ],
            ),
          ),
      },
    );
  }
}

/// Text with `backtick` spans shown in the code font. With an odd number of
/// backticks (a reply still arriving) the last span is code; that's fine.
TextSpan _withInlineCode(String text) {
  final parts = text.split('`');
  return TextSpan(children: [
    for (final (index, part) in parts.indexed)
      TextSpan(
        text: part,
        style:
            index.isOdd ? const TextStyle(fontFamily: codeFontFamily) : null,
      ),
  ]);
}
```

Note: `find.text('Check for it first.')` in the test matches a `Text.rich` whose plain text is that string, because `find.text` also matches `RichText`/`Text.rich` by default (`findRichText: true` is not needed for `Text.rich`, which builds a `Text` widget). If the finder misses, use `find.textContaining('Check for it first.')`.

- [ ] **Step 4: Run the panel test**

Run: `dart format lib/ui/teacher/widgets/ask_panel.dart test/ui/teacher/ask_panel_test.dart && flutter test test/ui/teacher/ask_panel_test.dart`
Expected: 5 tests pass.

- [ ] **Step 5: Put the panel in the help sheet**

In `lib/ui/teacher/widgets/help_sheet.dart`:

1. Add imports: `package:go_router/go_router.dart`, `../../../domain/ai_teacher/grounding.dart`, `../../../routing/routes.dart`, `../view_models/ask_viewmodel.dart`, `ask_panel.dart`.
2. Give `showHelpSheet`, `AskTeacherButton` and `HelpSheet` an optional named parameter `AskViewModel Function()? createAsk` and pass it through: `showHelpSheet` builds `HelpSheet(section: section, help: help, createAsk: createAsk)`; `AskTeacherButton`'s `onPressed` calls `showHelpSheet(context, section: section, help: help, createAsk: createAsk)`.
3. In `_HelpSheetState`, add the field and methods, and dispose the ask view model:

```dart
  late final AskViewModel? _ask = widget.createAsk?.call();

  @override
  void dispose() {
    _viewModel.dispose();
    _ask?.dispose();
    super.dispose();
  }

  /// Closes the sheet, then opens what the answer cited.
  void _openCitation(CitationTarget target) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    if (target.lessonId case final lessonId?) {
      router.go(Routes.lesson(lessonId,
          sectionId: target.id, jump: Routes.newJump()));
    } else if (target.guideId case final guideId?) {
      router.go(Routes.guide(guideId));
    }
  }

  void _openSettings() {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(Routes.settings);
  }
```

(replacing the existing `dispose`).

4. At the end of the `ListView` children, after the "Questions learners ask" list:

```dart
              if (_ask case final ask?) ...[
                const Divider(height: 32),
                AskPanel(
                  viewModel: ask,
                  onCite: _openCitation,
                  onOpenSettings: _openSettings,
                ),
              ],
```

- [ ] **Step 6: Build the ask view model from the lesson**

In `lib/ui/lesson/view_models/lesson_viewmodel.dart`:

1. Imports: `../../../data/repositories/ai_teacher/ai_teacher_repository.dart`, `../../../domain/ai_teacher/grounding.dart`, `../../teacher/view_models/ask_viewmodel.dart`.
2. Constructor: add the optional parameter `AiTeacherRepository? aiTeacherRepository,` and the initializer `_aiTeacherRepository = aiTeacherRepository,`; add the field `final AiTeacherRepository? _aiTeacherRepository;`.
3. After `helpFor`, add:

```dart
  /// Builds the chat for [section]'s Ask the teacher sheet; null when the
  /// app has no AI teacher or the section has no notes. The chat starts
  /// empty each time the sheet opens.
  AskViewModel Function()? askFor(Section section) {
    final repository = _aiTeacherRepository;
    final lesson = _lesson;
    final help = helpFor(section.id);
    if (repository == null || lesson == null || help == null) return null;
    return () => AskViewModel(
          repository: repository,
          context: AskContext(
            lesson: lesson,
            section: section,
            help: help,
            language: focus ?? section.code?.language,
            roundAnswered: _tappedLines.containsKey(section.id),
          ),
        );
  }
```

In `lib/ui/lesson/widgets/lesson_screen.dart`, in `_sectionWithHelp`:

```dart
        if (viewModel.helpFor(section.id) case final help?)
          AskTeacherButton(
            section: section,
            help: help,
            createAsk: viewModel.askFor(section),
          ),
```

In `lib/routing/router.dart`, the lesson route's `LessonViewModel(...)` gets `aiTeacherRepository: context.read(),`.

The Teacher tab's Browse help (`teacher_screen.dart`) keeps calling `showHelpSheet` without `createAsk`, so its sheet shows the offline notes only. That's intended for this version.

- [ ] **Step 7: Write the flow test**

`test/ui/ai_teacher_flow_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../testing/app.dart';
import '../testing/fakes.dart';

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openCodeSectionHelp(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await startLearning(tester, CodeLanguage.dart);
  await _tap(tester, 'lesson-card-sample');
  await _tap(tester, 'ask-teacher-sample.code');
}

void main() {
  testWidgets('ask in a lesson, then follow the citation back to a section',
      (tester) async {
    final aiTeacher = FakeAiTeacherRepository(reply: const [
      ReplyText('It starts with the intro [[sample.intro]].'),
    ]);
    await tester.pumpWidget(testApp(aiTeacher: aiTeacher));
    await _openCodeSectionHelp(tester);

    final input = find.byKey(const ValueKey('ask-input'));
    await tester.ensureVisible(input);
    await tester.enterText(input, 'Where does it start?');
    await _tap(tester, 'ask-send');
    expect(find.textContaining('It starts with the intro.'), findsOneWidget);

    await _tap(tester, 'cite-sample.intro');
    expect(find.byKey(const ValueKey('help-sheet')), findsNothing);
    expect(find.text('Intro'), findsWidgets);
  });

  testWidgets('with no provider, the sheet links to Settings', (tester) async {
    await tester.pumpWidget(
        testApp(aiTeacher: FakeAiTeacherRepository(provider: null)));
    await _openCodeSectionHelp(tester);
    await _tap(tester, 'ask-setup');
    expect(find.text('Settings'), findsWidgets);
  });
}
```

- [ ] **Step 8: Run everything and analyze**

Run: `dart format lib/ui lib/routing test/ui && flutter test && flutter analyze`
Expected: all tests pass, including the existing help sheet, lesson and teacher tests; no issues.

- [ ] **Step 9: Commit**

```bash
git add lib/ui lib/routing test/ui
git commit -m "feat: ask your own question in the Ask the teacher sheet"
```

---

### Task 13: Settings, the AI teacher section and Add provider

**Files:**
- Create: `lib/ui/settings/view_models/ai_settings_viewmodel.dart`, `lib/ui/settings/view_models/provider_form_viewmodel.dart`, `lib/ui/settings/widgets/ai_teacher_section.dart`, `lib/ui/settings/widgets/provider_form_sheet.dart`
- Modify: `lib/ui/settings/view_models/settings_viewmodel.dart`, `lib/ui/settings/widgets/settings_screen.dart`, `lib/routing/router.dart`, `test/ui/settings/settings_viewmodel_test.dart`
- Test: `test/ui/settings/provider_form_viewmodel_test.dart`, `test/ui/settings/ai_teacher_section_test.dart`

**Interfaces:**
- Consumes: `AiProviderRepository`, `GgufRepository`, presets (Task 2), `aiErrorText` (Task 10), fakes.
- Produces:
  - `SettingsViewModel({required ProgressRepository progressRepository, required SessionRepository sessionRepository, required AiProviderRepository aiProviderRepository, required GgufRepository ggufRepository})` with `AiSettingsViewModel aiSettings()`
  - `AiSettingsViewModel({required AiProviderRepository providers, required GgufRepository gguf})`: `providers`, `activeId`, `hasKey(id)`, `isTesting(id)`, `Result<void>? testResultFor(id)`, `Future<Result<void>> setActive(id)`, `remove(id)`, `forgetKey(id)`, `Future<void> test(AiProvider)`, `void refresh()`, `ProviderFormViewModel providerForm({AiProvider? editing})` (Task 14 adds `ggufPicker()`)
  - `ProviderFormViewModel({required AiProviderRepository repository, AiProvider? editing})`: `static List<ProviderPreset> get choosablePresets`, `preset`, `isEditing`, `baseUrl`, `model`, `rememberKey`, `models`, `showsKey`, `showsBaseUrl`, `hasSavedKey`, `problem`, `choosePreset`, `setBaseUrl`, `setModel`, `setKey`, `setRememberKey`, commands `fetchModels`, `testConnection`, `save`
  - Keys: `settings-ai`, `ai-add-provider`, `ai-provider-<id>`, `ai-test-<id>`, `ai-test-result-<id>`, `ai-edit-<id>`, `ai-forget-<id>`, `ai-remove-<id>`, `confirm-remove`, `provider-preset`, `provider-tip`, `provider-base-url`, `provider-model`, `provider-fetch-models`, `model-<id>`, `provider-key`, `provider-key-note`, `provider-remember`, `provider-problem`, `provider-test`, `provider-test-result`, `provider-save`.

- [ ] **Step 1: Write the failing view model test**

`test/ui/settings/provider_form_viewmodel_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/ui/settings/view_models/provider_form_viewmodel.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/fakes.dart';

ProviderFormViewModel _form(FakeAiProviderRepository repository,
    {AiProvider? editing}) {
  final form = ProviderFormViewModel(repository: repository, editing: editing);
  addTearDown(form.dispose);
  return form;
}

void main() {
  test('starts on Anthropic with Haiku and asks for a key', () {
    final form = _form(FakeAiProviderRepository());
    expect(form.preset.id, ProviderPresetId.anthropic);
    expect(form.model, 'claude-haiku-4-5');
    expect(form.showsKey, isTrue);
    expect(form.showsBaseUrl, isFalse);
    expect(form.problem, 'Enter your API key');
  });

  test('choosing a local preset fills its URL and needs no key', () {
    final form = _form(FakeAiProviderRepository())
      ..choosePreset(ProviderPresetId.ollama);
    expect(form.baseUrl, 'http://localhost:11434/v1');
    expect(form.showsKey, isFalse);
    expect(form.showsBaseUrl, isTrue);
    expect(form.problem, 'Enter a model name, or use Fetch models');
    form.setModel('llama3.2');
    expect(form.problem, isNull);
  });

  test('the GGUF preset is not offered in the form', () {
    expect(
      ProviderFormViewModel.choosablePresets.map((p) => p.id),
      isNot(contains(ProviderPresetId.huggingFaceGguf)),
    );
  });

  test('rejects a base URL that is not http or https', () {
    final form = _form(FakeAiProviderRepository())
      ..choosePreset(ProviderPresetId.custom)
      ..setModel('m')
      ..setBaseUrl('ftp://x');
    expect(form.problem, startsWith('Enter a web address'));
  });

  test('Fetch models fills the model list', () async {
    final form = _form(FakeAiProviderRepository())
      ..choosePreset(ProviderPresetId.ollama);
    await form.fetchModels.execute();
    expect(form.models, ['model-a', 'model-b']);
  });

  test('save stores the provider and key with a stable id', () async {
    final repository = FakeAiProviderRepository();
    final form = _form(repository)..setKey(' sk-ant-1 ');
    await form.testConnection.execute();
    await form.save.execute();
    expect(form.save.completed, isTrue);
    final saved = repository.providers.single;
    expect(saved.presetId, ProviderPresetId.anthropic);
    expect(repository.keyFor(saved.id), 'sk-ant-1');
    expect(repository.keysUsed, ['sk-ant-1']);
  });

  test('editing keeps the id and changes the model', () async {
    final repository = FakeAiProviderRepository(
      providers: [sampleProvider.copyWith(model: 'old')],
    );
    final form = _form(repository, editing: repository.providers.single)
      ..setModel('new');
    await form.save.execute();
    expect(repository.providers.single.id, 'p1');
    expect(repository.providers.single.model, 'new');
  });

  test('a failed test connection keeps the error', () async {
    final repository = FakeAiProviderRepository()
      ..testResult = const Result.error(KeyRejected());
    final form = _form(repository)..setKey('bad');
    await form.testConnection.execute();
    expect((form.testConnection.result! as Error<void>).error,
        isA<KeyRejected>());
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/ui/settings/provider_form_viewmodel_test.dart`
Expected: FAIL, missing file.

- [ ] **Step 3: Write the form view model**

`lib/ui/settings/view_models/provider_form_viewmodel.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../data/repositories/ai_provider/ai_provider_repository.dart';
import '../../../domain/models/ai_provider.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// The Add / Edit provider form. Nothing is saved until [save] runs.
class ProviderFormViewModel extends ChangeNotifier {
  ProviderFormViewModel({
    required AiProviderRepository repository,
    this.editing,
  })  : _repository = repository,
        _presetId = editing?.presetId ?? ProviderPresetId.anthropic,
        _baseUrl =
            editing?.baseUrl ?? presetFor(ProviderPresetId.anthropic).baseUrl,
        _model = editing?.model ??
            presetFor(ProviderPresetId.anthropic).defaultModel,
        _rememberKey = editing?.rememberKey ?? true {
    fetchModels = Command0(_fetchModels);
    testConnection = Command0(
        () => _repository.testConnection(_draft, key: _typedKey));
    save = Command0(_save);
  }

  /// Presets offered here; GGUF has its own picker.
  static List<ProviderPreset> get choosablePresets => List.unmodifiable(
        providerPresets.where((p) => p.id != ProviderPresetId.huggingFaceGguf),
      );

  final AiProviderRepository _repository;
  final AiProvider? editing;

  late final String _id = editing?.id ?? _repository.newId();
  ProviderPresetId _presetId;
  String _baseUrl;
  String _model;
  String _key = '';
  bool _rememberKey;
  List<String> _models = const [];

  late final Command0<List<String>> fetchModels;
  late final Command0<void> testConnection;
  late final Command0<void> save;

  bool get isEditing => editing != null;
  ProviderPreset get preset => presetFor(_presetId);
  String get baseUrl => _baseUrl;
  String get model => _model;
  bool get rememberKey => _rememberKey;
  List<String> get models => _models;

  bool get showsKey => preset.keyRule != KeyRule.none;

  bool get showsBaseUrl =>
      preset.isLocal || preset.id == ProviderPresetId.custom;

  bool get hasSavedKey => editing != null && _repository.hasKey(editing!.id);

  String? get _typedKey => _key.trim().isEmpty ? null : _key.trim();

  /// The first thing stopping a save, in words; null when it can be saved.
  String? get problem {
    final uri = Uri.tryParse(_baseUrl.trim());
    if (uri == null ||
        !(uri.isScheme('http') || uri.isScheme('https')) ||
        uri.host.isEmpty) {
      return 'Enter a web address starting with http:// or https://';
    }
    if (_model.trim().isEmpty) {
      return 'Enter a model name, or use Fetch models';
    }
    if (preset.keyRule == KeyRule.required &&
        _typedKey == null &&
        !hasSavedKey) {
      return 'Enter your API key';
    }
    return null;
  }

  AiProvider get _draft => AiProvider(
        id: _id,
        presetId: _presetId,
        name: editing?.name ?? preset.name,
        baseUrl: _baseUrl.trim(),
        model: _model.trim(),
        rememberKey: _rememberKey,
      );

  void choosePreset(ProviderPresetId id) {
    if (isEditing || id == _presetId) return;
    _presetId = id;
    _baseUrl = preset.baseUrl;
    _model = preset.defaultModel;
    _models = const [];
    testConnection.clearResult();
    fetchModels.clearResult();
    notifyListeners();
  }

  void setBaseUrl(String value) => _set(() => _baseUrl = value);
  void setModel(String value) => _set(() => _model = value);
  void setKey(String value) => _set(() => _key = value);
  void setRememberKey(bool value) => _set(() => _rememberKey = value);

  void _set(void Function() change) {
    change();
    notifyListeners();
  }

  Future<Result<List<String>>> _fetchModels() async {
    final result = await _repository.listModels(_draft, key: _typedKey);
    if (result case Ok(:final value)) {
      _models = value;
      notifyListeners();
    }
    return result;
  }

  Future<Result<void>> _save() async {
    final reason = problem;
    if (reason != null) return Result.error(FormatException(reason));
    return _repository.save(_draft, key: _typedKey);
  }
}
```

- [ ] **Step 4: Write the section view model**

`lib/ui/settings/view_models/ai_settings_viewmodel.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../data/repositories/ai_provider/ai_provider_repository.dart';
import '../../../data/repositories/gguf/gguf_repository.dart';
import '../../../domain/models/ai_provider.dart';
import '../../../utils/result.dart';
import 'provider_form_viewmodel.dart';

/// The AI teacher section of Settings.
class AiSettingsViewModel extends ChangeNotifier {
  AiSettingsViewModel({
    required AiProviderRepository providers,
    required GgufRepository gguf,
  })  : _providers = providers,
        _gguf = gguf;

  final AiProviderRepository _providers;
  // Used by ggufPicker(), added in the next task.
  // ignore: unused_field
  final GgufRepository _gguf;

  Map<String, Result<void>> _tests = const {};
  String? _testing;

  List<AiProvider> get providers => _providers.providers;
  String? get activeId => _providers.active?.id;
  bool hasKey(String providerId) => _providers.hasKey(providerId);
  bool isTesting(String providerId) => _testing == providerId;
  Result<void>? testResultFor(String providerId) => _tests[providerId];

  Future<Result<void>> setActive(String providerId) =>
      _thenNotify(_providers.setActive(providerId));

  Future<Result<void>> remove(String providerId) =>
      _thenNotify(_providers.remove(providerId));

  Future<Result<void>> forgetKey(String providerId) =>
      _thenNotify(_providers.forgetKey(providerId));

  Future<void> test(AiProvider provider) async {
    _testing = provider.id;
    notifyListeners();
    final result = await _providers.testConnection(provider);
    _tests = Map.unmodifiable({..._tests, provider.id: result});
    _testing = null;
    notifyListeners();
  }

  /// Call after a sheet saved a provider.
  void refresh() => notifyListeners();

  ProviderFormViewModel providerForm({AiProvider? editing}) =>
      ProviderFormViewModel(repository: _providers, editing: editing);

  Future<Result<void>> _thenNotify(Future<Result<void>> action) async {
    final result = await action;
    notifyListeners();
    return result;
  }
}
```

- [ ] **Step 5: Run the view model tests**

Run: `dart format lib/ui/settings test/ui/settings && flutter test test/ui/settings/provider_form_viewmodel_test.dart`
Expected: 8 tests pass.

- [ ] **Step 6: Write the form sheet**

`lib/ui/settings/widgets/provider_form_sheet.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../domain/models/ai_provider.dart';
import '../../../domain/models/chat.dart';
import '../../../utils/result.dart';
import '../../core/ui/ai_error_text.dart';
import '../view_models/provider_form_viewmodel.dart';

/// Opens the Add / Edit provider form. True when it saved. The sheet owns
/// and disposes [viewModel].
Future<bool> showProviderForm(
  BuildContext context,
  ProviderFormViewModel viewModel,
) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => ProviderFormSheet(viewModel: viewModel),
  );
  return saved ?? false;
}

class ProviderFormSheet extends StatefulWidget {
  const ProviderFormSheet({required this.viewModel, super.key});

  final ProviderFormViewModel viewModel;

  @override
  State<ProviderFormSheet> createState() => _ProviderFormSheetState();
}

class _ProviderFormSheetState extends State<ProviderFormSheet> {
  late final TextEditingController _baseUrl =
      TextEditingController(text: widget.viewModel.baseUrl);
  late final TextEditingController _model =
      TextEditingController(text: widget.viewModel.model);
  final TextEditingController _key = TextEditingController();

  ProviderFormViewModel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.addListener(_syncFields);
  }

  /// The view model changes URL and model when a preset or a fetched model
  /// is chosen; keep the text fields in step.
  void _syncFields() {
    if (_baseUrl.text != _vm.baseUrl) _baseUrl.text = _vm.baseUrl;
    if (_model.text != _vm.model) _model.text = _vm.model;
  }

  @override
  void dispose() {
    _vm.removeListener(_syncFields);
    _vm.dispose();
    _baseUrl.dispose();
    _model.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await _vm.save.execute();
    if (mounted && _vm.save.completed) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge(
            [_vm, _vm.fetchModels, _vm.testConnection, _vm.save]),
        builder: (context, _) {
          final preset = _vm.preset;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            shrinkWrap: true,
            children: [
              Text(_vm.isEditing ? 'Edit provider' : 'Add provider',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              DropdownButtonFormField<ProviderPresetId>(
                key: const ValueKey('provider-preset'),
                initialValue: preset.id,
                decoration: const InputDecoration(labelText: 'Provider'),
                items: [
                  for (final p in ProviderFormViewModel.choosablePresets)
                    DropdownMenuItem(value: p.id, child: Text(p.name)),
                ],
                onChanged: _vm.isEditing
                    ? null
                    : (id) {
                        if (id != null) _vm.choosePreset(id);
                      },
              ),
              if (preset.setupTip case final tip?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(tip, key: const ValueKey('provider-tip')),
                ),
              if (preset.helpUrl case final url?)
                SelectableText('More: $url',
                    style: Theme.of(context).textTheme.bodySmall),
              if (_vm.showsBaseUrl)
                TextField(
                  key: const ValueKey('provider-base-url'),
                  controller: _baseUrl,
                  onChanged: _vm.setBaseUrl,
                  decoration:
                      const InputDecoration(labelText: 'Server address'),
                ),
              _modelField(),
              if (_vm.showsKey) ..._keyFields(preset),
              if (_vm.problem case final problem?)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child:
                      Text(problem, key: const ValueKey('provider-problem')),
                ),
              const SizedBox(height: 12),
              _actions(),
            ],
          );
        },
      );

  Widget _modelField() {
    final choices =
        _vm.models.isNotEmpty ? _vm.models : _vm.preset.suggestedModels;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('provider-model'),
                controller: _model,
                onChanged: _vm.setModel,
                decoration: const InputDecoration(labelText: 'Model'),
              ),
            ),
            TextButton(
              key: const ValueKey('provider-fetch-models'),
              onPressed:
                  _vm.fetchModels.running ? null : _vm.fetchModels.execute,
              child: const Text('Fetch models'),
            ),
          ],
        ),
        if (_vm.fetchModels.result case Error(:final error))
          Text(_errorText(error)),
        if (choices.length > 1 || _vm.models.isNotEmpty)
          Wrap(
            spacing: 8,
            children: [
              for (final id in choices)
                ChoiceChip(
                  key: ValueKey('model-$id'),
                  label: Text(id),
                  selected: _vm.model == id,
                  onSelected: (_) => _vm.setModel(id),
                ),
            ],
          ),
      ],
    );
  }

  List<Widget> _keyFields(ProviderPreset preset) => [
        TextField(
          key: const ValueKey('provider-key'),
          controller: _key,
          onChanged: _vm.setKey,
          obscureText: true,
          decoration: InputDecoration(
            labelText: preset.keyRule == KeyRule.optional
                ? 'API key (optional)'
                : 'API key',
            hintText:
                _vm.hasSavedKey ? 'Saved; leave blank to keep it' : null,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            'Your key is stored in this browser and sent only to '
            '${preset.name}.',
            key: const ValueKey('provider-key-note'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        SwitchListTile(
          key: const ValueKey('provider-remember'),
          contentPadding: EdgeInsets.zero,
          value: _vm.rememberKey,
          onChanged: _vm.setRememberKey,
          title: const Text('Remember this key in this browser'),
          subtitle: const Text('Off: you enter it again next visit'),
        ),
      ];

  Widget _actions() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              OutlinedButton(
                key: const ValueKey('provider-test'),
                onPressed: _vm.testConnection.running || _vm.problem != null
                    ? null
                    : _vm.testConnection.execute,
                child: const Text('Test connection'),
              ),
              const Spacer(),
              FilledButton(
                key: const ValueKey('provider-save'),
                onPressed:
                    _vm.problem == null && !_vm.save.running ? _save : null,
                child: const Text('Save'),
              ),
            ],
          ),
          if (_testText() case final text?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(text, key: const ValueKey('provider-test-result')),
            ),
          if (_vm.save.result case Error(:final error))
            Text("Couldn't save: $error"),
        ],
      );

  String? _testText() {
    if (_vm.testConnection.running) return 'Testing…';
    return switch (_vm.testConnection.result) {
      Ok() => 'Connected. The model answered.',
      Error(:final error) => _errorText(error),
      null => null,
    };
  }

  String _errorText(Exception error) => error is AiError
      ? aiErrorText(
          error,
          AiProvider(
            id: '',
            presetId: _vm.preset.id,
            name: _vm.preset.name,
            baseUrl: _vm.baseUrl,
            model: _vm.model,
          ),
        )
      : '$error';
}
```

- [ ] **Step 7: Write the section and put it in Settings**

`lib/ui/settings/widgets/ai_teacher_section.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../domain/models/ai_provider.dart';
import '../../../domain/models/chat.dart';
import '../../../utils/result.dart';
import '../../core/ui/ai_error_text.dart';
import '../../core/ui/glass_panel.dart';
import '../view_models/ai_settings_viewmodel.dart';
import 'provider_form_sheet.dart';

/// Settings: the learner's AI providers. Owns its view model.
class AiTeacherSection extends StatefulWidget {
  const AiTeacherSection({required this.create, super.key});

  final AiSettingsViewModel Function() create;

  @override
  State<AiTeacherSection> createState() => _AiTeacherSectionState();
}

class _AiTeacherSectionState extends State<AiTeacherSection> {
  late final AiSettingsViewModel _vm = widget.create();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _openForm({AiProvider? editing}) async {
    final saved =
        await showProviderForm(context, _vm.providerForm(editing: editing));
    if (saved) _vm.refresh();
  }

  Future<void> _confirmRemove(AiProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove ${provider.name}?'),
        content: const Text('Its saved key is removed too.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('confirm-remove'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _report(_vm.remove(provider.id));
  }

  Future<void> _report(Future<Result<void>> action) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await action;
    if (result is Error<void>) {
      messenger.showSnackBar(
          const SnackBar(content: Text("Couldn't save that change.")));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => GlassPanel(
          key: const ValueKey('settings-ai'),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('AI teacher',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                _vm.providers.isEmpty
                    ? 'Optional. Ask your own questions using a paid, free '
                        'or local model. The offline teacher works without it.'
                    : 'Questions go to the provider that is ticked.',
              ),
              for (final provider in _vm.providers) _providerTile(provider),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonal(
                    key: const ValueKey('ai-add-provider'),
                    onPressed: _openForm,
                    child: const Text('Add provider'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _providerTile(AiProvider provider) {
    final isActive = _vm.activeId == provider.id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          key: ValueKey('ai-provider-${provider.id}'),
          contentPadding: EdgeInsets.zero,
          leading: Icon(isActive
              ? Icons.radio_button_checked
              : Icons.radio_button_unchecked),
          title: Text(provider.name),
          subtitle: Text([
            provider.model,
            if (_vm.hasKey(provider.id)) 'key saved',
          ].join(' · ')),
          onTap: () => _report(_vm.setActive(provider.id)),
        ),
        Wrap(
          spacing: 4,
          children: [
            TextButton(
              key: ValueKey('ai-test-${provider.id}'),
              onPressed: _vm.isTesting(provider.id)
                  ? null
                  : () => _vm.test(provider),
              child: const Text('Test'),
            ),
            TextButton(
              key: ValueKey('ai-edit-${provider.id}'),
              onPressed: () => _openForm(editing: provider),
              child: const Text('Edit'),
            ),
            if (_vm.hasKey(provider.id))
              TextButton(
                key: ValueKey('ai-forget-${provider.id}'),
                onPressed: () => _report(_vm.forgetKey(provider.id)),
                child: const Text('Forget key'),
              ),
            TextButton(
              key: ValueKey('ai-remove-${provider.id}'),
              onPressed: () => _confirmRemove(provider),
              child: const Text('Remove'),
            ),
          ],
        ),
        if (_testLine(provider) case final line?)
          Text(line, key: ValueKey('ai-test-result-${provider.id}')),
      ],
    );
  }

  String? _testLine(AiProvider provider) {
    if (_vm.isTesting(provider.id)) return 'Testing…';
    return switch (_vm.testResultFor(provider.id)) {
      Ok() => 'Connected.',
      Error(:final error) =>
        error is AiError ? aiErrorText(error, provider) : '$error',
      null => null,
    };
  }
}
```

In `lib/ui/settings/view_models/settings_viewmodel.dart`: add the required constructor parameters `required AiProviderRepository aiProviderRepository, required GgufRepository ggufRepository`, store them as `_aiProviderRepository` and `_ggufRepository`, import both interfaces and `ai_settings_viewmodel.dart`, and add:

```dart
  /// The AI teacher section's view model; the section owns and disposes it.
  AiSettingsViewModel aiSettings() => AiSettingsViewModel(
        providers: _aiProviderRepository,
        gguf: _ggufRepository,
      );
```

In `lib/ui/settings/widgets/settings_screen.dart`, import `ai_teacher_section.dart` and add after the existing `GlassPanel` in the `ListView` children:

```dart
          const SizedBox(height: 16),
          AiTeacherSection(create: viewModel.aiSettings),
```

In `lib/routing/router.dart`, the settings route's `SettingsViewModel(...)` gets `aiProviderRepository: context.read(), ggufRepository: context.read(),`. In `test/ui/settings/settings_viewmodel_test.dart`, pass `aiProviderRepository: FakeAiProviderRepository(), ggufRepository: FakeGgufRepository()` to the existing constructor call.

- [ ] **Step 8: Write the section widget test**

`test/ui/settings/ai_teacher_section_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';

Finder _key(String key) => find.byKey(ValueKey(key));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await _tap(tester, _key('settings-button'));
  await tester.ensureVisible(_key('settings-ai'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('add an Ollama provider, fetch a model and save it',
      (tester) async {
    final providers = FakeAiProviderRepository();
    await tester.pumpWidget(testApp(aiProviders: providers));
    await _openSettings(tester);

    await _tap(tester, _key('ai-add-provider'));
    await _tap(tester, _key('provider-preset'));
    await _tap(tester, find.text('Ollama (on this computer)').last);
    expect(_key('provider-key'), findsNothing);
    expect(_key('provider-tip'), findsOneWidget);

    await _tap(tester, _key('provider-fetch-models'));
    await _tap(tester, _key('model-model-b'));
    await _tap(tester, _key('provider-test'));
    expect(find.text('Connected. The model answered.'), findsOneWidget);
    await _tap(tester, _key('provider-save'));

    final saved = providers.providers.single;
    expect(saved.presetId, ProviderPresetId.ollama);
    expect(saved.model, 'model-b');
    expect(_key('ai-provider-${saved.id}'), findsOneWidget);
  });

  testWidgets('a cloud provider shows the key note and needs a key',
      (tester) async {
    await tester.pumpWidget(testApp());
    await _openSettings(tester);
    await _tap(tester, _key('ai-add-provider'));

    expect(_key('provider-key-note'), findsOneWidget);
    expect(find.text('Enter your API key'), findsOneWidget);
    final save = tester.widget<FilledButton>(_key('provider-save'));
    expect(save.onPressed, isNull);
  });

  testWidgets('switch the active provider and remove one', (tester) async {
    final providers = FakeAiProviderRepository(providers: [
      sampleProvider,
      const AiProvider(
        id: 'p2',
        presetId: ProviderPresetId.lmStudio,
        name: 'LM Studio',
        baseUrl: 'http://localhost:1234/v1',
        model: 'qwen',
      ),
    ]);
    await tester.pumpWidget(testApp(aiProviders: providers));
    await _openSettings(tester);

    await _tap(tester, _key('ai-provider-p2'));
    expect(providers.active?.id, 'p2');
    await _tap(tester, _key('ai-remove-p1'));
    await _tap(tester, _key('confirm-remove'));
    expect(providers.providers.map((p) => p.id), ['p2']);
  });
}
```

If `settings-button` isn't on the landing page that `testApp` opens, open Settings the way an existing test does (`grep -rn "settings-button\|Routes.settings" test`) and use that in `_openSettings`.

- [ ] **Step 9: Run everything and analyze**

Run: `dart format lib/ui/settings lib/routing test/ui/settings && flutter test && flutter analyze`
Expected: all pass; no issues.

- [ ] **Step 10: Commit**

```bash
git add lib/ui/settings lib/routing test/ui/settings
git commit -m "feat: AI teacher settings with presets, keys, fetch models and test"
```

---

### Task 14: GGUF picker

**Files:**
- Create: `lib/ui/settings/view_models/gguf_picker_viewmodel.dart`, `lib/ui/settings/widgets/gguf_picker_sheet.dart`
- Modify: `lib/ui/settings/view_models/ai_settings_viewmodel.dart`, `lib/ui/settings/widgets/ai_teacher_section.dart`
- Test: `test/ui/settings/gguf_picker_viewmodel_test.dart`, `test/ui/settings/gguf_picker_sheet_test.dart`

**Interfaces:**
- Consumes: `GgufRepository`, `GgufFile`, `GgufRuntime`, `ggufCommand`, `ggufBaseUrl`, `ggufModelName`, GGUF errors (Task 9); `AiProviderRepository` (Task 5).
- Produces: `GgufPickerViewModel({required GgufRepository gguf, required AiProviderRepository providers})` with `Command1<List<GgufFile>, String> load`, `Command0<void> save`, `repo`, `files`, `selected`, `runtime`, `String? get command`, `select(GgufFile)`, `chooseRuntime(GgufRuntime)`; `AiSettingsViewModel.ggufPicker()`; `Future<bool> showGgufPicker(BuildContext, GgufPickerViewModel)`. Keys: `ai-add-gguf`, `gguf-repo`, `gguf-load`, `gguf-error`, `gguf-file-<quant>`, `gguf-runtime`, `gguf-command`, `gguf-copy`, `gguf-save`.

- [ ] **Step 1: Write the failing tests**

`test/ui/settings/gguf_picker_viewmodel_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';
import 'package:reading_good_code/domain/models/gguf_file.dart';
import 'package:reading_good_code/ui/settings/view_models/gguf_picker_viewmodel.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/fakes.dart';

const _repo = 'bartowski/Llama-3.2-3B-Instruct-GGUF';

GgufPickerViewModel _picker(FakeGgufRepository gguf,
    [FakeAiProviderRepository? providers]) {
  final picker = GgufPickerViewModel(
      gguf: gguf, providers: providers ?? FakeAiProviderRepository());
  addTearDown(picker.dispose);
  return picker;
}

void main() {
  test('loading picks the recommended file and shows the Ollama command',
      () async {
    final gguf = FakeGgufRepository();
    final picker = _picker(gguf);
    await picker.load.execute('  $_repo ');
    expect(gguf.asked, [_repo]);
    expect(picker.selected?.quant, 'Q4_K_M');
    expect(picker.command, 'ollama pull hf.co/$_repo:Q4_K_M');
  });

  test('switching to llama.cpp changes the command', () async {
    final picker = _picker(FakeGgufRepository());
    await picker.load.execute(_repo);
    picker.chooseRuntime(GgufRuntime.llamaCpp);
    expect(picker.command, 'llama-server -hf $_repo:Q4_K_M --port 8080');
  });

  test('save adds a local provider for the chosen file and runtime',
      () async {
    final providers = FakeAiProviderRepository();
    final picker = _picker(FakeGgufRepository(), providers);
    await picker.load.execute(_repo);
    picker.select(sampleGgufFiles.last);
    await picker.save.execute();

    final saved = providers.providers.single;
    expect(saved.presetId, ProviderPresetId.huggingFaceGguf);
    expect(saved.baseUrl, 'http://localhost:11434/v1');
    expect(saved.model, 'hf.co/$_repo:Q8_0');
    expect(saved.name, 'Llama-3.2-3B-Instruct-GGUF (Q8_0)');
  });

  test('a load error keeps the error and no files', () async {
    final gguf = FakeGgufRepository()
      ..result = const Result.error(GgufNoFiles(_repo));
    final picker = _picker(gguf);
    await picker.load.execute(_repo);
    expect(picker.files, isEmpty);
    expect((picker.load.result! as Error<List<GgufFile>>).error,
        isA<GgufNoFiles>());
  });
}
```

`test/ui/settings/gguf_picker_sheet_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/gguf_file.dart';
import 'package:reading_good_code/ui/settings/view_models/gguf_picker_viewmodel.dart';
import 'package:reading_good_code/ui/settings/widgets/gguf_picker_sheet.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/fakes.dart';

// The sheet disposes its view model, so tests don't.
Future<void> _pump(WidgetTester tester, GgufPickerViewModel viewModel) =>
    tester.pumpWidget(MaterialApp(
      home: Scaffold(body: GgufPickerSheet(viewModel: viewModel)),
    ));

Future<void> _load(WidgetTester tester, String repo) async {
  await tester.enterText(find.byKey(const ValueKey('gguf-repo')), repo);
  await tester.tap(find.byKey(const ValueKey('gguf-load')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('load a repo, choose a runtime, see the command, save',
      (tester) async {
    final providers = FakeAiProviderRepository();
    await _pump(tester,
        GgufPickerViewModel(gguf: FakeGgufRepository(), providers: providers));
    await _load(tester, 'o/m');

    expect(find.text('Good start'), findsOneWidget);
    expect(find.text('Needs a strong machine'), findsOneWidget);
    expect(find.text('ollama pull hf.co/o/m:Q4_K_M'), findsOneWidget);

    await tester.tap(find.text('llama.cpp'));
    await tester.pumpAndSettle();
    expect(find.text('llama-server -hf o/m:Q4_K_M --port 8080'),
        findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('gguf-save')));
    await tester.tap(find.byKey(const ValueKey('gguf-save')));
    await tester.pumpAndSettle();
    expect(providers.providers.single.baseUrl, 'http://localhost:8080/v1');
  });

  testWidgets('a missing repo shows a message', (tester) async {
    final gguf = FakeGgufRepository()
      ..result = const Result.error(GgufRepoNotFound('o/m'));
    await _pump(tester,
        GgufPickerViewModel(gguf: gguf, providers: FakeAiProviderRepository()));
    await _load(tester, 'o/m');
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('gguf-error')),
        matching: find.textContaining('No Hugging Face repo'),
      ),
      findsOneWidget,
    );
  });
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/ui/settings/gguf_picker_viewmodel_test.dart test/ui/settings/gguf_picker_sheet_test.dart`
Expected: FAIL, missing files.

- [ ] **Step 3: Write the view model**

`lib/ui/settings/view_models/gguf_picker_viewmodel.dart`:

```dart
import 'package:flutter/foundation.dart';

import '../../../data/repositories/ai_provider/ai_provider_repository.dart';
import '../../../data/repositories/gguf/gguf_repository.dart';
import '../../../domain/models/ai_provider.dart';
import '../../../domain/models/gguf_file.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

/// Pick a GGUF model from a Hugging Face repo and how to run it locally.
class GgufPickerViewModel extends ChangeNotifier {
  GgufPickerViewModel({
    required GgufRepository gguf,
    required AiProviderRepository providers,
  })  : _gguf = gguf,
        _providers = providers {
    load = Command1(_load);
    save = Command0(_save);
  }

  final GgufRepository _gguf;
  final AiProviderRepository _providers;

  late final Command1<List<GgufFile>, String> load;
  late final Command0<void> save;

  String _repo = '';
  List<GgufFile> _files = const [];
  GgufFile? _selected;
  GgufRuntime _runtime = GgufRuntime.ollama;

  String get repo => _repo;
  List<GgufFile> get files => _files;
  GgufFile? get selected => _selected;
  GgufRuntime get runtime => _runtime;

  String? get command => switch (_selected) {
        final file? => ggufCommand(_runtime, _repo, file.quant),
        null => null,
      };

  void select(GgufFile file) {
    _selected = file;
    notifyListeners();
  }

  void chooseRuntime(GgufRuntime runtime) {
    _runtime = runtime;
    notifyListeners();
  }

  Future<Result<List<GgufFile>>> _load(String repo) async {
    final id = repo.trim();
    final result = await _gguf.filesIn(id);
    _repo = id;
    _files = switch (result) {
      Ok(:final value) => value,
      Error() => const [],
    };
    _selected =
        _files.where((f) => f.isRecommended).firstOrNull ?? _files.firstOrNull;
    notifyListeners();
    return result;
  }

  Future<Result<void>> _save() {
    final file = _selected;
    if (file == null) {
      return Future.value(
          const Result.error(FormatException('Choose a file first')));
    }
    return _providers.save(AiProvider(
      id: _providers.newId(),
      presetId: ProviderPresetId.huggingFaceGguf,
      name: '${_repo.split('/').last} (${file.quant})',
      baseUrl: ggufBaseUrl(_runtime),
      model: ggufModelName(_runtime, _repo, file.quant),
    ));
  }
}
```

In `ai_settings_viewmodel.dart`, delete the two comment lines above `_gguf` (the explanation and `// ignore: unused_field`), import `gguf_picker_viewmodel.dart`, and add:

```dart
  GgufPickerViewModel ggufPicker() =>
      GgufPickerViewModel(gguf: _gguf, providers: _providers);
```

- [ ] **Step 4: Write the sheet and the Settings button**

`lib/ui/settings/widgets/gguf_picker_sheet.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/models/gguf_file.dart';
import '../../../utils/result.dart';
import '../../core/themes/app_theme.dart';
import '../view_models/gguf_picker_viewmodel.dart';

/// Opens the GGUF picker. True when it saved a provider. The sheet owns and
/// disposes [viewModel].
Future<bool> showGgufPicker(
  BuildContext context,
  GgufPickerViewModel viewModel,
) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => GgufPickerSheet(viewModel: viewModel),
  );
  return saved ?? false;
}

class GgufPickerSheet extends StatefulWidget {
  const GgufPickerSheet({required this.viewModel, super.key});

  final GgufPickerViewModel viewModel;

  @override
  State<GgufPickerSheet> createState() => _GgufPickerSheetState();
}

class _GgufPickerSheetState extends State<GgufPickerSheet> {
  final TextEditingController _repo = TextEditingController();

  GgufPickerViewModel get _vm => widget.viewModel;

  @override
  void dispose() {
    _vm.dispose();
    _repo.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await _vm.save.execute();
    if (!mounted || !_vm.save.completed) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([_vm, _vm.load, _vm.save]),
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          shrinkWrap: true,
          children: [
            Text('GGUF model from Hugging Face',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text('Paste a repo id, pick a file, then run the command '
                'on this computer.'),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('gguf-repo'),
                    controller: _repo,
                    decoration: const InputDecoration(
                      labelText: 'Repo',
                      hintText: 'bartowski/Llama-3.2-3B-Instruct-GGUF',
                    ),
                    onSubmitted: _vm.load.execute,
                  ),
                ),
                TextButton(
                  key: const ValueKey('gguf-load'),
                  onPressed: _vm.load.running
                      ? null
                      : () => _vm.load.execute(_repo.text),
                  child: const Text('List files'),
                ),
              ],
            ),
            if (_vm.load.result case Error(:final error))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child:
                    Text(_loadError(error), key: const ValueKey('gguf-error')),
              ),
            for (final file in _vm.files) _fileTile(file),
            if (_vm.command case final command?) ..._runSteps(command),
          ],
        ),
      );

  Widget _fileTile(GgufFile file) => ListTile(
        key: ValueKey('gguf-file-${file.quant}'),
        contentPadding: EdgeInsets.zero,
        leading: Icon(_vm.selected == file
            ? Icons.radio_button_checked
            : Icons.radio_button_unchecked),
        title: Text(file.quant),
        subtitle: Text([
          file.sizeLabel,
          if (file.parts > 1) '${file.parts} parts',
        ].join(' · ')),
        trailing: file.isRecommended
            ? const Chip(label: Text('Good start'))
            : file.isLarge
                ? const Chip(label: Text('Needs a strong machine'))
                : null,
        onTap: () => _vm.select(file),
      );

  List<Widget> _runSteps(String command) => [
        const SizedBox(height: 12),
        SegmentedButton<GgufRuntime>(
          key: const ValueKey('gguf-runtime'),
          segments: const [
            ButtonSegment(value: GgufRuntime.ollama, label: Text('Ollama')),
            ButtonSegment(
                value: GgufRuntime.llamaCpp, label: Text('llama.cpp')),
          ],
          selected: {_vm.runtime},
          onSelectionChanged: (choice) => _vm.chooseRuntime(choice.single),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: SelectableText(
                command,
                key: const ValueKey('gguf-command'),
                style: const TextStyle(fontFamily: codeFontFamily),
              ),
            ),
            IconButton(
              key: const ValueKey('gguf-copy'),
              tooltip: 'Copy',
              icon: const Icon(Icons.copy),
              onPressed: () => Clipboard.setData(ClipboardData(text: command)),
            ),
          ],
        ),
        if (_vm.runtime == GgufRuntime.ollama)
          const Text('Ollama also needs OLLAMA_ORIGINS set to allow this '
              'site; see the Ollama tip in Add provider.'),
        const SizedBox(height: 8),
        FilledButton(
          key: const ValueKey('gguf-save'),
          onPressed: _vm.save.running ? null : _save,
          child: const Text('Save'),
        ),
      ];

  String _loadError(Exception error) => switch (error) {
        GgufRepoNotFound(:final repo) =>
          'No Hugging Face repo "$repo", or it needs you to sign in.',
        GgufNoFiles() => 'That repo has no GGUF files.',
        GgufUnreachable() => "Couldn't reach Hugging Face. Try again.",
        _ => '$error',
      };
}
```

Because `SelectableText` isn't matched by `find.text` in every Flutter version, if the sheet test can't find the command text, use `find.byKey(const ValueKey('gguf-command'))` with `tester.widget<SelectableText>(...).data`.

In `ai_teacher_section.dart`, import `gguf_picker_sheet.dart`, add to the button `Wrap`:

```dart
                  OutlinedButton(
                    key: const ValueKey('ai-add-gguf'),
                    onPressed: _openGguf,
                    child: const Text('Add a GGUF model from Hugging Face'),
                  ),
```

and the method:

```dart
  Future<void> _openGguf() async {
    final saved = await showGgufPicker(context, _vm.ggufPicker());
    if (saved) _vm.refresh();
  }
```

- [ ] **Step 5: Run everything and analyze**

Run: `dart format lib/ui/settings test/ui/settings && flutter test && flutter analyze`
Expected: all pass; no issues.

- [ ] **Step 6: Commit**

```bash
git add lib/ui/settings test/ui/settings
git commit -m "feat: add a GGUF model from Hugging Face through Ollama or llama.cpp"
```

---

### Task 15: Docs and the functional check

**Files:**
- Create: `tool/fake_openai_server.py`, `docs/ai-teacher-setup.md`
- Modify: `README.md`

**Interfaces:**
- Consumes: the finished app.
- Produces: a stand-in server the functional-verifier uses; user docs.

- [ ] **Step 1: Write the stand-in server**

`tool/fake_openai_server.py`:

```python
"""A stand-in OpenAI-compatible server for checking the AI teacher by hand
or in the functional check. It streams a short answer that cites the first
section id in the system prompt, and sends the CORS headers a browser needs.

Run: python3 tool/fake_openai_server.py 8090
Then add a Custom provider with address http://localhost:8090/v1 and model
fake-model.
"""

import json
import re
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

CITATION = re.compile(r"\[\[([^\[\]\s<>]+)\]\]")


class Handler(BaseHTTPRequestHandler):
    def _cors(self):
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "authorization, content-type")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")

    def _json(self, status, payload):
        body = json.dumps(payload).encode()
        self.send_response(status)
        self._cors()
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_OPTIONS(self):
        self.send_response(204)
        self._cors()
        self.end_headers()

    def do_GET(self):
        if self.path.rstrip("/") == "/v1/models":
            self._json(200, {"object": "list", "data": [{"id": "fake-model"}]})
        else:
            self._json(404, {"error": {"message": "not found"}})

    def do_POST(self):
        if self.path != "/v1/chat/completions":
            self._json(404, {"error": {"message": "not found"}})
            return
        length = int(self.headers.get("Content-Length", 0))
        request = json.loads(self.rfile.read(length) or b"{}")
        system = request.get("messages", [{}])[0].get("content", "")
        ids = CITATION.findall(system)
        cite = f" [[{ids[0]}]]" if ids else ""
        text = (
            f"Good question. The answer is in this section.{cite}\n\n"
            "Beyond this lesson: many languages work this way."
        )
        self.send_response(200)
        self._cors()
        self.send_header("Content-Type", "text/event-stream")
        self.send_header("Cache-Control", "no-cache")
        self.end_headers()
        for piece in re.findall(r"\S+\s*", text):
            chunk = {"choices": [{"delta": {"content": piece}}]}
            self.wfile.write(f"data: {json.dumps(chunk)}\n\n".encode())
            self.wfile.flush()
            time.sleep(0.05)
        self.wfile.write(b"data: [DONE]\n\n")
        self.wfile.flush()


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8090
    ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()
```

- [ ] **Step 2: Check it quickly**

Start it in the background (`python3 tool/fake_openai_server.py 8090`), then run:
`curl -sN -X POST localhost:8090/v1/chat/completions -H 'content-type: application/json' -d '{"messages":[{"role":"system","content":"x [[a.b]]"}]}'`
Expected: `data:` lines whose pieces together contain `[[a.b]]`, then `data: [DONE]`. Stop the server afterwards.

- [ ] **Step 3: Write the setup guide**

`docs/ai-teacher-setup.md`:

```markdown
# Setting up the AI teacher

The AI teacher is optional. It answers your own questions about a lesson
section, using the lesson and its teacher notes, and links to the sections
it used. Set it up in **Settings → AI teacher**.

Your key is stored in this browser only, and sent only to the provider you
chose. Turn off "Remember this key" to enter it again each visit.

## Free or cheap options

| Provider | What you need |
|---|---|
| Google Gemini | A free key from Google AI Studio (aistudio.google.com/apikey) |
| OpenRouter | A free account and key; pick a model ending in `:free` |
| Groq | A free key from console.groq.com |
| Anthropic | A paid key; Haiku is the cheapest model |
| OpenAI | A paid key |

## On your own computer

The browser only lets the app talk to a local server that allows it.

- **Ollama**: start it with `OLLAMA_ORIGINS="*" ollama serve` (or set
  `OLLAMA_ORIGINS` to this site's address), pull a model, then choose
  Ollama and Fetch models.
- **LM Studio**: start the local server and turn on "Enable CORS".
- **llama.cpp**: `llama-server` allows browser requests by default.

## GGUF models from Hugging Face

Choose **Add a GGUF model from Hugging Face**, paste a repo id such as
`bartowski/Llama-3.2-3B-Instruct-GGUF`, pick a file (Q4_K_M is a good
start), and run the command the app shows:

- Ollama: `ollama pull hf.co/<repo>:<quant>`
- llama.cpp: `llama-server -hf <repo>:<quant> --port 8080`

Then use **Test** in Settings to check it answers.

## If it doesn't answer

The message under the question says what went wrong: a rejected key, a
rate or free-tier limit, a model name the provider doesn't know (use Fetch
models), or a local server that isn't running or doesn't allow this site.
```

- [ ] **Step 4: Update the README**

In `README.md`'s Features list, after the "A teacher that works offline" bullet, add:

```markdown
- **An AI teacher, if you want one.** In Ask the teacher, type your own
  question about a section. The answer comes from the lesson and its
  teacher notes, links to the sections it used, and marks anything beyond
  the lesson. Use a paid key (Anthropic, OpenAI), a free tier (Gemini,
  OpenRouter, Groq), or a model on your own computer (Ollama, LM Studio,
  or a GGUF model from Hugging Face). Keys stay in your browser. See
  [docs/ai-teacher-setup.md](docs/ai-teacher-setup.md).
```

In the Status section, delete the "Planned: an optional AI teacher…" bullet (it's built) and keep the others.

- [ ] **Step 5: Final checks**

Run: `flutter test && flutter analyze && dart run tool/verify_snippets.dart`
Expected: all tests pass; no issues; snippets unchanged (Rust may SKIP locally without rustc).

- [ ] **Step 6: Commit**

```bash
git add tool/fake_openai_server.py docs/ai-teacher-setup.md README.md
git commit -m "docs: AI teacher setup guide and a stand-in server for checks"
```

- [ ] **Step 7: Functional check (the controller runs this, not the task implementer)**

Dispatch the functional-verifier:
1. Build web, serve `build/web`, and start `tool/fake_openai_server.py`.
2. In Settings, add a Custom provider (`http://localhost:8090/v1`, model `fake-model`) and run Test connection.
3. Open a lesson section's Ask the teacher and ask a question.
4. Confirm the streamed answer, the citation chip (tapping it scrolls to the section), the Beyond box and the disclaimer.
5. Try the GGUF picker against the real Hugging Face API with `bartowski/Llama-3.2-1B-Instruct-GGUF` (a read-only public request).
6. Check there are no console errors.
