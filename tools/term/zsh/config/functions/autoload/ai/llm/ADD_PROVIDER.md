# Add a provider or a model

Terms are defined in [GLOSSARY.md](./GLOSSARY.md). Every step below edits the
source configuration, `llm.jsonc`, unless it says otherwise.

## Add a model to an existing provider

1. Nothing is required. Any model identifier of the provider works as
   `provider/model`, for example `huggingface/org/name`.
2. Optional: add the model to the catalog, `__data/models.jsonc`, under its
   provider, so that `llm-model-list` shows it with its price, quality and
   speed. See "Rebuild the Catalog" below for the fields.
3. Optional: point a provider alias, a global alias or the default to it.
4. Run the real call of step 5 below.

## Add an OpenAI-compatible provider

Take a hypothetical provider `acme`, with the API at
`https://api.acme.example/v1` and the model `acme-chat-1`.

### 1. Add the provider to `llm.jsonc`

```jsonc
"acme": {
  "upstream": "https://api.acme.example",
  "secret": "ACME_API_KEY",
  "apiPath": "v1",
  "protocol": "openai"
}
```

- `upstream` is the API root, without `apiPath`. `secret` is the name of the
  secret that holds the key. In the sandbox, `secret-read` returns a phantom
  that the nono proxy swaps for the key.
- `apiPath` is the path of the API after the base URL of the service. The
  `openai` adapter appends `/chat/completions`.
- `protocol` is `openai` for any provider that speaks the OpenAI chat
  completions format. No new code is needed.
- The command accepts any model identifier, and sends it to the provider as is.
  The catalog only decides which models `llm-model-list` shows.

`llm.jsonc` has a syntax check. An invalid provider fails on each call with a
message that names the faulty key.

### 2. Add the route and the secret

The key never goes in `llm.jsonc`. Follow "Add an API key" in
[the sandbox documentation](../../../../../../../../private/tools/term/sandbox/__docs/README.md)
to route the provider through the sandbox and store the key. Use the secret name
of the provider, `ACME_API_KEY` here, then store the key:

```zsh
secret-write ACME_API_KEY
```

A missing key fails with
`Unknown secret ACME_API_KEY, set it with: secret-write ACME_API_KEY`.

### 3. Add the models to the catalog

Add the models of the provider to `__data/models.jsonc`, under the provider
name. Without an entry, `llm-model-list` shows no model of this provider, except
those with an alias:

```jsonc
"acme": {
  "acme-chat-1": {
    "price": { "input": 0.2, "output": 0.6, "cachedInput": null },
    "quality": 32,
    "speed": 120,
    "variant": "Acme Chat 1 (Non-reasoning)"
  }
}
```

- `price` is in dollars per million tokens. `input` and `output` are numbers.
  `cachedInput` is a number, or `null` when the provider has none.
- `quality`, `speed` and `variant` come from Artificial Analysis. Use `null` for
  each value that is not available, never a guess.
- Every key is required, even when its value is `null`.

The catalog loader fails with the faulty key when an entry is malformed.

### 4. Optional: add aliases

Add the provider models to the global `aliases` to give them a short name, or
add `aliases` to the provider for `acme/small`:

```jsonc
"aliases": { "small": "acme-chat-1" }
```

Set `default` to an alias or a `provider/model` path to make it the model used
when no model is given.

### 5. Check with one real call

Run a real call. Tests never call a model, so this is the only proof that the
URL, the key and the model name work:

```zsh
llm-prompt --model acme/acme-chat-1 "What is 2+2?"
```

A text reply means the provider works. The error messages tell what to fix:

| Message                                       | Fix                                         |
| --------------------------------------------- | ------------------------------------------- |
| `Unknown provider "acme"`                     | The provider is not in `llm.jsonc`          |
| `Unknown secret ACME_API_KEY, ...`            | The secret is not stored                    |
| `Invalid configuration (...)`                 | The provider entry has a bad or empty key   |
| An HTTP error with the message of the service | The URL, the key or the model name is wrong |

## Add a provider with another protocol

When the provider does not speak the `openai` protocol, write an adapter. Use
`__lib/adapters/anthropic/` as the model.

1. Create `__lib/adapters/<protocol>/` with `buildRequest.js`, `parseReply.js`
   and an `index.js` that exports both.
   - `buildRequest({ provider, baseUrl, model, apiKey, system, prompt })`
     returns `{ url, headers, body }`. It builds the URL from `baseUrl` and
     `provider.apiPath`, and puts `apiKey` in the header the provider expects.
   - `parseReply(response)` returns the reply text, and throws when there is
     none.
2. Add the adapter to the `ADAPTERS` map in `__lib/llmPrompt.js`.
3. Add the protocol name to `PROTOCOLS` in `__lib/loadConfig.js`.
4. Write the adapter tests in `__lib/adapters/<protocol>/__tests__/`, with
   mocked responses.
5. Add the provider to `llm.jsonc` with the new `protocol`, then run the final
   call of step 5 above.

## Rebuild the Catalog

There is no refresh script. Someone edits `__data/models.jsonc` by hand. The
header of the file is the source of truth for the steps and the sources. This
section summarizes them.

### Sources

- Together price and context: `GET https://api.together.ai/v1/models`.
- Serverless chat models of Together: <https://www.together.ai/models> (category
  Chat, tag Serverless). A one-token call confirms that a model answers. Leave
  out the models that need third-party data sharing.
- Quality, speed, and the price of Groq and Anthropic models: the Artificial
  Analysis free API,
  `GET https://artificialanalysis.ai/api/v2/language/models/free` (5 pages).

The sandbox concern `artificial_analysis` lets the sandbox reach the Artificial
Analysis API.

### Variant rule

- A reasoning model takes its `Max` variant, or its default variant when there
  is no `Max`.
- A non-reasoning model takes its `Non-reasoning` variant.
- Without a match, `quality` stays `null`. Never guess a score.

Write the name of the chosen entry in `variant`, so that someone can audit it.

### Attribution

Artificial Analysis requires a credit for its data. Keep this line in the header
of `models.jsonc`, and update the date of the build in its first line:

```text
Quality and speed data provided by Artificial Analysis, https://artificialanalysis.ai/
```
