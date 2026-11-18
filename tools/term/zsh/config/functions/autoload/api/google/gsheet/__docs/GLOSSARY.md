# Google Sheets

The commands that let a shell or an agent read Google Sheets. It follows the
[API glossary](/docs/api/GLOSSARY.md), and defines only the words of this
service.

This glossary defines only what is custom to Google Sheets. The base verbs
(`list`, `list-raw`, `search`, `read`, `create`, `update`, `delete`, `append`,
`replace` and `remove`) are defined in the API glossary and are not defined
again here. Do not add an entry for a base verb, even for a new command. The
behavior of a command belongs in the header of its wrapper.

## Language

### Authentication

**Account**:

The Google account whose OAuth tokens a command uses. This is an **OAuth API**,
and its **Login** is `google-login`, shared with Gmail, Google Calendar and
Google Docs. `--account` selects the account, and the default account is used
otherwise.

_Avoid_: profile, user

### Entities

**Spreadsheet**:

A Google Sheet, identified by an ID found in its URL. It has no **Anchor**, and
has a **Fixed schema**. Its commands accept the URL or the ID.

_Avoid_: sheet, workbook, file, document

### Service terms

**Tab**:

One of the named grids of a **Spreadsheet**. Its `tabId` is the `gid` of the
URL. A `gid=` in the URL selects it, `--tabId` overrides the URL, and `read`
takes the first **Tab** otherwise.

_Avoid_: sheet, page, section

**Range**:

A block of cells of one **Tab**, in A1 notation, without the name of the
**Tab**. A row, a column and a cell are all **Ranges**. Examples: `B2:D5`,
`12:12`, `C3`.

_Avoid_: area, selection, cell range

**Values**:

The 2D array of the cells of the **Current range**, as the screen shows them. An
empty cell is `""`, and every row has the same width.

_Avoid_: data, cells, content, rows

**Current range**:

The **Range** that **Values** holds.

_Avoid_: read range, returned range

**Max range**:

The **Range** of the whole **Tab** up to its last cell that is not empty.

_Avoid_: data range, used range, full range

**Truncated**:

The state in which the **Current range** is smaller than the **Max range**. The
`isTruncated` key holds it, and an explicit `--range` is never **Truncated**.

_Avoid_: partial, cut, incomplete

**Row limit**:

The number of rows that `read` returns when it is given no `--range`, which
is 100.

_Avoid_: page size, cap, max rows

## Relationships

- A **Spreadsheet** contains one or more **Tabs**
- A **Tab** contains zero or more **Ranges**, and a **Range** can hold other
  **Ranges**
- A `read` reads exactly one **Tab**
- The **Values** cover exactly the **Current range**
- The **Current range** is inside the **Max range**, or equal to it
- Every command uses the tokens of one **Account**

## Flagged ambiguities

- "sheet" means the file to a user and the tab to the Google API — resolved: the
  file is a **Spreadsheet**, and a grid of it is a **Tab**.
- The Google API calls the **Max range** the "used range" — resolved: this
  service always says **Max range**.
- `--tabId` holds an identifier, but it is not an **Anchor**: a **Spreadsheet**
  needs none, and the flag only selects what `read` returns.

## Example dialogue

> **Dev:** "The **Spreadsheet** has a **Tab** of 640 rows. What does `read` give
> me?" **Domain expert:** "The first 100 rows, because of the **Row limit**.
> `isTruncated` is `true`, and the **Max range** tells you where the data ends."
>
> **Dev:** "How do I read the rest?" **Domain expert:** "Run
> `read --tabId 0 --range A101:H640`. An explicit **Range** is read in full, and
> it is never **Truncated**."
