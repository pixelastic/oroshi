# Secret helpers

Use these helpers to store and read API keys and tokens, instead of exported
environment variables. Each secret is one `age`-encrypted file in the private
repository.

- `secret-get`: Print the decrypted value of a secret, without a trailing
  newline
- `secret-list`: List the names of the stored secrets, never their values
- `secret-set`: Encrypt a secret read from its second argument or stdin,
  overwriting any previous value

Names accept uppercase letters, digits and underscores only.

If unsure about flags, run `<helper> --help`.
