# Make

The commands that let a shell or an agent read and write Make (make.com)
scenarios, folders, webhooks, connections and executions. It follows the
[API glossary](../../../../../../../../../docs/api/GLOSSARY.md), and defines
only the words of this service.

This glossary defines only what is custom to Make. The base verbs (`list`,
`list-raw`, `search`, `read`, `create`, `update`, `delete`, `append`, `replace`
and `remove`) are defined in the API glossary and are not defined again here. Do
not add an entry for a base verb, even for a new command. The behavior of a
command belongs in the header of its wrapper.

## Language

### Authentication

Make is a **Key API**. Its key is the secret `MAKE_DOT_COM_API_KEY`, read with
`getApiAccess`, sent as `Authorization: Token <key>`, not `Bearer`. Another
account chosen with `--account` reads `MAKE_DOT_COM_API_KEY_<ACCOUNT>`. There is
no **Login**.

**Zone**:

The datacenter of the account, a short code such as `eu2`, which gives the host
`eu2.make.com`. It is part of the `make_phantoms` route of the nono profile, not
of the environment.

_Avoid_: region, datacenter, host

**Team**:

The Make team that holds the **Scenarios**, **Folders**, **Webhooks** and
**Connections**, identified by `MAKE_DOT_COM_TEAM_ID`. `getConfig` is its only
source, and no command takes `--teamId`.

_Avoid_: workspace, account

### Entities

**Scenario**:

An automation of Make, identified by a number. It has no **Anchor**, and has a
**Fixed schema**.

_Avoid_: workflow, automation, flow

**Folder**:

A named container of **Scenarios**, identified by a number. It has no
**Anchor**, and has a **Fixed schema**.

_Avoid_: directory, project, group

**Webhook**:

A `gateway-webhook` of the **Team**, the URL that receives incoming calls for a
**Scenario**, identified by a number. It has no **Anchor**, and has a **Fixed
schema**. A **Webhook** that no **Scenario** uses has an empty `scenarioId`.

_Avoid_: hook, endpoint, gateway

**Connection**:

The link between the **Team** and an outside service (Airtable, Slack), which
the modules of a **Scenario** use to act in that service, identified by a
number. It has no **Anchor**, and has a **Fixed schema**. It names its service
with `accountName` (`airtable2`) and shows it as `accountLabel` (Airtable). Its
`metadata` groups the read-only fields of the provider (`type`, `value`, `uid`).
No command returns a secret.

_Avoid_: account, credential, integration, auth

**Execution**:

One run of a **Scenario**, identified by a string. Its **Anchor** is
`--scenarioId`, and it has a **Fixed schema**.

_Avoid_: log, run, history

### Custom verbs

**enable**:

Puts a **Scenario** or a **Webhook** in service. Make then runs a **Scenario**
according to its **Scheduling**, and a **Webhook** accepts incoming calls.

_Avoid_: activate, start

**disable**:

Takes a **Scenario** or a **Webhook** out of service. A **Disabled** **Webhook**
refuses incoming calls.

_Avoid_: deactivate, stop, pause

**rename**:

Changes the name of a **Webhook** or a **Connection**. There is no `update` for
a **Webhook**, because the API changes only the name. There is no `update` for a
**Connection** either, because a credential must not pass through the CLI.

_Avoid_: update, edit, relabel

**verify**:

Tests a **Connection** against its service, and prints `true` when the service
accepts it, `false` otherwise. It is the only way to know that a **Connection**
still works, since `read` shows what the **Connection** holds, not its state.

_Avoid_: test, check, validate, ping

**reauthorize**:

Runs the **Authorization** again on an existing OAuth **Connection**, with
optional `--scope`. The **Connection** keeps its ID, so its **Scenarios** stay
attached. A `basic` **Connection** fails with `MAKE_CONNECTION_NOT_OAUTH`.

_Avoid_: renew, refresh, relogin

**run**:

Starts one **Execution** of an **Enabled** **Scenario** right away, and fails on
a **Disabled** one. It prints the execution ID, or with `--wait` the whole
response of Make: execution ID, status and outputs.

_Avoid_: start, trigger, execute

### Service terms

**Authorization**:

The browser flow of an OAuth **Connection**: the command asks Make for the
authorization link, opens it, waits for the user to press Enter, then runs
`verify`. The command never sees a secret, and fails with
`MAKE_CONNECTION_NOT_VERIFIED` when the service refuses the **Connection**.

_Avoid_: login, consent, grant

**Enabled**:

The state of a **Scenario** or a **Webhook** that `enable` put in service, which
Make calls `isActive` for a **Scenario** and `enabled` for a **Webhook**.

_Avoid_: active, running, on

**Disabled**:

The state of a **Scenario** or a **Webhook** that is out of service. A
**Scenario** is also **Disabled** after `create`.

_Avoid_: inactive, paused, stopped, off

**Blueprint**:

The JSON that describes the modules and the flow of a **Scenario**, given with
`--blueprint-file`.

_Avoid_: definition, flow, template

**Validation**:

The local check of a **Blueprint** that `create` and `update` run before any
request. It lists every problem at once, and fails with
`MAKE_BLUEPRINT_INVALID`. It has no bypass. Make has no validate endpoint, and
its `isinvalid` field is only known after the request.

**Alignment**:

