# LLM

The `llm` domain sends text to language models from the shell. It has three
levels of use, and one source configuration that declares which models exist.

## Language

**Prompt**:

The first level of use: one user input, one text reply, and no side effect.

_Avoid_: query, completion, ask

**Agent** (planned):

The second level of use: one user input that starts a loop of tool calls and
side effects, until the model reaches an answer.

_Avoid_: bot, assistant, worker

**Chat** (planned):

The third level of use: many user inputs that share one conversation.

_Avoid_: session, thread, conversation

**Provider**:

A service that hosts models behind one API, like `groq` or `anthropic`.

_Avoid_: backend, service

**Vendor**:

The company that trained a **Model**, whichever **Provider** hosts it, like
`openai` for `groq/openai/gpt-oss-120b`. The **Catalog** stores it for each
**Model**. A **Model** absent from the **Catalog** has its **Provider** as
**Vendor**.

_Avoid_: author, maker

**Model**:

An identifier that a **Provider** accepts, like `openai/gpt-oss-120b`. The
**Catalog** lists the known ones, for display. A **Provider** accepts any other
identifier too.

_Avoid_: engine, LLM

**Catalog**:

The `__data/models.jsonc` file, the only list of **Models**. Each **Model** has
a static price, and measured values for the price, speed, quality and
**Reliability** of a prompt and the quality of a commit message. The price and
the speed are those of one **Suite pass**: dollars and seconds. `null` means not
measured yet. A **Model** flagged `hidden` stays out of the default listing. A
**Fingerprint** next to the measures of a prompt records the **Benchmark** that
made them. Someone builds the static prices by hand, and the benchmark commands
fill the measured values.

_Avoid_: model list, registry

**Alias**:

A short name that points to a **Model**, either a global one (`medium`) or one
of a **Provider** (`anthropic/small`).

_Avoid_: shortcut, nickname

**Size**:

One of the three reserved global **Alias** names: `small`, `medium` and `large`.

_Avoid_: tier, class

**Protocol**:

The wire format a **Provider** speaks: `openai` or `anthropic`.

_Avoid_: API type, format, dialect

**Adapter**:

The code that implements one **Protocol**, in the `__lib/adapters/` folder.

_Avoid_: driver, client

**Default**:

The **Model** or **Alias** used when the caller gives no **Model** and no
**Size**.

_Avoid_: fallback, preferred model

**Source configuration**:

The `llm.jsonc` file, which declares every **Provider**, **Alias** and the
**Default**.

_Avoid_: settings, registry, models file

**Champion**:

A **Model** at least twice as good as the next best **Model** below it on one
axis. The axes are `quality.prompt` and `reliability.prompt` (higher is better),
and `speed.prompt` and `price.prompt` (lower is better). The ratio is the value
of the **Champion** over the next one on the axis, inverted for the speed and
the price. A tie gives a ratio of 1. A runner-up of `0` gives an infinite ratio,
except for two zeros, which tie. A **Model** with no **Model** below it has no
runner-up, so it is no **Champion** on that axis. A **Champion** is never a
**Loser**.

_Avoid_: winner, leader

**Loser**:

A **Model** with `hidden: true` in the **Catalog**: another **Model** beats it
and it is no **Champion**. A **Model** A beats a **Model** B when A is at least
10% better than B (a ratio of at least 1.1) on all four axes: price, speed,
quality and **Reliability**. A **Model** with a `null` axis is never a **Loser**
and never beats another **Model**. A **Model** with a `reliability.prompt` of
`0` never answered, and is hidden. The quality of a commit message plays no
part.

_Avoid_: dominated, worst

**Problem**:

A task that the benchmark gives to a **Model**: a folder in `__data/problems/`
that holds the English statement, the deterministic tests and the runtime that
runs them. A **Model** answers each **Problem** 3 times, and each answer is a
run.

_Avoid_: task, exercise, challenge

**Benchmark**:

The run of all **Problems** on one **Model**, with `llm-model-benchmark`. It
writes the measured price, speed, quality and **Reliability** of a prompt in the
**Catalog**, then recomputes `hidden` for the whole **Catalog**.

