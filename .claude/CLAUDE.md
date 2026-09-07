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

### `today`
Quick actions against today's daily note — scaffolds the note first if needed.

```bash
today ~/wiki/work view              # open today's note in hx
today ~/wiki/work todo "free text"  # append to the TODO section
today ~/wiki/work log "free text"   # append to the Log section
```

- Location: `bin/today`
- Symlinked to: `~/.local/bin/today`
- `todo` appends `- [ ] "text" (time added: HH-MM-SS-DDMMYYYY)` to `## TODO`
- `log` appends `- "text" (time added: HH-MM-SS-DDMMYYYY)` to `## Log`
- Inserts the section (in schema order) if a legacy note predates it
- `view` execs `hx` on the note file

Use this for fast daily-note capture without opening an editor first.
