# Add a provider or a model

Terms are defined in [GLOSSARY.md](./GLOSSARY.md). Every step below edits the
source configuration, `llm.jsonc`, unless it says otherwise.

## Add a model to an existing provider

1. Nothing is required. Any model identifier of the provider works as
   `provider/model`, for example `huggingface/org/name`.
2. Optional: add the model to the catalog, `__data/models.jsonc`, under its
   provider, so that `llm-model-list` shows it with its price, speed and
   quality. See "Rebuild the Catalog" below for the fields.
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
    "vendor": "acme-labs",
    "price": {
      "perMillionTokens": { "input": 0.2, "output": 0.6, "cachedInput": null },
      "prompt": null
    },
    "speed": { "prompt": null },
    "quality": { "prompt": null, "commit": null },
    "reliability": { "prompt": null },
    "hidden": false
  }
}
```

- `vendor` is who trained the model, whichever provider hosts it, as a non-empty
  lowercase string. It is not the provider: `together` hosts models whose vendor
  is `zai` or `deepseek`.
- `price.perMillionTokens` is the static price in dollars per million tokens.
  `input` and `output` are numbers. `cachedInput` is a number, or `null` when
  the provider has none.
- `price.prompt`, `speed.prompt`, `quality.prompt`, `reliability.prompt` and
  `quality.commit` are measured by `llm-model-benchmark` and
  `llm-model-benchmark-commit`. Start them at `null`, never a guess.
  `price.prompt` is the cost in dollars of one suite pass, and `speed.prompt` is
  its duration in seconds. `reliability.prompt` is the share of the calls of one
  suite pass that ran to the end.
- `hidden` is `true` to keep the model out of `llm-model-list` unless `--all` is
  passed.
- Every key is required, even when its value is `null`, except `reliability`,
  which defaults to `null`.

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
- Groq and Anthropic prices: the pricing page of each provider.
- Umans models and prices: `GET https://api.code.umans.ai/v1/models/info`. Leave
  out the aliases `umans-coder` and `umans-flash`.

### Measured values

`llm-model-benchmark` and `llm-model-benchmark-commit` fill `price.prompt`,
`speed.prompt`, `quality.prompt`, `reliability.prompt` and `quality.commit`.
Never edit them by hand. `llm-model-benchmark` also writes the `fingerprint` of
the entry.