The **Benchmark** saves the raw calls of its **Suite pass** in a run file,
`__data/benchmark-runs/<provider>/<model>.json`. `--recompute` derives the
measures again from the run files, without calling any **Model**.

_Avoid_: eval, test run

**Suite pass**:

One run of all **Problems**, with all their attempts, on one **Model**. It is
the unit of the measured price and speed. Per **Problem**, the measure is the
mean of the attempts. For the suite, it is the sum over the **Problems**. The
price is in dollars and the speed is in seconds.

_Avoid_: round, iteration

**Reliability**:

The share of the calls of one **Suite pass** that ran to the end, from 0 to 1. A
call fails when the **Model** is cut off at the token limit or times out. A call
cut off at the token limit is a failed run: it passes 0 tests, keeps its cost
and duration, and is never retried. The **Benchmark** keeps calling the
**Model** after it. A **Model** with a **Reliability** of `0` never answered.

_Avoid_: availability, uptime

**Fingerprint**:

A hash of the content of the **Problems** and of the attempt count, stored in a
**Catalog** entry. A measure is stale when its **Fingerprint** is absent or
differs from the current one. The list shows a stale measure in gray with a `*`
marker, and nothing recomputes by itself when the **Problems** change.

_Avoid_: hash, version

**Commit benchmark**:

The run of all **Commit fixtures** on one **Model**, with
`llm-model-benchmark-commit`. The **Model** writes a message for each fixture,
and the **Judge** compares it with the reference. The score is `(wins - losses)`
divided by the number of fixtures, from -1 to 1. It writes only `quality.commit`
in the **Catalog**, and never changes `hidden`. A failed call of the **Model**
is a loss.

_Avoid_: commit eval

**Commit fixture**:

A frozen record of the commit workflow in `__data/commit-fixtures/`: the exact
input sent to the **Models**, and the reference message of Sonnet. The fixtures
include a snapshot of the commit prompt, so a change of the live prompt does not
change them.

_Avoid_: sample, test case

**Judge**:

Claude Opus, asked to pick the better of two commit messages for a diff. It sees
them as `A` and `B`, in a random order, and never learns which one is the
reference. `judgePair` asks it twice with the order swapped: the candidate
`win`s or `loss`es only when it gets the same result both times, and every other
case is a `tie`.

_Avoid_: grader, evaluator

**Rigged pair**:

A diff with a good commit message and a deliberately bad one, in
`__data/rigged-pairs/`. `llm-judge-validate` checks that the **Judge** picks the
good message, in both orders.

_Avoid_: control, canary

## Relationships

- A **Prompt**, an **Agent** and a **Chat** differ by the number of user inputs
  and by side effects, not by the **Model**
- A **Provider** speaks exactly one **Protocol**
- A **Provider** has one or more **Models**, and zero or more **Aliases**
- A **Catalog** lists **Models** of one or more **Providers**
- A **Protocol** maps to exactly one **Adapter**, and one **Adapter** serves
  many **Providers**
- A **Size** is exactly one global **Alias**, and a **Provider** may define the
  same three names as its own **Aliases**
- The **Source configuration** has exactly one **Default**
- An **Alias** never points to another **Alias** of the same level

## Flagged ambiguities

- "model" meant both the full path `groq/openai/gpt-oss-120b` and the part after
  the **Provider**, `openai/gpt-oss-120b` — resolved: the code calls the first a
  path and the second the **Model**
- `groq/medium` does not resolve, because Groq has no provider **Aliases** —
  resolved: use the global **Alias** `medium`

## Example dialogue

> **Dev:** "I want `llm-prompt --large` to use Opus." **Domain expert:**
> "`large` is a **Size**, so it is a global **Alias**. Point it to
> `anthropic/claude-opus-5-5` in the **Source configuration**, or to
> `anthropic/large`, which is an **Alias** of the **Provider**."

> **Dev:** "Can the global **Alias** `large` point to the global **Alias**
> `medium`?" **Domain expert:** "No. A global **Alias** points to a
> `provider/model` path, and `medium` is not a **Provider**."
