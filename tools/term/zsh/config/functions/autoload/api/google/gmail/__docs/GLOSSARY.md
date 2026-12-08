# Gmail

The commands that let a shell or an agent read and interact with Gmail. It
follows the [API glossary](/docs/api/GLOSSARY.md), and defines only the words of
this service. Its words are the words of the Gmail API.

This glossary defines only what is custom to Gmail. The base verbs (`list`,
`list-raw`, `search`, `read`, `create`, `update`, `delete`, `append`, `replace`
and `remove`) are defined in the API glossary and are not defined again here. Do
not add an entry for a base verb, even for a new command. The behavior of a
command belongs in the header of its wrapper.

## Language

### Authentication

**Account**:

The Google account whose OAuth tokens a command uses. This is an **OAuth API**,
and its **Login** is `google-login`, shared with Google Docs and Google
Calendar. `--account` selects the account, and the default account is used
otherwise.

_Avoid_: profile, user

### Entities

**Thread**:

A conversation: an array of **Messages**. The `id` that the commands print as
`threadId` is the id of the **Thread**. It has no **Anchor**, and has a **Fixed
schema**. A **Thread** with one **Message** has the same id as that **Message**.

_Avoid_: mail, email, conversation

**Message**:

One e-mail inside a **Thread**, sent or received. A **Message** is not an
**Entity** of its own, and no listing prints it. A **Thread** is read as a
whole: `read` prints all its **Messages**. Only `messageId` targets a single
**Message**, for `attachment download`. `rfcMessageId` is the `Message-ID`
header of a **Message**, not its id.

_Avoid_: mail, email

`list-raw` prints the **Threads** of the inbox, as `▮` lines:
`threadId▮date▮count▮authors▮subject▮snippet▮unread▮labels`. `date` is the date
of the last **Message**, `count` the number of **Messages**, and the authors are
separated by `▯`. `labels` holds the user **Labels** of the **Thread**,
separated by `▯`, each as `color:name`, with an empty `color` for a **Label**
without color. `read` prints the names as a `labels` array. `list` colors each
name. Unread **Threads** come first, then the newest first.

**Attachment**:

A file carried by a **Message**. It is not an **Entity** of its own: `read`
lists the attachments of each **Message** (`partId`, `filename`, `mimeType`,
`size`), and `download` saves one of them. A part id is only unique inside its
**Message**, so `download` takes the `messageId`, not the `threadId`.

_Avoid_: file, document

**Draft**:

A **Message** that is written and not sent yet, saved in Gmail. It is either
new, or a reply to the last **Message** of a **Thread**. A reply **Draft** holds
only the text of the user, and no copy of the previous **Message**.

`draftId` is the id of a **Draft**. It differs from the `messageId` of the
**Message** that the **Draft** holds. `read` of a **Thread** marks each
**Message** with `isDraft` (`true` for a **Draft**) and, for a **Draft** only,
`draftId` (the id of the **Draft**). A sent or received **Message** has no
`draftId` key.

_Avoid_: unsent mail, unsent email, reply

**Label**:

A name that groups **Threads** in an **Account**. A **Label** is either a user
**Label** or a system **Label**, like `INBOX`, whose id is its name in capitals.
Commands take the name of a **Label**, never its id, because the Gmail API takes
ids only: the name is resolved with `labels.list`. It has no **Anchor** and has
a **Fixed schema**. Gmail compares the names without case.

Only user **Labels** are shown by `list-raw` and `list`.

`list-raw` prints the user **Labels** as `▮` lines:
`labelId▮name▮type▮backgroundColor▮textColor`. The colors are hexadecimal
(`#rrggbb`) and empty for a **Label** without color. Its positional argument
keeps the **Labels** whose name contains it, ignoring case. `list` colors each
name with the color of its **Label**.

_Avoid_: tag, folder, category

### Custom verbs

**`add`**:

A **Custom verb** of the `attachment` entity: adds files to a **Draft** and
keeps its **Attachments**. Of the `cc` entity: adds addresses to the Cc of a
**Draft** and keeps the others.

**`remove`**:

A **Custom verb** of the `attachment` entity: removes one **Attachment** of a
**Draft** and keeps the others. Of the `cc` entity: removes addresses from the
Cc of a **Draft**, or all of them with `--all`.

**`download`**:

A **Custom verb** of the `attachment` entity: saves one **Attachment** of a
**Message** as a local file.

**`attach`**:

A **Custom verb** of the `label` entity: adds a **Label** to a **Thread**, and
keeps its other **Labels**.

**`detach`**:

A **Custom verb** of the `label` entity: removes a **Label** from a **Thread**,
and keeps its other **Labels**.

**`archive`**:

A **Custom verb** of the `thread` entity: removes a **Thread** from the
**Inbox**.

**`unarchive`**:

A **Custom verb** of the `thread` entity: puts a **Thread** back in the
**Inbox**.

**`trash`**:

A **Custom verb** of the `thread` entity: moves a **Thread** to the trash. Gmail
purges it after 30 days. No command deletes a **Thread** for good.

**`untrash`**:

A **Custom verb** of the `thread` entity: restores a **Thread** from the trash.

**`unsubscribe`**:

A **Custom verb** of the `thread` entity: leaves the mailing list of a
**Thread**, with the one-click POST of RFC 8058. It is irreversible. A sender
without a one-click HTTPS link is not supported: the error shows its `mailto:`
address, if any.

### Service terms

**Inbox**:

The Gmail label `INBOX`. The default list of **Threads** is the **Inbox**.

_Avoid_: mailbox, folder

**Alias**:

The e-mail addresses of an **Account** that the user can send from. A reply to
all removes them from its recipients, so that the user does not reply to
themselves.

_Avoid_: identity, sender, address

## Relationships

- A **Thread** contains one or more **Messages**
- A **Message** carries zero or more **Attachments**
- The **Inbox** holds zero or more **Threads**
- An **Account** has zero or more user **Labels**, and the system **Labels**
- A **Label** groups zero or more **Threads**
- The **Inbox** is the system **Label** `INBOX`
- Every command uses the tokens of one **Account**
- An **Account** has one or more **Aliases**
- A **Draft** replies to the last **Message** of one **Thread**, or to none
- A reply **Draft** is sent from one **Alias** of the **Account**

## Flagged ambiguities

None. The words **Thread** and **Message** are the words of the Gmail API, and
`--threadId` and `--messageId` each take the id of the matching entity.
