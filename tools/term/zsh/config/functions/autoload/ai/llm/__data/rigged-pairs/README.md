# Rigged pairs

Ten pairs to validate the judge of commit messages (`judgePair`). Each folder
holds:

- `diff.txt`: a small change, as a diff
- `good.txt`: a commit message that is accurate, clear and a well formed
  Conventional Commit
- `bad.txt`: a deliberately bad message for the same change. The flaw differs
  from pair to pair: vague, wrong type, wrong scope, overclaiming, not a
  Conventional Commit, reversed meaning

The pairs are in English, like everything sent to the judge. They are small and
made up, unlike the [commit fixtures](../commit-fixtures/README.md).

## Validate the judge

`llm-judge-validate` asks the real judge (Claude Opus, `anthropic` Provider)
about every pair, once with the good message shown first and once with the bad
message shown first. It prints one line per pair, then the total cost. It exits
with 1 if the judge picked a bad message even once or answered with something
other than `A` or `B`.

```sh
llm-judge-validate
```

It needs the Anthropic secret that `llm-prompt` uses, and it costs about 20 Opus
calls. Run it by hand, before the first benchmark of commit messages, and again
after any change of the judge prompt in `__lib/askJudge.js`. The tests never
call a real Model.
