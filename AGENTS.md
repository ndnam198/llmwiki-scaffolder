# LLM Wiki Project

## CLI Tools

### `create-daily-note`
Create today's daily note in a vault with a single command.

```bash
create-daily-note ~/wiki/work
```

- Location: `bin/create-daily-note`
- Symlinked to: `~/.local/bin/create-daily-note`
- Scaffolds daily note if it doesn't exist
- Populates all required frontmatter (id, type, name, aliases, updated, status)
- Includes all schema-defined sections
- Idempotent — safe to run multiple times

Use this for routine daily note creation in any vault that uses the llmwiki schema.

### `today` / `tdy`
Quick actions against today's daily note — scaffolds the note first if needed.
`tdy` is a symlinked alias of `today`; the two are interchangeable.

```bash
today link ~/wiki/work               # link a vault once, globally
today view                           # open today's note in Obsidian (linked vault)
today inbox "Project notes"          # create an undigested Inbox page and open it
today todo "free text"               # append to the TODO section (linked vault), priority P3
today todo -p P1 "free text"         # set priority: P1|P2|P3 (also --priority, --priority=P1)
today log "free text"                # append to the Log section (linked vault)
today "free text"                    # shorthand for log
today "todo: free text"              # shorthand for todo (leading "todo:" prefix)
today ~/wiki/work view|inbox|todo|log ... # explicit vault, overrides the link
```

- Location: `bin/today`, with `bin/tdy -> today` symlinked alongside it
- Symlinked to: `~/.local/bin/today` and `~/.local/bin/tdy`
- `link` stores one global default vault at `~/.config/tdy/vault`, so later calls don't need a path
- Passing a vault path explicitly always overrides the linked vault
- `todo` appends `- [ ] "text" (id: N) (priority: P3) (time added: HHmmss-DDMMYYYY)` to `## TODO`
- `-p`/`--priority` takes `P1`/`P2`/`P3` (also `p1` or `1`), defaults to `P3`; it only applies to `todo` and can appear anywhere among the args (also works with the `todo:` shorthand)
- `N` auto-increments from the highest todo id found in the vault's `Daily/` notes (first one is `0`); todos without an id (pre-dating this) are ignored
- `log` appends `- "text" (time added: HHmmss-DDMMYYYY)` to `## Log`
- `inbox` creates `Inbox/<title>.md` without a `digested:` marker, then opens it in Obsidian
- Bare text with no `view`/`inbox`/`todo`/`log` keyword logs by default; a leading `todo:` (case-insensitive) makes it a todo instead
- Inserts the section (in schema order) if a legacy note predates it
- `view` opens the note in Obsidian via `obsidian://open?path=...`; falls back to `hx` if Obsidian doesn't know the vault (not in its `obsidian.json` registry)

Use this for fast daily-note capture without opening an editor first.

### `wiki-vaults`
List the vaults under `~/wiki` (one `.wiki.yml` = one vault) with size and file count.

```bash
wiki-vaults                  # same as `wiki-vaults list`
wiki-vaults ls --sort size   # `ls` is an alias of `list`; sort: location|size|id|name|files
wiki-vaults list --json
```

- Location: `bin/wiki-vaults`
- Always searches `~/wiki` only — no path argument, no whole-home scan

### `wiki-install`
Wire a vault to this llmwiki checkout on the current machine.

```bash
bin/wiki-install ~/wiki/work
```

- Location: `bin/wiki-install` (bash, finds its own repo root; macOS + Linux)
- Symlinks every `skills/sk-*` to `<vault>/.agents/skills/<name>` (absolute path) and `bin/wiki-lint` to `~/.local/bin/wiki-lint`
- Idempotent; replaces stale links; never touches a real (non-symlink) file or folder; warns if `~/.local/bin` is not on PATH
- The links are machine-specific: vaults gitignore `.agents/skills/sk-wiki-*` (in `vault-template/.gitignore`)

### Shell completion
Every CLI in `bin/` (`tdy`/`today`, `wiki-vaults`, `create-daily-note`, `wiki-digest`, `wiki-install`, `wiki-lint`, `wiki-new`, `wiki-search`, `wiki-todo`) has zsh and bash completions in `completions/`.
Adding a CLI with options? Add `completions/zsh/_<name>` and `completions/bash/<name>`; `install.sh` links every file in those dirs.
`./install.sh` symlinks them (zsh → `/opt/homebrew/share/zsh/site-functions` if writable, else
`~/.local/share/zsh/site-functions`; bash → `~/.local/share/bash-completion/completions`).
After first install in zsh: `rm -f ~/.zcompdump* && exec zsh`.

### Raycast
`raycast/` holds Raycast Script Commands for `tdy`: Log, Todo (with P1–P3 dropdown), Open Today's Note.
They call `../bin/today` relative to themselves and use the linked vault (`today link` first).
One-time manual setup per machine (not in git): Raycast → Settings → Extensions → `+` → Add Script Directory → `raycast/`.
Aliases/hotkeys live in Raycast's own settings (back up via Settings → Advanced → Export).
