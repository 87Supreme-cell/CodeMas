# AI teacher: your own questions, any provider

Status: approved design, 2026-09-29
Scope: the second half of Part C. The offline teacher (first half) is
unchanged; this adds free-text questions answered by an AI model the
learner chooses: a paid API, a free tier, or a model running on their own
machine, including GGUF models from Hugging Face.

## Decisions

| Question | Decision |
|---|---|
| How a provider is chosen | Presets (Anthropic, OpenAI, Google Gemini, OpenRouter free models, Groq, Ollama, LM Studio, Hugging Face GGUF) plus Custom OpenAI-compatible |
| How the app talks to providers | Directly from the browser, two adapters: OpenAI-compatible chat completions, and Anthropic Messages. No server of ours |
| Anthropic models | `claude-haiku-4-5` by default, `claude-sonnet-5` offered; thinking off (short, grounded answers) |
| GGUF from Hugging Face | Through a local runtime (Ollama or llama.cpp's `llama-server`), not in the browser |
| What the AI answers from | Notes first: the section, its teacher notes, the lesson's section list and the Library reading key. Anything beyond is labelled "Beyond this lesson". Off-topic questions are declined |
| Where learners ask | In the Ask the teacher sheet, under the offline notes; a short chat (10 turns) cleared when the sheet closes |
| Keys | Saved in this browser by default, with a session-only toggle, Forget key, and a plain warning; sent only to the chosen provider |
| Content schema | Unchanged. The AI teacher reads existing lessons, notes and guides |
| Not in this version | In-browser GGUF inference, saving chats, AI in the quiz or tutor sessions, Sign in with Google |

## Providers

A preset is data: `id`, `name`, `adapter` (`openAiCompatible` or
`anthropic`), `baseUrl`, `needsKey`, `suggestedModels`, `setupTip`,
`helpUrl`, `isLocal`.

| Preset | Adapter | Base URL | Key | Model |
|---|---|---|---|---|
| Anthropic | anthropic | `https://api.anthropic.com` | yes | `claude-haiku-4-5` (default), `claude-sonnet-5` |
| OpenAI | openAiCompatible | `https://api.openai.com/v1` | yes | a current small model, confirmed when building; Fetch models |
| Google Gemini | openAiCompatible | `https://generativelanguage.googleapis.com/v1beta/openai` | yes (free tier) | a current Flash model; Fetch models |
| OpenRouter (free models) | openAiCompatible | `https://openrouter.ai/api/v1` | yes (free account) | a `:free` model; Fetch models filtered to `:free` |
| Groq | openAiCompatible | `https://api.groq.com/openai/v1` | yes (free tier) | Fetch models |
| Ollama | openAiCompatible, local | `http://localhost:11434/v1` | no | Fetch models |
| LM Studio | openAiCompatible, local | `http://localhost:1234/v1` | no | Fetch models |
| Hugging Face GGUF | openAiCompatible, local | set by the runtime chosen | no | the GGUF file picked |
| Custom | openAiCompatible | typed | optional | typed or fetched |

Suggested default model ids for OpenAI, Gemini, OpenRouter and Groq are
checked against each provider's model list when implemented; the model
field is always editable and Fetch models fills a picker.

### Settings: AI teacher section

- Lists saved providers; one is active (radio). Each row: name, model,
  Test connection, Edit, Forget key (when one is saved), Remove.
- **Add provider**: pick a preset or Custom, then model, key (only when the
  preset takes one), base URL (local and Custom; prefilled). "Remember this
  key" is on by default; off keeps the key in memory for this visit only.
- One line under the key field: "Your key is stored in this browser and sent
  only to <provider>."
- Local presets show their setup tip: Ollama needs `OLLAMA_ORIGINS` to allow
  this site; LM Studio needs "Enable CORS" in its server settings;
  `llama-server` needs no extra flag.
- **Test connection** sends a one-word request and reports success or the
  plain-language error (see Errors).
- **Fetch models** lists the provider's models into a picker.

### Hugging Face GGUF flow

1. The learner pastes a repo id (for example
   `bartowski/Llama-3.2-3B-Instruct-GGUF`).
2. The app reads the repo's file list from the public Hugging Face API and
   shows each `.gguf` file with its quant and size. Q4_K_M, when present, is
   marked as a good start; files over 8 GB are marked as needing a strong
   machine. Split files (`-00001-of-0000N`) show as one entry.
3. The learner picks a runtime and the app shows one command with a Copy
   button:
   - Ollama: `ollama pull hf.co/<repo>:<quant>`; the model name is
     `hf.co/<repo>:<quant>` and the base URL `http://localhost:11434/v1`.
   - llama.cpp: `llama-server -hf <repo>:<quant> --port 8080`; the base URL
     is `http://localhost:8080/v1`.
4. Save fills the provider in; Test connection confirms the server is up.

Errors: repo not found, a repo with no GGUF files, network failure; each
shown in words on the picker.

## Asking a question

### Context sent with each question

Built by `GroundingBuilder`, scoped to the section so it fits small local
models (target under 4,000 tokens, estimated at 4 characters per token):

- The current section: title, body, its code (each section holds one
  example) and the CI-verified expected output. For a findMistake section, the snippet only until the learner
  has answered the round; after that, also the planted mistake and the
  fix. Before the answer, the prompt adds a rule: give hints, never name
  the line or the mistake (the same limit the offline hints follow).
- That section's teacher notes: hints, walkthrough, mistakes, questions.
- The lesson's section list: id and title of every section.
- The learner's language Library reading key: every section with its id.
- The chat so far, at most 10 turns.

When over the target, the builder drops, in order: the reading key's code,
the walkthrough, the learner questions, then the reading key itself. The
current section (text, code, output) and its id are never dropped.

### System prompt rules

- Answer from the material given; cite each source as `[[section-id]]`.
- Put anything not in the material in a paragraph starting
  `Beyond this lesson:`.
- Decline questions not about code or learning, in one friendly sentence.
- Never state what a program prints unless quoting the verified output
  given.
- Short answers, beginner level, plain text; code in backticks or fenced
  blocks.

### Showing the answer

`AnswerParser` splits the reply into segments: text, fenced code, and a
Beyond box (a paragraph starting `Beyond this lesson:`). Each `[[id]]` is
checked against the ids that were sent: a valid one becomes a chip ("See:
<section title>") that scrolls to that lesson section or opens that Library
guide; an unknown one is removed. Every answer carries the
line "AI answer. It can be wrong; the lesson is the source of truth."

The reply streams in, with Stop. A provider or proxy that does not stream
is handled by reading the whole reply. After 10 turns the box says the chat
is full and offers Start over.

With no active provider, the ask box is replaced by a card: "Set up an AI
teacher in Settings" with a button there.

### Errors

| Case | Message idea |
|---|---|
| 401 / 403 | The key was rejected; check it in Settings |
| 404 on the model | That model isn't available; try Fetch models |
| 429 | Rate or free-tier limit; try again in N seconds when given |
| Network failure, local preset | Can't reach <runtime>: is it running, and does it allow this site (setup tip)? |
| Network failure, cloud | Can't reach <provider>; check your connection |
| Timeout (60 s with no data) | The model took too long |
| Unreadable reply | The provider sent something unexpected |

The offline notes above the chat keep working in every case.

## Code structure

Follows the existing layers (`Result`, `Command`, abstract repositories,
`config/dependencies.dart`); `test/architecture/layering_test.dart` keeps
applying.

- **Domain** (`lib/domain/models/`, pure Dart): `ProviderPreset` and the
  preset table, `AiProvider`, `ChatTurn`, `AiError` (sealed:
  `keyRejected`, `modelNotFound`, `rateLimited(retryAfter)`,
  `unreachable(isLocal)`, `timeout`, `badResponse`), `GroundingBuilder`,
  `AnswerParser` and its segment types, `GgufFile`. `AiError` also has
  `notSetUp` and `keyMissing` for a question asked with no usable provider.
- **Data**:
  - `lib/data/services/ai/`: `ChatClient` (interface: `streamReply`,
    `listModels`; Test connection is a one-word `streamReply` run by the
    provider repository), `OpenAiCompatibleClient`,
    `AnthropicClient`, `SseDecoder`, `HuggingFaceGgufService`.
  - `lib/data/repositories/ai_provider/`: `AiProviderRepository` (saved
    providers and the active id in `shared_preferences`; keys kept apart,
    and session-only keys in memory).
  - `lib/data/repositories/ai_teacher/`: `AiTeacherRepository.ask` (build
    grounding, pick the client, stream text or an `AiError`).
- **UI**: Settings AI teacher section, Add provider sheet and GGUF picker
  (`lib/ui/settings/`); the ask box and chat in the help sheet
  (`lib/ui/teacher/`) with `AskViewModel`.
- **Packages**: `http`; `fetch_client` so replies stream on the web (the
  default browser client buffers the whole response).

Anthropic requests send `x-api-key`, `anthropic-version: 2023-06-01` and
`anthropic-dangerous-direct-browser-access: true`, `stream: true`, and a
`max_tokens` of 1,024.

## Testing

No test touches a real network or a real key.

- Unit: `SseDecoder` (events split across chunks, comments, `[DONE]`); both
  clients against `MockClient` (streaming, non-streaming fallback, each
  status mapped to its `AiError`); `HuggingFaceGgufService` against fake
  API replies (quant parsing, split files, sizes); `GroundingBuilder`
  (ids, trimming order, never dropping the current section); `AnswerParser`
  (valid and unknown citations, Beyond box, code blocks);
  `AiProviderRepository` (remembered and session-only keys, active
  provider, remove).
- View models: streaming, Stop, turn limit, errors, the no-provider card.
- Widget flows: add a preset provider and test it; the GGUF picker end to
  end; ask in the help sheet with a fake client and tap a citation chip.
- Functional check before push: the built app against a small local fake
  OpenAI-compatible server that streams and sends CORS headers, in a real
  browser.
- Manual: the owner tries Ollama and one cloud key in the running app.
  Keys are never written to the repo.
