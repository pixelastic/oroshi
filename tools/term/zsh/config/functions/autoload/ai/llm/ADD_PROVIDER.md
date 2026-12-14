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
  "service": "acme",
  "apiPath": "v1",
  "protocol": "openai",
  "knownModels": ["acme-chat-1"]
}
```

- `service` is the name of the route in the nono profile (see step 2).
  `getApiAccess` resolves it to the base URL and the key.
- `upstream` and `secret` (optional) replace the route lookup. A provider that
  has them gets the API root and the `secret-read` value of `secret`, in and out
  of the sandbox, without a route named in `service`. The Anthropic provider
  works this way: its `anthropic_phantoms` route holds no key, and the sandbox
  swaps the phantom that `secret-read` returns.
- `apiPath` is the path of the API after the base URL of the service. The
  `openai` adapter appends `/chat/completions`.
- `protocol` is `openai` for any provider that speaks the OpenAI chat
  completions format. No new code is needed.
- `knownModels` (optional) lists the models that `llm-model-list` shows. The
  command accepts any other identifier too, and sends it to the provider as is.

`llm.jsonc` has a syntax check. An invalid provider fails on each call with a
message that names the faulty key.

### 2. Add the route and the secret

The key never goes in `llm.jsonc`. Add a route to the nono profile,
`$OROSHI_ROOT/private/tools/term/sandbox/config/profiles/src/concerns/api/<name>.jsonc`,
listed in `build.include` of `profile.jsonc`, then run `sandbox-build`:

```jsonc
// network.credentials: add "acme"
// network.custom_credentials:
"acme": {
  "upstream": "https://api.acme.example",
  "credential_key": "cmd://acme",
  "env_var": "ACME_API_KEY",
  "inject_header": "Authorization",
  "credential_format": "Bearer {}"
},
// credential_capture:
"acme": {
  "command": ["/home/tim/.oroshi/private/secrets/bin/secret-read", "ACME_API_KEY"]
}
```

- `upstream` is the API root, without `apiPath`.
- `inject_header` and `credential_format` tell how the provider wants its key.
  Anthropic uses the header `x-api-key` with the format `{}`.
- `env_var` is the route name in upper case, followed by `_API_KEY`.
- `command[0]` is the absolute path of `secret-read`, in the main checkout. nono
  runs it outside the sandbox, and refuses a bare name found in a folder the
  sandbox can write to.
- The secret name in `credential_capture` is the name given to `secret-write`.
  It can differ from `env_var`: the route `auctioneer_anthropic` captures
  `ANTHROPIC_API_KEY_PERSO`.
- Never name a route `anthropic` or `openai`. In the sandbox, nono would set
  `ANTHROPIC_BASE_URL` or `OPENAI_BASE_URL` and redirect other tools. Prefix the
  name instead, like `auctioneer_anthropic`.
- For a second account of a provider, add a second route and a second provider
  that points to it, like `anthropic_second`.

Then store the key:

```zsh
secret-write ACME_API_KEY
```

A missing key fails with
`Unknown secret ACME_API_KEY, set it with: secret-write ACME_API_KEY`.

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
| `No route for acme in the nono profile`       | The route of step 2 is missing              |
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
   call of step 4 above.
