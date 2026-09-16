---
name: sk-wiki-search
description: Answer questions from the wiki vault - who someone is, what was decided, the state of a project, when something happened. Use whenever the user asks about a person, project, service, team, meeting, or past decision and the answer should come from their notes rather than from memory. Read-only; never writes.
---

# Wiki Search

Retrieval, read-only. Implements the layered strategy in ADR-0004: BM25 over
sections, type scoping, section scoping, then 1-hop graph expansion.

Follow [`sk-wiki-core`](../sk-wiki-core/SKILL.md) for vault resolution.

## Procedure

1. **Resolve the vault.** No `.wiki.yml` → say so and stop. Do not answer a
   vault question from memory.

2. **Start broad, one query.**
   ```bash
   wiki-search "atlas migration cutover"
   ```
   Use the terms the user used. Their vocabulary matches their notes; yours may
   not, and this is lexical search — a synonym you invent will not match.

3. **Narrow only if the first pass is noisy.**
   ```bash
   wiki-search -t person "payments oncall"        # scope to People/
   wiki-search -s Decisions "region rollback"     # scope to a section
   wiki-search -s Timeline -t project "atlas"     # both
   ```

4. **Expand when the hit is a stub or the question is relational.**
   ```bash
   wiki-search --expand "ATLAS-4417"
   ```
   Pulls pages one `[[link]]` hop from the top hits. This is what recovers the
   context a pure keyword match misses — the answer is often on the page next to
   the one that matched.

5. **Read the full page only when the snippet is genuinely insufficient.** A
   section is usually enough, and whole-page reads are how a context window
   fills up on a large vault.

6. **Answer with citations.** Every claim gets its file: `People/Jonathan
   Smith.md:16`. The user must be able to check you, and to spot a stale note.

## When search returns nothing

`wiki-search` exits non-zero and prints `0 hits`. That is a real answer.

**Say the vault has nothing on it.** Do not fill the gap from your own knowledge
without labelling it clearly as outside the vault — a confident answer that
looks vault-sourced but is not is the worst output this system can produce.

Before concluding it is absent, try in this order:
1. Fewer terms — BM25 rewards rare tokens; three words often beat eight.
2. An alias or the informal name — `wiki-search -t person "John"`.
3. Drop `-t` and `-s` scoping — the note may be filed as another type.
4. Exact string via `rg` — for identifiers, code, or odd punctuation:
   ```bash
   rg -n --glob '*.md' 'ATLAS-4417'
   ```
5. `Daily/` and `Inbox/` — it may be captured but not yet promoted to an entity
   page, which is a hint to run `sk-wiki-graph-update`.

## Notes on quality

- **Check `updated:`** on any page you quote. Notes go stale; say so when the
  page is old and the question is about current state.
- **Prefer entity pages over daily notes** for "what is true now", and daily
  notes over entity pages for "what exactly was said".
- **A `[[link]]` in a result is a lead**, not decoration — follow it when the
  answer is incomplete.
- Never write. If the user wants a correction recorded, hand off to
  `sk-wiki-graph-update`.
