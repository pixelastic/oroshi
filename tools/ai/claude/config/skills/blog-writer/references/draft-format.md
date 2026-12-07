# Draft format

The Draft is the post itself: one Markdown file at the `draft` path, in
`src/posts` of the blog repository.

## Rules

- Start with a front matter holding `title`, `date`, `description` and `tags`.
  The title is quoted. Tags are a YAML list of lowercase words (look at the
  latest posts for the tags in use).
- No H1: the front matter title is the page title.
- H2 sections. No deeper level unless a section needs it.
- Fenced code blocks, each with a language.
- Images with their site path `/img/files/<slug>/<name>` and an alt text. The
  files live in the `images` folder (`src/img/files/<slug>`).
- No diagrams.
- English only.

## Template

````markdown
---
title: "<title>"
date: <YYYY-MM-DD>
description: "<one sentence>"
tags:
  - <tag>
---

<opening>

## <section>

<text>

```<language>
<code>
```
````
