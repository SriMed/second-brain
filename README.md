# Second Brain

A private, local-first reflection app for turning real engineering work into
short situation cards. Each card walks through the context, goals, constraints,
and tradeoffs of a decision before prompting you to explain your reasoning and
compare it with a senior-engineer lens.

The app is intentionally lightweight: there are no accounts, no backend, and no
scoring. Review progress stays in the browser.

## What it does

- Presents active cards in a guided, five-step story
- Prompts reflection before revealing the suggested senior lens
- Includes gentle corrections and performance-review framing
- Connects related cards so you can follow a concept across engineering stories
- Prioritizes cards with fewer reviews, then those reviewed least recently
- Saves review counts and timestamps in `localStorage`
- Keeps personal learning content out of version control

## Getting started

### Prerequisites

- Node.js 20.19+ or 22.12+
- npm

### Install and run

```bash
npm install
npm run dev
```

Open the local URL printed by Vite, usually
[`http://localhost:5173`](http://localhost:5173).

For a production build:

```bash
npm run build
npm run preview
```

## Code checks

Run the same checks as CI locally (after creating your local `cards.json`):

```bash
npm run check
```

You can also run `mise run check`; mise pins Node and exposes the same individual
check and fix tasks.

Individual commands are `npm run format:check`, `npm run lint`,
`npm run typecheck`, and `npm run build`. Apply formatting with `npm run format`
and safe lint fixes with `npm run lint:fix`. Formatting excludes personal data
and generated artifacts.

GitHub Actions runs these checks for pull requests and pushes to `main`, using
Node from `mise.toml` and `npm ci`. The clean CI checkout gets a synthetic deck
from `.github/fixtures/deck.json`; it does not need your personal cards or vocab.
The build output is not uploaded or deployed. These checks do not replace UI
behavior verification.

## Add your cards

The app reads its deck from `cards.json` in the project root. That file is
gitignored because cards may contain personal work context, so create it
locally before running the app:

```json
{
  "schemaVersion": "second-brain.cards.v2",
  "cards": [
    {
      "id": "SB-EXAMPLE-001",
      "title": "Choosing a safe migration strategy",
      "concept": "Incremental delivery",
      "jiraTicket": null,
      "createdAt": "2026-07-25",
      "archived": false,
      "projectGoal": "Ship the change without disrupting existing users.",
      "situation": "A core workflow needs a new data model.",
      "situationCollapsible": "The old and new models must coexist during rollout.",
      "featureGoalOrBugFix": "Migrate reads and writes safely.",
      "constraints": [
        "Existing clients cannot update at the same time",
        "Rollback must remain possible"
      ],
      "tradeoffs": [
        {
          "option": "Big-bang migration",
          "pros": ["Less transitional code"],
          "cons": ["Higher release and rollback risk"]
        },
        {
          "option": "Incremental migration",
          "pros": ["Smaller blast radius", "Observable rollout"],
          "cons": ["Temporary compatibility code"]
        }
      ],
      "reflectionPrompts": ["What risk matters most here?", "What would you validate first?"],
      "gentleCorrection": "Prefer a reversible path when uncertainty is high.",
      "seniorLens": "Separate the schema change from the behavior change and migrate in observable stages.",
      "performanceReviewFrame": "Reduced delivery risk by designing a reversible migration.",
      "tags": ["architecture", "delivery"],
      "relatedCards": [
        {
          "id": "SB-ARCH-002",
          "reason": "Applies the same incremental-delivery principle at a service boundary."
        }
      ]
    }
  ]
}
```

Set `"archived": true` to retain a card in the deck without including it in
review sessions. `createdAt`, `situationCollapsible`, and `relatedCards` are
optional; all other fields shown above are expected by the current UI.

Each `relatedCards` entry points to another card by ID and explains the
connection. After revealing the senior lens, the app displays these links and
lets you jump to a related active card. A link to an archived or missing card
can still be displayed, but it cannot be opened during the current session.

### Optional Mermaid diagrams

A card can include a `diagram` object. The Situation step displays it in a
collapsed “See diagram” panel; cards without it keep their existing presentation.
Store Mermaid source directly, without Markdown code fences:

```json
"diagram": {
  "caption": "Application code is packaged into an image before Kubernetes runs it.",
  "source": "flowchart LR\n  Code[Application code] --> Image[Container image] --> Registry[Image registry] --> Pod[Running pod]"
}
```

Mermaid loads only when the panel opens. Diagrams use strict-mode rendering with
click handlers disabled. Invalid syntax shows an error and the source remains
available under “Show diagram source”; it does not interrupt card review.

## Add your vocab

Separate from the situation-card deck, `vocab.json` (also gitignored, same
personal-content treatment as `cards.json`) holds a lightweight glossary —
technical terms, company/technology names, or ordinary vocabulary you want a
definition of on hand. Unlike cards, vocab entries are **not** part of the
spaced-repetition review flow; they're a reference layer you look things up
in, not something cycled through daily.

The app is missing `vocab.json` by default; it degrades to an empty glossary
rather than failing to build, so adding vocab is optional.

Any word in a situation card that matches a vocab `term` (whole-word,
case-insensitive) renders as an underlined link. Hovering it shows a peek of
the `blurb` and `source`; clicking it opens the vocab page, scrolled to that
entry. The vocab page itself lives behind the "📖 Vocab" link in the header —
the app still opens straight into the daily review card, vocab is one click
away, never the default view.

### Vocab entry format

This section is the single source of truth for `vocab.json`. The
`add-vocab-word` skill and any other tool that writes vocab entries follow it.

```json
{
  "schemaVersion": "1",
  "entries": [
    {
      "id": "slant-rhyme",
      "term": "slant rhyme",
      "blurb": "A rhyme in which the sounds are similar but not identical; also called a near rhyme.",
      "source": "Trees of the Emerald Sea by Brandon Sanderson",
      "context": "Came up on page 5, describing the narrator's verse.",
      "tags": ["vocabulary", "poetry"]
    }
  ]
}
```

| Field     | Required | Rule                                                                                                       |
| --------- | -------- | ---------------------------------------------------------------------------------------------------------- |
| `id`      | yes      | Kebab-case slug of `term`, unique within the file (see below).                                             |
| `term`    | yes      | The word or phrase in canonical casing (`GraphQL`, `npm`, `slant rhyme`). The app matches it in card text. |
| `blurb`   | yes      | A one- or two-sentence definition.                                                                         |
| `source`  | yes      | Where the term was met: an `http(s)://` URL, or `<Title> by <Author>` for a book or other work.            |
| `context` | no       | Why or where it came up for you (page number, project, conversation).                                      |
| `tags`    | yes      | Array of open-form labels, used only to filter the vocab page. May be empty.                               |

**ID rule.** Lowercase the term, strip accents, replace every run of
characters other than `a–z` and `0–9` with one `-`, and trim leading and
trailing `-`: `slant rhyme` → `slant-rhyme`, `CUDA` → `cuda`. If the id is
already taken, append `-2`, then `-3`, and so on, using the first free
suffix. Never rename an existing id.

**Source.** Required for new entries. The app renders `http://` and
`https://` values as links that open in a new tab and anything else as plain
text. Entries written before `source` existed may lack it; the app still
shows them, without a source line.

## Create cards and vocab with agent skills

The repository includes three skills under `.agents/skills/`:

- `propose-second-brain-cards` finds up to three useful learning moments in the
  current work session without modifying the deck.
- `generate-second-brain-card` turns a chosen work moment into a structured
  `second-brain.cards.v2` card and, after approval, adds it to the deck.
- `add-vocab-word` drafts entries in the [vocab entry format](#vocab-entry-format)
  and, after approval, adds them to `vocab.json`.

### Use the skills from any repo

Link the skills into your global skill folders so they work in sessions
started outside this repo:

```bash
scripts/install-skills.sh                                       # ~/.agents/skills and ~/.claude/skills
scripts/install-skills.sh ~/.codex/skills                       # other target folders instead
scripts/install-skills.sh --skill generate-second-brain-card    # only the named skill(s)
```

The links point at this checkout, so edits to a skill take effect everywhere
without reinstalling. Rerunning is safe: existing symlinks are replaced, and a
real file or folder with the same name is left alone (`skip: <path> exists and
is not a symlink`).

### Data paths

The skills write to the files in this checkout unless told otherwise:

| File         | Default                                    | Override                  |
| ------------ | ------------------------------------------ | ------------------------- |
| `cards.json` | `~/Documents/code/second-brain/cards.json` | `SECOND_BRAIN_CARDS_PATH` |
| `vocab.json` | `~/Documents/code/second-brain/vocab.json` | `SECOND_BRAIN_VOCAB_PATH` |

```bash
export SECOND_BRAIN_CARDS_PATH="/absolute/path/to/cards.json"
```

Example prompts:

```text
What from this session might be worth turning into a Second Brain card?
Turn this debugging lesson into a Second Brain card.
Add "idempotent" as a vocab word.
```

The skills keep proposals separate from edits and ask for approval before
writing to the deck or the glossary.

## How review progress works

When you select **Mark reviewed**, the app stores the card's review count and
latest review time under `second-brain.situation-progress.v1` in browser
`localStorage`. Selecting **Skip** advances without changing progress.

Progress is tied to the current browser profile. Clearing site data, switching
browsers, or using a different device starts fresh.

## Project structure

```text
.
├── .agents/skills/     # Agent skills for proposing cards, generating cards, and adding vocab
├── cards.json          # Local card deck (gitignored)
├── vocab.json          # Local glossary (gitignored)
├── scripts/
│   └── install-skills.sh  # Links the skills into global skill folders
├── src/
│   ├── App.tsx         # Review flow, card ordering, and progress persistence
│   ├── main.tsx        # React entry point
│   └── styles.css      # Application styles
├── artifact-log.md     # Product and research decision history
└── vite.config.ts      # Vite configuration
```

## Tech stack

React, TypeScript, and Vite.
