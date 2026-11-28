# LLM Wiki

A self-updating knowledge base that an AI agent maintains for you: meetings go
in as raw transcripts, entity pages come out updated, and tomorrow's briefing
reads from them. Plain Markdown in git — no database, no vector store, no
server.

Two ideas do most of the work:

- **One vault per trust domain.** Work and personal notes live in separate
  repositories that never see each other, so an agent cannot pull a client
  transcript into a personal question ([ADR-0001](docs/adr/0001-one-vault-per-trust-domain.md)).
- **Structure the agent can rely on.** Flat entity directories, a strict
  frontmatter schema, and fixed section headers — so name resolution is a pure
  function instead of a guess ([ADR-0002](docs/adr/0002-entity-first-flat-namespace.md),
  [ADR-0003](docs/adr/0003-frontmatter-schema-contract.md)).

Retrieval is BM25 over the raw files with 1-hop graph expansion — no embeddings,
nothing to re-index, nothing to go stale ([ADR-0004](docs/adr/0004-lexical-first-hybrid-retrieval.md)).

Read [`docs/adr/`](docs/adr/) before changing the layout, the schema, or the
retrieval path. The skills are written against those decisions.

---

## Required tools

| Tool | Why | Install |
|---|---|---|
| **git** | the undo and review surface for every agent write | preinstalled on macOS |
| **python3** ≥ 3.9 | runs `wiki-search`, `wiki-lint`, `wiki-new` (stdlib only, no pip) | preinstalled on macOS |
| **ripgrep** | exact-string escape hatch when ranking is not what you want | `brew install ripgrep` |
| **fd** | finds unprocessed binaries for `sk-wiki-enrich` | `brew install fd` |
| **Claude Code** | runs the skills | [claude.com/claude-code](https://claude.com/claude-code) |

Optional — each unlocks one capability, nothing breaks without them:

| Tool | Unlocks | Install |
|---|---|---|
| **poppler** (`pdftotext`) | text-layer PDF extraction | `brew install poppler` |
| **tesseract** | OCR for scanned PDFs and images | `brew install tesseract` |
| **qmd** | optional semantic search layer over the same vault | `npm install -g @tobilu/qmd` |

There is no `requirements.txt` and no virtualenv. That is deliberate — a
knowledge base you still want in ten years should not depend on a Python
environment resolving.

---

## Install

```bash
git clone <this-repo> ~/dev/projects/llmwiki && cd ~/dev/projects/llmwiki
./install.sh
```

This symlinks the seven skills into `~/.claude/skills/` and the three CLI tools
into `~/.local/bin/`. Symlinks, not copies — one source of truth, so a fix
reaches every vault with no sync step ([ADR-0006](docs/adr/0006-skills-as-the-vault-contract.md)).

Make sure the tools are on your `PATH`:

```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc && source ~/.zshrc
```

`./install.sh` prints which required and optional tools it found, so run it
first and read the bottom of the output.

## Create your vaults

```bash
./install.sh vault ~/wiki/work work
./install.sh vault ~/wiki/personal personal
```

Each becomes its own git repository with entity directories, a `.wiki.yml`
manifest, a `CLAUDE.md`, and a pre-commit hook that blocks schema-invalid
commits. No remote is set — add one per vault, deliberately:

```bash
git -C ~/wiki/work remote add origin <company-approved-remote>
```

Keep them in separate parent directories if you can. Never open a Claude session
above both.

## Set up an existing vault on a new machine

A vault can carry project-local skill links in `.agents/skills/sk-wiki-*`
(used by agents that read `.agents/skills`, and by Claude via a
`.claude/skills -> ../.agents/skills` link). Those links hold absolute paths, so
they are gitignored and recreated per machine:

```bash
git clone <this-repo> <anywhere>          # llmwiki can live at any path
git clone <vault-remote> ~/wiki/work
<anywhere>/bin/wiki-install ~/wiki/work
```

`wiki-install` links every `skills/sk-*` into `<vault>/.agents/skills/` and
`wiki-lint` into `~/.local/bin`. It is idempotent: re-run it after moving
llmwiki to repoint stale links. It never touches a real (non-symlink) folder.

---

## Knowledge Ingestion Process

![Knowledge Ingestion Pipeline](docs/images/knowledge-ingestion-pipeline.png)

The system processes knowledge through four stages, each handling a specific part of the workflow:

### Overview

Knowledge flows from raw input (transcripts, documents) through a pipeline:
1. **Brief** — read-only context retrieval
2. **Capture** — append raw transcripts to daily notes
3. **Graph Update** — merge capture into entity pages (with human review gate)
4. **Enrich** — extract binaries, make them searchable

Each stage is independent, so a failure in one doesn't corrupt another. This is deliberate — if enrichment breaks, graph updates still work.

### The Four Stages

---

## Daily use

**Start the session inside the vault.** That is how the agent knows which one it
is in — it walks up from the working directory to find `.wiki.yml` and refuses
to write without one.

```bash
cd ~/wiki/work && claude
```

The loop, four stages, each its own skill:

### 1. Brief — before the day starts
> "Morning brief"
> "Prep me for the 10am with John"

Pulls attendees, shared projects, open follow-ups in both directions, and flags
notes that have gone stale. Read-only.

### 2. Capture — after a meeting
> "Capture this" *(paste the transcript)*
> "Log the standup: [notes]"

Appends to `Daily/YYYY-MM-DD.md` verbatim-faithful — compressed, not
interpreted. Links every entity it can resolve, lists the ones it cannot, and
pulls out action items. It does **not** touch entity pages.

### 3. Graph update — turn capture into knowledge
> "Update the wiki from today's notes"

The only skill that rewrites entity pages. Merges claims into the right sections
with a `[[Daily/2026-08-26]]` backlink on every one, asks before creating new
entities, runs the linter, and commits.

**Then review:**
```bash
git -C ~/wiki/work diff HEAD~1
```
This is the approval gate ([ADR-0005](docs/adr/0005-append-only-capture-agent-merge.md)).
The agent writes unattended and you review in batch — but only if you actually
look. `git revert` undoes a bad run.

### 4. Enrich — make binaries searchable
> "Process my inbox"

Drop PDFs and screenshots into `Inbox/`, and this converts them into linked
Markdown sidecars. A PDF that is not extracted scores zero on every search.

---

## Understanding Data States

Every document in your vault passes through **three independent states**, both **derived** — nothing to keep in sync by hand. Track them with:

```bash
wiki-digest                    # outstanding work
wiki-digest --all              # every source with its state
wiki-digest --older 7          # outstanding >7 days
```

| State | Means | Storage | Next Step |
|---|---|---|---|
| **RAW** | Binary file, no text yet. Invisible to search. | `Inbox/document.pdf` | Run `sk-wiki-enrich` to extract |
| **EXTRACTED** | Text exists as Markdown, but facts not merged to entity pages yet. | `Inbox/document.md` (with `source:` field) | Run `sk-wiki-graph-update` to promote |
| **DIGESTED** | Has `digested: YYYY-MM-DD` in frontmatter. Considered and processed. | Any page | ✓ Complete |

**Key insight**: Extraction ≠ Digestion. A PDF converted to Markdown is *searchable*, but its facts are not on any entity page until promoted. Setting `digested:` even when "nothing to add" is crucial — it separates "reviewed, nothing new" from "never processed".

---

## The Review and Commit Flow

The only skill that rewrites entity pages is `sk-wiki-graph-update`. Here's how the safety gates work:

```bash
# After: "Update the wiki from today's notes"
git diff HEAD~1                  # review the exact changes
git revert HEAD                  # undo if something looks wrong
```

This is the approval gate ([ADR-0005](docs/adr/0005-append-only-capture-agent-merge.md)):
- Agent writes **unattended** (no interrupting prompts)
- You **review in batch** — `git diff` shows prose you can read
- You **approve by committing** or reject by reverting
- The habit is forced, not hoped for

---

## Key Design Rules

### Backlinks: Every Fact Traces to Source

When `sk-wiki-graph-update` merges a claim onto an entity page, it adds a backlink:

```markdown
## Work
- Led the Q3 planning session [[Daily/2026-08-26]]
- Owns the payments gateway [[Daily/2026-08-20]]
```

A claim with no source backlink is a **lint error** and a red flag for hallucination. Run `wiki-lint -w` to find unsourced claims.

### Raw Capture: Append-only, Never Edit

Once a daily note is written, it is **immutable**. Only two edits are allowed:
- **Checkbox state**: `- [ ]` → `- [x]` (line text unchanged)
- **Digested marker**: Add `digested: YYYY-MM-DD` to frontmatter

This keeps provenance intact. When something looks wrong on an entity page, the original wording is still in the daily note to check against.

### Derived Pages: Merge Within Sections

Entity pages grow by appending into H2 sections (Role, Work, Context, Timeline, Links). Never rewrite a page — always read first, then append. This means:
- Hand-written content survives
- Old information stays visible
- Contradictions are preserved (let the reader date-sort)
- Re-running a capture is idempotent (no duplicates)

### Idempotence: Safe to Re-run

Running capture twice, enrich twice, or graph-update twice produces the same result:
- Merges target known sections in the schema
- Deduplicates by source backlink (`[[Daily/2026-08-26]]`)
- Nothing doubles on re-run

---

## Daily todos

Keep them in the day's note under `## Follow-ups`, not in a separate file — the
slot is already in the schema, the linter covers it, and it is where
`sk-wiki-graph-update` already looks:

```markdown
## Follow-ups
- [ ] [[Jonathan Smith]] confirm the ATLAS-4417 owner
- [ ] Draft the migration RFC
```

**Todos are never copied forward.** An unfinished one stays in the note where
you wrote it; `wiki-todo` derives the open set by scanning `Daily/`. That keeps
one source of truth per todo and gives you its real age — which is the number
that actually tells you something:

```bash
wiki-todo
#  !   20d  Daily/2026-08-14.md:18  Chase [[Jonathan Smith]] on ATLAS-4417 owner
#       1d  Daily/2026-09-02.md:16  Draft the migration RFC
```

Close one by flipping `- [ ]` to `- [x]` **in its original note**. That is the
only edit permitted to a raw note, and the text must not change.

### Is this document digested?

Two independent states, both **derived** — nothing to keep in sync by hand:

```bash
wiki-digest
#   RAW          0d  Inbox/atlas-spec.pdf   -> sk-wiki-enrich
#   EXTRACTED    1d  Daily/2026-09-02.md    -> sk-wiki-graph-update
#   EXTRACTED    0d  Inbox/whiteboard.png   -> via Inbox/whiteboard.md -> sk-wiki-graph-update
#
#   1 need extraction   → "process my inbox"  (sk-wiki-enrich)
#   2 need promotion    → "update the wiki from <path>"  (sk-wiki-graph-update)
```

| State | Means | Fix |
|---|---|---|
| `RAW` | a binary with no text yet — scores zero on every search | `sk-wiki-enrich` |
| `EXTRACTED` | text exists, facts not in the graph yet | `sk-wiki-graph-update` |
| `DIGESTED` | carries `digested: <date>` | done |

**Extraction is not digestion.** A PDF converted to Markdown is searchable, but
its facts are not on any entity page until something promotes them.

State comes from two frontmatter fields: `source:` on a sidecar (the binary it
came from — without it, that binary looks permanently un-extracted and gets
re-processed on every sweep) and `digested:` set by whoever promotes it. The
marker is written **even when nothing was worth promoting**, so "reviewed,
nothing to add" is distinguishable from "never processed".

### Any time — ask
> "What did we decide about the Atlas cutover?"
> "Who owns the payments gateway?"
> "Check my wiki for broken links"

---

## Concrete Example: Meeting to Entity Page

Here's a full walk-through of knowledge flowing from a meeting transcript to an entity page:

1. **Meeting ends** → transcript copied to clipboard

2. **In Claude Code, inside vault**:
   ```
   > "Capture this"
   [paste transcript]
   ```
   - `sk-wiki-capture` appends to `Daily/2026-09-03.md`
   - Links entities: `[[Jonathan Smith]]`, `[[ATLAS-4417]]`, `[[Payments Team]]`
   - Lists unresolved names for manual creation
   - Extracts follow-ups to `## Follow-ups` section

3. **Later, review and promote**:
   ```
   > "Update the wiki from today's notes"
   ```
   - `sk-wiki-graph-update` reads `People/Jonathan Smith.md`
   - Appends new facts to `## Work` section
   - Adds `[[Daily/2026-09-03]]` backlink on each one
   - Updates `updated: 2026-09-03`
   - Runs linter
   - Commits to git

4. **You review**:
   ```bash
   git diff HEAD~1          # see the exact additions
   # or
   git revert HEAD          # undo if something's wrong
   ```

5. **Approved** → `Jonathan Smith` page is now searchable with new context, and the original transcript remains in `Daily/2026-09-03.md` for audit.

---

## Skills

| Skill | Stage | Writes? | Triggers on |
|---|---|---|---|
| [`sk-wiki-core`](skills/sk-wiki-core/SKILL.md) | — | — | shared contract, loaded by the others |
| [`sk-wiki-brief`](skills/sk-wiki-brief/SKILL.md) | 1 | no | "morning brief", "prep me for" |
| [`sk-wiki-capture`](skills/sk-wiki-capture/SKILL.md) | 2 | `Daily/` only | "capture this", "log this meeting" |
| [`sk-wiki-graph-update`](skills/sk-wiki-graph-update/SKILL.md) | 3 | entity pages | "update the wiki", "process today's notes" |
| [`sk-wiki-search`](skills/sk-wiki-search/SKILL.md) | — | no | any question about a person, project, or decision |
| [`sk-wiki-enrich`](skills/sk-wiki-enrich/SKILL.md) | 4 | new topic pages | "process my inbox", "extract this PDF" |
| [`sk-wiki-doctor`](skills/sk-wiki-doctor/SKILL.md) | — | repairs | "check my wiki", "find broken links", renames |

Split by stage rather than bundled, so read-only work never loads write
instructions and a failure in one stage cannot corrupt another.

## CLI Tools

### Search & Query

```bash
wiki-search "atlas migration"                  # ranked sections across the vault
wiki-search -t person "john"                   # scope to People/ (fuzzy on aliases)
wiki-search -s Decisions "rollback"            # scope to a specific H2 section
wiki-search --expand "ATLAS-4417"              # follow [[links]] one hop
wiki-search --json -k 5 "q3 planning"          # structured output for scripting
```

### Entity Management

```bash
wiki-new person "Jonathan Smith" -a John -a "Smith san"   # create with aliases
wiki-new daily                                             # new daily note
create-daily-note ~/wiki/work                              # shorthand for today's date
```

### Validation & Health

```bash
wiki-lint              # schema, links, ids — exits non-zero on error
wiki-lint -w           # plus orphans, stale pages, unsourced claims in derived sections
```

### Todo Tracking

```bash
wiki-todo                     # open todos across Daily/, oldest first with age
wiki-todo -o "John"           # filter by owner (resolves through aliases)
wiki-todo --done --since 7    # what got closed in the last 7 days
```

### Ingestion Status

```bash
wiki-digest                   # documents not yet extracted or promoted (the queue)
wiki-digest --all             # every source document with its state
wiki-digest --older 7         # outstanding for more than a week
wiki-digest --paths           # bare paths, for scripting a batch run with sk-wiki-enrich
```

**Tip**: All tools resolve the vault from the current directory. Use `-C <path>` to override.

---

## Vault layout

```
~/wiki/work/
├── .wiki.yml          # manifest: id, class, policy — marks the vault root
├── CLAUDE.md          # per-vault rules for the agent
├── People/            # one file per entity, no subdirectories
├── Teams/
├── Projects/
├── Services/
├── Companies/
├── Topics/
├── Daily/             # YYYY-MM-DD.md — raw capture, append-only
├── Inbox/             # unprocessed dumps
└── Assets/            # binaries, never searched
```

Structure lives in `[[wiki-links]]` and frontmatter, never in nesting. A page's
path is a pure function of its type and name: `People/Jonathan Smith.md`.

## Automating the loop

Once you trust the review habit, schedule the read-only and low-risk stages.
In an interactive Claude Code session use `/schedule`, or drive the CLI from
`cron`:

```bash
0 8 * * 1-5  cd ~/wiki/work && claude -p "Morning brief"
0 19 * * 1-5 cd ~/wiki/work && claude -p "Process my inbox, then lint the vault"
```

```bash
0 22 * * * cd ~/wiki/work && claude -p "Run wiki-digest and process everything outstanding, then commit"
```

Schedule brief and enrich freely. Think harder before scheduling
`sk-wiki-graph-update` — unattended writes are exactly what the `git diff` review
exists for, and an unreviewed backlog defeats it. If you do schedule the nightly
digest, have the morning brief report unreviewed agent commits so the review
habit is forced rather than hoped for:

```bash
git -C ~/wiki/work log --oneline --author=Claude HEAD ^HEAD@{1.day.ago}
```

`digested:` in a daily note's frontmatter is what makes "everything outstanding"
a real query. It is set even when nothing was worth promoting, so
"reviewed, nothing to add" is distinguishable from "never processed".

---

## Troubleshooting

**"no .wiki.yml found"** — you are outside a vault. `cd` into one. This is the
guardrail working; do not create a stray manifest to silence it.

**`wiki-search: command not found`** — `~/.local/bin` is not on your `PATH`. See
Install.

**Search finds nothing you know is there** — it is lexical, not semantic. Try
the exact words the note uses, or an alias. Then fix the cause: add the term and
the alternate names to the page's `aliases`. Recall you add to the vault is
permanent; a cleverer query is not.

**Lint fails after a rename** — renaming moves the file and orphans every
inbound `[[link]]`. Ask `sk-wiki-doctor` to do renames; it rewrites the links, adds
the old name to `aliases`, and keeps `id` stable.

**The agent wrote something wrong** — `git revert`, then check whether the claim
had a source backlink. An unsourced claim in a derived section is the tell, and
`wiki-lint -w` lists them all.

**Two pages for the same person** — `sk-wiki-doctor` merges them, keeping the older
`id` and carrying source backlinks across.
