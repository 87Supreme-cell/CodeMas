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

Ollama's default context window is small. If answers ignore the lesson,
raise it, for example `OLLAMA_CONTEXT_LENGTH=8192 ollama serve`.

Some browsers ask for permission before a website can reach `localhost`;
allow it.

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

If a provider blocks the browser from reading its error, the app can only
say it couldn't reach it.
