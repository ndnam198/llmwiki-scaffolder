# This directory is an LLM Wiki vault

Read `.wiki.yml` before writing anything. The `wiki-*` skills define how this
vault works; `wiki-core` is the contract they share.

## Non-negotiable

- **This is the only vault this session touches.** Never read or write another
  vault, whatever the reason. If a question needs the other one, say so and stop.
- **`Daily/` and `Inbox/` are append-only.** Never edit or delete an existing line.
- **Entity pages are merged, never regenerated.** Append into the existing H2
  section, and every derived claim carries its `[[Daily/YYYY-MM-DD]]` source link.
- **Every claim traces to a source line.** No inference presented as fact.
- **`wiki-lint -w` must pass before you commit.**

## Layout

Flat entity directories — `People/ Teams/ Projects/ Services/ Companies/ Topics/`
— plus `Daily/` for raw capture and `Inbox/` for unprocessed material. The path
is a pure function of type and name: `People/Jonathan Smith.md`. Construct it;
do not search for it.

## Tools

```bash
wiki-search "query"        # ranked retrieval; -t type, -s section, --expand
wiki-new person "Name"     # scaffold a schema-valid page
wiki-lint -w               # validate
```

## Vault-specific notes

<!-- Add what only applies here: house vocabulary, which meetings get captured,
     recurring people the aliases do not yet cover, retention rules. -->
