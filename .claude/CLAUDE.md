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
