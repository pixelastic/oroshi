# Add a provider or a model

Terms are defined in [GLOSSARY.md](./GLOSSARY.md). Every step below edits the
source configuration, `llm.jsonc`, unless it says otherwise.

## Add a model to an existing provider

1. Nothing is required. Any model identifier of the provider works as
   `provider/model`, for example `huggingface/org/name`.
2. Optional: add the identifier to the `knownModels` list of the provider, so
   that `llm-model-list` shows it.
3. Optional: point a provider alias, a global alias or the default to it.
4. Run the real call of step 4 below.

## Add an OpenAI-compatible provider

Take a hypothetical provider `acme`, with the API at
`https://api.acme.example/v1` and the model `acme-chat-1`.

### 1. Add the provider to `llm.jsonc`

```jsonc
"acme": {
  "baseUrl": "https://api.acme.example/v1",
  "apiKeyEnv": "ACME_API_KEY",
  "protocol": "openai",
  "knownModels": ["acme-chat-1"]
}
```

- `baseUrl` is the API root. The `openai` adapter appends `/chat/completions`.
- `apiKeyEnv` is the name of the variable that holds the key.
- `protocol` is `openai` for any provider that speaks the OpenAI chat
  completions format. No new code is needed.
- `knownModels` (optional) lists the models that `llm-model-list` shows. The
  command accepts any other identifier too, and sends it to the provider as is.

`llm.jsonc` has a syntax check. An invalid provider fails on each call with a
message that names the faulty key.

### 2. Set the key variable

The key never goes in `llm.jsonc`. Export it from a key file in the private
folder of the host:

```zsh
# $OROSHI_ROOT/private/config/term/zsh/local/$HOST/acme.zsh
export ACME_API_KEY="..."
```

`llm-prompt` loads key files by name, so a new file must be added to the list in
the `for keyFile in groq.zsh anthropic.zsh` loop of `llm-prompt`. Without it,
the key is only visible in a shell that already loaded the file. A missing key
fails with `Missing API key, set ACME_API_KEY`.

### 3. Optional: add aliases

Add the provider models to the global `aliases` to give them a short name, or
add `aliases` to the provider for `acme/small`:

```jsonc
"aliases": { "small": "acme-chat-1" }
```

Set `default` to an alias or a `provider/model` path to make it the model used
when no model is given.

### 4. Check with one real call

Run a real call. Tests never call a model, so this is the only proof that the
URL, the key and the model name work:

```zsh
llm-prompt --model acme/acme-chat-1 "What is 2+2?"
```

A text reply means the provider works. The error messages tell what to fix:

| Message                                       | Fix                                         |
| --------------------------------------------- | ------------------------------------------- |
| `Unknown provider "acme"`                     | The provider is not in `llm.jsonc`          |
| `Missing API key, set ACME_API_KEY`           | The key variable is not exported            |
| `Invalid configuration (...)`                 | The provider entry has a bad or empty key   |
| An HTTP error with the message of the service | The URL, the key or the model name is wrong |

## Add a provider with another protocol

When the provider does not speak the `openai` protocol, write an adapter. Use
`__lib/adapters/anthropic/` as the model.

1. Create `__lib/adapters/<protocol>/` with `buildRequest.js`, `parseReply.js`
   and an `index.js` that exports both.
   - `buildRequest({ provider, model, apiKey, system, prompt })` returns
     `{ url, headers, body }`.
   - `parseReply(response)` returns the reply text, and throws when there is
     none.
2. Add the adapter to the `ADAPTERS` map in `__lib/llmPrompt.js`.
3. Add the protocol name to `PROTOCOLS` in `__lib/loadConfig.js`.
4. Write the adapter tests in `__lib/adapters/<protocol>/__tests__/`, with
   mocked responses.
5. Add the provider to `llm.jsonc` with the new `protocol`, then run the final
   call of step 4 above.
