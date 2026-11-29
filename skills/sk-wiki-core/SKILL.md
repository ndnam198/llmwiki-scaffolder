---
name: sk-wiki-core
description: Shared contract for every LLM Wiki operation - how to resolve which vault you are in, the entity schema, naming and linking rules, and the write-safety rules. Loaded by the other sk-wiki-* skills; read this before any read or write to a vault.
user-invocable: false
---

# Wiki Core

The rules every `sk-wiki-*` skill obeys. Rationale lives in [`docs/adr/`](../../docs/adr/);
this file is the procedure. If the two disagree, the ADR wins and this file is a bug.

## 1. Resolve the vault before anything else

**Hard rule — no manifest, no write.**

Walk up from the working directory to the nearest `.wiki.yml`. That directory is
the vault root, and it is the *only* vault this session touches.

```bash
wiki-search --json -k 1 x >/dev/null 2>&1 || echo "not in a vault"
cat "$(git rev-parse --show-toplevel 2>/dev/null)/.wiki.yml"
```

- No `.wiki.yml` found → **stop and say so.** Never guess a vault path, never
  fall back to `~/wiki/personal`, never create a vault to proceed.
- Found one → read `class` and `policy` from it and honour them for the session.
- **Never open a second vault.** Not to compare, not to look something up, not
  because the user asked mid-session. Opening a second vault is the failure
  ADR-0001 exists to prevent — tell the user to start a session in the other
  vault instead.

## 2. Where things go (ADR-0002)

Flat, type-named directories at the vault root. One file per entity. **No
subdirectories inside them.**

| Directory | Type | Holds |
|---|---|---|
| `People/` | `person` | individuals |
| `Teams/` | `team` | groups with a charter |
| `Projects/` | `project` | time-bounded efforts |
| `Services/` | `service` | systems, repos, running things |
| `Companies/` | `company` | orgs, clients, vendors |
| `Topics/` | `topic` | durable subjects that are not any of the above |
| `Daily/` | `daily` | `YYYY-MM-DD.md` raw capture — **append-only** |
| `Inbox/` | — | unprocessed dumps awaiting enrichment |
| `Assets/` | — | binaries: PDFs, images. Never searched. |

The path is a pure function of type and name: `People/Jonathan Smith.md`.
**Construct it — do not search for it.** If it does not exist, the entity does
not exist yet.

## 3. Schema (ADR-0003)

Authoritative machine copy: `templates/schema.json`. Required frontmatter on
every entity page:

```yaml
---
id: person-jonathan-smith      # stable, immutable, unique across the vault
type: person                   # must match the directory
name: Jonathan Smith           # must match the filename exactly
aliases:                       # every way a human refers to this entity
  - John
  - Smith san
updated: 2026-08-26            # YYYY-MM-DD, the last time an agent or human touched it
---
```

`id` never changes, even on rename. It is what joins a duplicated entity across
vaults (ADR-0007).

Required H2 sections, in order, per type:

| Type | Sections |
|---|---|
| person | `Role` `Work` `Context` `Timeline` `Links` |
| team | `Charter` `Members` `Work` `Timeline` `Links` |
| project | `Goal` `Status` `Decisions` `Timeline` `Links` |
| service | `Purpose` `Interfaces` `Operations` `Timeline` `Links` |
| company | `Profile` `Relationship` `Timeline` `Links` |
| topic | `Summary` `Notes` `Timeline` `Links` |
| daily | `TODO` `Log` `Meetings` `Captured` `Follow-ups` |

Extra sections are allowed anywhere. Required ones may not be missing or reordered.

## 4. Names and links

- **Resolve through aliases first.** "Ask John about it" → search `aliases`
  before concluding the page is missing. `wiki-search -t person "John"` scores
  alias matches above body matches for exactly this reason.
- **Never create a second page for an existing entity.** Add the new form to
  `aliases` on the page that already exists.
- Link with `[[Exact Page Name]]`. The link target is the filename without `.md`.
- Every entity mentioned in a body should be a link, not bare text. Bare text is
  invisible to graph expansion.
- Ambiguous name (two Nguyen Van A) → disambiguate the filename
  (`Nguyen Van A (Payments)`) and keep both `id`s distinct. Pick the one the
  context points to (team, project, who else was there); ask only if nothing
  does.

**When to ask the user.** Asking is the last resort:

1. Resolve from the vault (aliases, project pages, earlier notes) and trusted
   sources like Slack first. Ask only when confidence is genuinely low and
   nothing settles it. Obvious transcript slips (a misheard name) — just fix them.
2. New person → always create the `People/` page (with Slack ID and aliases
   when known). Never ask whether to create one.
