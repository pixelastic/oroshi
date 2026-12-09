# Secret helpers

Use these helpers to store and read API keys and tokens, instead of exported
environment variables. Each secret is one `age`-encrypted file in the private
repository.

- `secret-read`: Print the decrypted value of a secret, without a trailing
  newline
- `secret-list`: List the stored secrets as a table, with their last write date,
  never their values
- `secret-list-raw`: List the names of the stored secrets, one per line, never
  their values
- `secret-write`: Encrypt a secret read from its second argument or stdin,
  overwriting any previous value

Names accept uppercase letters, digits and underscores only.

The helpers are scripts in `private/secrets/bin`, not autoloaded functions. They
have no `--help`. Agents do not call `secret-read`: nono captures keys itself
and injects them.
