# Google Slides

The commands that let a shell or an agent read Google Slides. It follows the
[API glossary](/docs/api/GLOSSARY.md), and defines only the words of this
service.

This glossary defines only what is custom to Google Slides. The base verbs
(`list`, `list-raw`, `search`, `read`, `create`, `update`, `delete`, `append`,
`replace` and `remove`) are defined in the API glossary and are not defined
again here. Do not add an entry for a base verb, even for a new command. The
behavior of a command belongs in the header of its wrapper.

## Language

### Authentication

**Account**:

The Google account whose OAuth tokens a command uses. This is an **OAuth API**,
and its **Login** is `google-login`, shared with Gmail, Google Calendar, Google
Docs and Google Sheets. `--account` selects the account, and the default account
is used otherwise.

_Avoid_: profile, user

### Entities

**Deck**:

A Google Slides presentation, identified by an ID found in its URL. It has no
**Anchor**, and has a **Fixed schema**. Its commands accept the URL or the ID.

_Avoid_: presentation, slideshow, file

**Slide**:

One page of a **Deck**. Its **Anchor** is the **Deck**, given as the positional
argument. It has a **Fixed schema**. A **Slide** is selected by its
**slideIndex**, or by its **slideId**.

_Avoid_: page, frame

### Service terms

**Element**:

What a **Slide** contains: a text, an image, a shape, a table, a line, a video
or a group. Its **elementId** is the object ID of the API. Its `position` is
`{ x, y }` and its `size` is `{ width, height }`, in points. Its `type` names
the sub-key that carries its own fields.

_Avoid_: object, page element, widget

**slideIndex**:

The position of a **Slide** in its **Deck**. It is 1-based everywhere in the
syntax of the commands, and converted to the 0-based index of the API only at
the call.

_Avoid_: position, number, order

**slideId**:

The object ID of a **Slide**. The `#slide=id.<objectId>` of a **Deck** URL
carries it.

_Avoid_: pageId, objectId

**isSkipped**:

Whether a **Slide** is skipped in the presentation mode.

_Avoid_: hidden, disabled

**Title**:

The text of the text **Element** of a **Slide** that is the closest to its
top-left corner, among the ones inside the page. A **Slide** without such an
**Element** has an empty title.

_Avoid_: heading, name

### Custom verbs

**rename**:

Changes the title of a **Deck**. It has no `update` verb, since `update` is
reserved for editing the **Slides**.

_Avoid_: retitle

**move**:

Moves a **Deck** to another Drive folder, or a **Slide** to another
**slideIndex** (`--to`).

_Avoid_: relocate, reorder

**download**:

Saves a **Deck** as a PDF, or a **Slide** as a PNG, in the current directory or
in `--output`. It prints the path of the file.

_Avoid_: export, fetch, save

## Relationships

- A **Deck** contains zero or more **Slides**, in order
- A **Slide** contains zero or more **Elements**, back to front
- Every command uses the tokens of one **Account**

## Flagged ambiguities

- "slide" can mean a **Slide** or a whole **Deck** — resolved: the Google Slides
  file is a **Deck**, and a **Slide** is one page of it.
- "position" is the place of an **Element** on its **Slide** (`position`), not
  the place of a **Slide** in its **Deck** (**slideIndex**).
- The layout of a **Slide** is never exposed.