3. Sources conflict → a typed source (Slack, chat) beats an auto-generated
   meeting transcript or notes (e.g. Gemini). Use the typed one and note the
   other figure as superseded. Don't ask.

## 5. Write safety (ADR-0005)

Two classes of file, two sets of rules.

**Raw — `Daily/`, `Inbox/`: append-only.**
Append to the end of a section. Never edit, reword, summarise in place, or
delete an existing line. This is the provenance layer; if it is not faithful,
nothing derived from it can be trusted.

Two bounded exceptions, and no others:
- **Checkbox state.** `- [ ]` may become `- [x]`. The line's *text* must not
  change. A todo is a fact whose state moves; recording that move is not
  rewriting history, and re-typing the line elsewhere would fork it.
- **The `digested:` frontmatter marker** (see below). Frontmatter is metadata
  about the note, not content of it.

Todos are **never copied forward** to a new day. An unfinished todo stays in the
note where you wrote it, and `wiki-todo` derives the open set by scanning. One
source of truth per todo, and its true age for free.

**Derived — all entity pages: merge, never regenerate.**
1. Read the page first. Always.
2. Append into the correct existing H2 section. Do not rewrite the file.
3. **Every derived claim carries a source backlink**: `[[Daily/2026-08-26]]`.
   A claim with no source is a lint failure and, worse, is indistinguishable
   from something you made up.
4. Before appending, check whether the same source is already cited in that
   section — if so the capture already ran, and appending again duplicates it.
5. Never delete a human-written line. If new information contradicts an old
   line, append the new one with its date and source; let the reader see both.
6. Bump `updated:` to today.
7. **Mark the source digested.** After promoting *any* source document — a
   daily note, an extracted PDF sidecar, a loose file from `Inbox/` — add
   `digested: 2026-08-30` to that document's frontmatter. This is the one edit
   to a raw note that is permitted, and it is what makes `wiki-digest`
   answerable. Set it even when nothing was worth promoting: "considered,
   nothing to add" and "never looked at" must not be the same state.

**Record only what the source says.** No inference presented as fact, no
plausible filler. If a transcript is genuinely ambiguous and §4 doesn't
settle it, capture the ambiguity ("unclear whether X or Y") rather than
resolving it silently.

## 5a. Document lifecycle

Every document that arrives from outside passes through two independent states,
both **derived** rather than tracked by hand (`wiki-digest`):

| State | Means | Next |
|---|---|---|
| `RAW` | a binary with no text yet — invisible to search | `sk-wiki-enrich` |
| `EXTRACTED` | text exists, not yet in the graph | `sk-wiki-graph-update` |
| `DIGESTED` | carries `digested: <date>` | done |

Two frontmatter fields make this work, and both are mandatory when you create
an extraction:

- **`source:`** on a sidecar — the vault-relative path of the binary it came
  from. Without it the binary looks permanently un-extracted, and enrichment
  runs again on every sweep.
- **`digested:`** — set by whoever promotes it, always, even on a no-op.

Extraction is **not** digestion. A PDF turned into Markdown is searchable but
its facts are not in the graph yet; only `sk-wiki-graph-update` sets `digested:`.

## 6. Cross-vault (ADR-0007)

Vaults never read each other. Agents never copy text across the boundary. Moving
knowledge between vaults is a human action: the human restates the general point
in their own words, in the destination vault, with no client names, no internal
identifiers, and nothing verbatim. If asked to do it, produce the restatement as
*text in the reply* for the user to carry across — never write into another vault.

## 7. Tools

Prefer these over ad-hoc `find`/`cat` — they encode the rules above.

```bash
wiki-search "atlas migration"          # ranked, section-scoped retrieval (ADR-0004)
wiki-search -t person --expand "John"  # type-scoped + 1-hop graph
wiki-search --json -k 5 "q3 planning"  # structured, for chaining
wiki-new person "Jonathan Smith" -a John   # scaffold a schema-valid page
wiki-lint -w                           # validate before committing
wiki-todo                              # open todos across Daily/, oldest first
wiki-digest                            # documents not yet extracted or promoted
```

`rg` remains the escape hatch for exact-string work. Reach for it when you need
a literal match, not a ranking.

## 8. Commit

Agent writes are committed with a clear marker so `git log` separates them from
human edits, and `git diff` stays the review surface:

```bash
git add -A && git commit -m "wiki: capture 2026-08-26 standup

Co-Authored-By: Claude Opus 5 <noreply@anthropic.com>"
```

Never `git push` unless the user asks. Never `git checkout`/`reset` a vault —
uncommitted human edits may be sitting there.
