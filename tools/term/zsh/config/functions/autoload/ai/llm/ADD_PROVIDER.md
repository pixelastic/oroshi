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
  "upstream": "https://api.acme.example",
  "secret": "ACME_API_KEY",
  "apiPath": "v1",
  "protocol": "openai",
  "knownModels": ["acme-chat-1"]
}
```

- `upstream` is the API root, without `apiPath`. `secret` is the name of the
  secret that holds the key. `getApiAccess` returns the upstream and the
  `secret-read` value, which is a phantom in the sandbox that the nono proxy
  swaps for the key.
- `apiPath` is the path of the API after the base URL of the service. The
  `openai` adapter appends `/chat/completions`.
- `protocol` is `openai` for any provider that speaks the OpenAI chat
  completions format. No new code is needed.
- `knownModels` (optional) lists the models that `llm-model-list` shows. The
  command accepts any other identifier too, and sends it to the provider as is.

`llm.jsonc` has a syntax check. An invalid provider fails on each call with a
message that names the faulty key.

### 2. Add the route and the secret

The key never goes in `llm.jsonc`. Add a concern to the nono profile,
`$OROSHI_ROOT/private/tools/term/sandbox/config/profiles/src/concerns/api/<name>.jsonc`,
listed in `build.include` of `profile.jsonc`, then run `sandbox-build`. Copy
`notion.jsonc`, and replace the names:

```jsonc
// command_policies.credentials: the secret, decrypted outside the sandbox
"acme": {
  "type": "ambient",
  "source": {
    "type": "command",
    "command": "/usr/bin/age",
    "args": ["--decrypt", "--identity", "${HOME}/.age/oroshi.key", "${HOME}/.oroshi/private/secrets/ACME_API_KEY.age"]
  }
},
// command_policies.commands["secret-read-mediated"].intercept: the phantom
{ "args": ["ACME_API_KEY"], "action": { "type": "capture_credential", "credential": "acme" } },
// network.credentials: add "acme_phantoms"
// network.custom_credentials:
"acme_phantoms": {
  "upstream": "https://api.acme.example",
  "redeem_phantoms": ["acme"]
}
```

- `upstream` is the API root, without `apiPath`. It is the same value as in
  `llm.jsonc`.
- The secret name in `args` and in the `.age` file is the name given to
  `secret-write`, and the `secret` of the provider.
- In the sandbox, `secret-read` returns a phantom. The proxy swaps it for the
  key in any header of a request to `upstream`, so the provider header
  (`Authorization`, `x-api-key`) needs no setting.
- Never add a `credential_key` or a `credential_capture`, and never name a route
  after a service nono knows (`anthropic`, `openai`). nono would set
  `ANTHROPIC_BASE_URL` or `OPENAI_BASE_URL` and redirect other tools. Suffix the
  name instead, like `openai_phantoms`.
- For a second account of a provider, add a second secret, a second credential
  and a second provider, like `anthropic_second`. Both credentials go in the
  `redeem_phantoms` of the one route of the host.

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
