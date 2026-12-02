---
name: add-vocab-word
description: Add vocabulary words to the Second Brain glossary (vocab.json). Use when the user says "add X as a vocab word", "define X for vocab", "new vocab entry", wants to add a term they just learned, asks to save a definition, or mentions adding to the glossary. Also use when the user wants to add multiple vocab terms at once from a discussion, README, or list of unfamiliar words.
---

# Add Vocab Word

## Outcome

Help the user quickly add well-formed vocab entries to their Second Brain glossary. Each entry captures a term, a concise definition (blurb), where the term comes from (source), optional context about why it came up, and tags. Confirm everything with the user before writing: no surprise edits.

## Vocab Destination

```text
DEFAULT_VOCAB_JSON_PATH=${SECOND_BRAIN_VOCAB_PATH:-$HOME/Documents/code/second-brain/vocab.json}
```

That is: `$SECOND_BRAIN_VOCAB_PATH` if it is set, otherwise `~/Documents/code/second-brain/vocab.json`. Resolve it in the shell (`echo "${SECOND_BRAIN_VOCAB_PATH:-$HOME/Documents/code/second-brain/vocab.json}"`) rather than guessing. If the user gives another path for a turn, use that instead.

If the file doesn't exist but its folder does, create it with:

```json
{
  "schemaVersion": "1",
  "entries": []
}
```

If the folder doesn't exist either, tell the user the path you tried and ask where their vocab file lives.

## Entry Format

The canonical definition is the "Vocab entry format" section of the Second Brain repo's `README.md`. This is a copy so the skill works on its own; if the two ever disagree, the README wins.

```json
{
  "id": "slant-rhyme",
  "term": "slant rhyme",
  "blurb": "A rhyme in which the sounds are similar but not identical; also called a near rhyme.",
  "source": "Trees of the Emerald Sea by Brandon Sanderson",
  "context": "Came up on page 5, describing the narrator's verse.",
  "tags": ["vocabulary", "poetry"]
}
```

| Field | Required | Rule |
| --- | --- | --- |
| `id` | yes | Kebab-case slug of `term` (see ID rule). Unique within the file. |
| `term` | yes | The word or phrase in canonical casing ("GraphQL", "npm", "slant rhyme"). |
| `blurb` | yes | 1–2 sentence definition. |
| `source` | yes | Where the term was met: an `http(s)://` URL, or `<Title> by <Author>` for a book or other work. |
| `context` | no | Why or where it came up for the user (page number, project, conversation). |
| `tags` | yes | Array of 1–3 short open-form labels. Use `[]` only if nothing fits. |

### ID rule

1. Lowercase the term and strip accents ("Café" → "cafe").
2. Replace every run of characters other than `a–z` and `0–9` with a single `-`.
3. Trim leading and trailing `-`. ("slant rhyme" → `slant-rhyme`, "CUDA" → `cuda`, "C++" → `c`.)
4. If that `id` is already taken by another entry, append `-2`; if that is taken too, `-3`, and so on, using the first free suffix.
5. If the result is empty (a term made only of symbols), ask the user for an id.

Never renumber or rename existing ids.

## Workflow

1. **Extract terms from the user's request.** For example:
   - "Add rollback as a vocab word" → one term
   - "Add these terms: monorepo, tree-shaking, hydration" → several terms
   - "Add the terms from that discussion" → infer from the conversation

2. **For each term, gather or infer:**
   - `term`, in canonical casing.
   - `blurb`: written for a smart reader who hasn't met this term. Be precise; avoid filler like "refers to" or "is a concept that".
   - `source`: a URL the user shared or that the term came from, or the book's title and author. If you can't tell from the conversation, ask. Don't invent a URL; for a general definition with no particular origin, ask the user what to cite, and offer an authoritative reference page (official docs, a dictionary entry) as a suggestion they can accept.
   - `context`: how or where the term came up, inferred from the conversation if possible. Leave it out rather than writing a generic line.
   - `tags`: 1–3 searchable labels from the term's domain, reusing tags already in the file where they fit.

3. **Check for duplicates.** Read the current file. If an entry with the same `term` (case-insensitive) exists, tell the user and offer to update it instead of adding a new one.

4. **Assign ids** using the ID rule, against the existing entries plus any new ones earlier in the same batch.

5. **Present the proposed entries for confirmation**, for example:

   ```text
   Here's what I'll add to vocab.json:

   monorepo | Monorepo
      Blurb: A single repository holding several projects or packages that share tooling and dependencies.
      Source: https://monorepo.tools
      Context: Came up while discussing the fabric project layout.
      Tags: infrastructure, architecture

   Add these? (or tell me what to change)
   ```

6. **Wait for explicit approval.** If the user asks for changes, revise and re-present. Do not write until they confirm. Don't write an entry without a `source`.

7. **Write.** Append the new entries to `entries`, preserving existing entries and their order, and keep the root shape `{ "schemaVersion": "1", "entries": [...] }`. Use structured JSON editing (for example a short Python or `jq` script), not hand-patched text.

8. **Validate** by parsing the file after writing, and check that every id is unique.

9. **Summarize** briefly: "Added 2 entries (monorepo, tree-shaking) to <path>."

## Quality Rules

- **Precise:** "A deployment pattern where…", not "A thing that is used for…".
- **Concise:** one sentence if it loses nothing.
- **Canonical casing:** "GraphQL", not "graphql"; "npm", not "NPM".
- **Personal context:** `context` anchors when and why the user met the term, not "this is commonly used in…".
- **Honest sources:** cite what the user actually read or was pointed to.
- **Don't touch unrelated entries.** Older entries may lack `source`; leave them unless the user asks to backfill.
