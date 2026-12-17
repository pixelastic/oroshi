Write a ZSH script that reads its arguments with `zparseopts`.

The script is run as `zsh answer.zsh <arguments>`. It reads these options:

- `-a`, `-b` and `-c` are flags. Each one is optional, but at least one of the
  three must be present
- `-z` is a flag. It is allowed, except when `-b` is present: `-b` and `-z`
  together are forbidden
- `-t value` takes a value and can be repeated. The script prints one line per
  `-t`, in the order of the arguments, as `N: VALUE`. `N` is a counter that
  starts at 1. `VALUE` is the value in upper case. For example,
  `-a -t foo -t "bar baz"` prints `1: FOO` then `2: BAR BAZ`

The options can come in any order. The script receives no other argument.

On any violation of the rules, the script prints an error message on stderr,
prints nothing on stdout, and exits with code 2. Otherwise it prints only the
`-t` lines on stdout, nothing on stderr, and exits with code 0.

Answer with the code of the script only. Do not add any text before or after it.