The layout that `create` and `update` give to the modules of a **Blueprint**
before the save: one baseline, left to right, with routes stacked around their
router. It has no bypass.

**Backup**:

The file where `update` writes the previous **Blueprint** in a temporary
directory before it saves a new one.

**Rollback**:

The step where `update` sends the **Backup** back when Make marks the new
**Blueprint** as `isinvalid`. The command then fails with
`MAKE_BLUEPRINT_INVALID`, or names the **Backup** when the rollback fails.

_Avoid_: lint, verification, dry run

**Scheduling**:

The JSON that says when Make runs an **Enabled** **Scenario**, given with
`--scheduling-file`, and `on-demand` by default.

_Avoid_: schedule, cron, interval

**Trigger**:

The first module of a **Blueprint**, which says what starts the **Scenario** (a
webhook, a watch).

_Avoid_: hook, start

**Status**:

The result of an **Execution**, as Make returns it (`success`, `warning`,
`error`).

_Avoid_: state, result, outcome

**Subfolder**:

A **Folder** placed inside another **Folder**, its **Parent folder**.

_Avoid_: child folder, nested folder

**Parent folder**:

The **Folder** that holds a **Subfolder**, given with `--parentFolderId` to
`create` and `update`. A top-level **Folder** has none.

_Avoid_: parent, parent id, container

**Empty folder**:

A **Folder** with no **Scenario** and no **Subfolder**.

_Avoid_: unused folder, clean folder

## Flagged omissions

- `read` of a **Folder** returns its main fields, its **Subfolders** and its
  direct **Scenarios**, never the **Scenarios** of its **Subfolders**.
- `delete` of a **Folder** only removes an **Empty folder**, and fails with
  `MAKE_FOLDER_NOT_EMPTY` otherwise. The API alone would delete the
  **Subfolders** and move the **Scenarios** to the **Parent folder**, so the
  command checks first.
- `delete` of a **Connection** refuses a **Connection** that **Scenarios** use,
  and fails with `MAKE_CONNECTION_IN_USE`, naming their IDs. The **Scenarios**
  stop working without it. `--force` deletes it anyway.
- `create` of a **Connection** only makes an OAuth **Connection**, from
  `--service` (the `accountName` of the service), `--name` and repeatable
  `--scope`. It runs the **Authorization**, and deletes the **Connection** again
  when it fails, so no orphan stays in the **Team**. A service without OAuth
  fails with `MAKE_CONNECTION_NOT_OAUTH`: its **Connection** is created in the
  Make interface.

## Flag convention

- The ID of the entity read is positional. The **Anchors** and the filters are
  named.
- The **Anchor** stays named when the positional argument is a text query.
- Example: `make-execution-read <executionId> --scenarioId <id>`. The
  **Execution** ID is positional, and its **Anchor** `--scenarioId` is named.
- Example: `make-scenario-list "sync" --folderId 399268`. The text query is
  positional, and the filter `--folderId` is named.

## Relationships

- A **Team** holds zero or more **Scenarios**, **Folders**, **Webhooks** and
  **Connections**
- A **Connection** is used by zero or more **Scenarios**, and belongs to one
  **Team**
- A **Webhook** is used by at most one **Scenario**, and is **Enabled** or
  **Disabled**
- A **Folder** holds zero or more **Scenarios** and zero or more **Subfolders**
- A **Subfolder** has exactly one **Parent folder**
- A **Scenario** is in at most one **Folder**
- A **Scenario** has exactly one **Blueprint** and one **Scheduling**, and is
  **Enabled** or **Disabled**
- A **Blueprint** has at most one **Trigger**
- A **Scenario** has zero or more **Executions**, each with one **Status**
- Every command uses the same key, **Zone** and **Team**

## Flagged ambiguities

- "hook" is the name of a **Webhook** in the Make API (`/hooks`) — resolved: the
  concept is a **Webhook**, and `hooks` is only the path of the API. A
  **Trigger** is a different thing.
- "log" is the name of an **Execution** in the Make API — resolved: the concept
  is an **Execution**, and `logs` is only the path of the API.
- "start" and "stop" are the names of `enable` and `disable` in the Make API —
  resolved: the concepts are `enable` and `disable`, since `start` suggests an
  **Execution**.
- "scheduling" and "trigger" are not the same thing — resolved: the **Trigger**
  is a module of the **Blueprint**, and the **Scheduling** is the setting of the
  **Scenario** that says when Make runs it. A webhook **Scenario** has the
  `on-demand` **Scheduling**.
- "parent" can name several hierarchies of Make — resolved: only the **Parent
  folder** exists here, and its flag is `--parentFolderId`.

## Example dialogue

> **Dev:** "I want to run my **Scenario** every hour. Do I call
> `make-scenario-run`?" **Domain expert:** "No — `run` starts one **Execution**
> only. Give a **Scheduling** with `--scheduling-file`, then call
> `make-scenario-enable`." **Dev:** "How do I see what happened last night?"
> **Domain expert:** "Call `make-execution-list` with `--scenarioId`. Each
> **Execution** has a **Status**." **Dev:** "Can I delete the **Folder** of the
> old **Scenarios**?" **Domain expert:** "Only if it is an **Empty folder**.
> Move or delete its **Scenarios** and **Subfolders** first, or the command
> fails."
