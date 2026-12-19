# Commit fixtures

Ten frozen inputs for the commit message benchmark. Each folder holds:

- `input.txt`: the exact prompt and diff that the commit workflow sent to the
  Models
- `reference.txt`: the commit message of Sonnet, without its front matter

`loadCommitFixtures()` reads them in the order of the folders.

## Snapshot

The fixtures are a snapshot, and nothing here follows the live commit prompt.
`prompt.txt` is the frozen copy of the commit-writer instructions that the
records used (2 to 4 December 2026). Every `input.txt` starts with it. A later
change to the live prompt in `git/commit/__prompts/` does not change the bench.
Do not edit these files, and do not reformat them.

The files use the `.txt` extension so that Markdown tooling leaves them as they
are.

## Selection

The ten fixtures come from the 73 shadow records of
`~/local/state/commit-shadow/`. The selection keeps records with a full diff (no
`git diff --stat` fallback), no French text and no redaction marker, and a
reference message that is correct.

Sizes follow the length of `input.txt` (1 KB is 1000 characters): small is under
3 KB, medium under 9 KB and large from 9 KB.

| Id                               | Size    | Kind     | Reference message                                                             |
| -------------------------------- | ------- | -------- | ----------------------------------------------------------------------------- |
| `01-kitty-tab-var-test`          | 2.4 KB  | tests    | test(kitty-tab-create): verify --var is not forwarded to kitty-remote launch  |
| `02-mic2txt-autocorrect`         | 1.9 KB  | config   | feat(mic2txt): add autocorrect entry for "iKoo" to "Haiku"                    |
| `03-claude-session-retention`    | 2.0 KB  | config   | feat(claude): extend session retention to 90 days and slow statusline refresh |
| `04-img-resize-compressed-mark`  | 4.8 KB  | bug fix  | fix(img-resize): clear compressed mark after resizing an image                |
| `05-make-webhook-type`           | 4.3 KB  | refactor | refactor(make): extract webhook type constant into shared module              |
| `06-ralph-cache-ttl`             | 4.7 KB  | feature  | feat(ralph): set 5 minute prompt cache TTL for Claude sessions                |
| `07-readcards-parametrize`       | 4.0 KB  | tests    | refactor(scanner): parametrize readCards unread-card error tests              |
| `08-dl-cancel-batch-pid`         | 9.3 KB  | bug fix  | fix(dl-cancel): kill only the item process when cancelling a Batch download   |
| `09-scanner-unreadable-cards`    | 10.9 KB | feature  | feat(scanner): fail scan when too many cards on a page are unreadable         |
| `10-make-webhook-enable-disable` | 9.2 KB  | feature  | feat(make): add webhook enable and disable commands                           |

The fixtures come from three repositories: `oroshi` (01, 03 to 06, 08 and 10),
`.oroshi` (02) and `auctioneer` (07 and 09).

## Secrets

A test runs the secret redaction of the commit workflow on every `input.txt` and
scans it for long tokens, e-mail addresses, keys with a known prefix and private
keys. A fixture that fails is replaced by another record.
