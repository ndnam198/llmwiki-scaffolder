#!/usr/bin/env bash
# LLM Wiki installer.
#   ./install.sh                          install skills + CLI tools
#   ./install.sh vault ~/wiki/work work   create a vault
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_DIR="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"
BIN_DIR="${WIKI_BIN_DIR:-$HOME/.local/bin}"
# zsh: defaults to Homebrew's site-functions when writable (already on fpath)
if [ -z "${WIKI_ZSH_COMP_DIR:-}" ]; then
  if [ -d /opt/homebrew/share/zsh/site-functions ] && [ -w /opt/homebrew/share/zsh/site-functions ]; then
    WIKI_ZSH_COMP_DIR=/opt/homebrew/share/zsh/site-functions
  else
    WIKI_ZSH_COMP_DIR="$HOME/.local/share/zsh/site-functions"
  fi
fi
BASH_COMP_DIR="${WIKI_BASH_COMP_DIR:-$HOME/.local/share/bash-completion/completions}"

log() { printf '  %s\n' "$*"; }

install_completions() {
  mkdir -p "$WIKI_ZSH_COMP_DIR" "$BASH_COMP_DIR"
  for f in "$REPO"/completions/zsh/_*; do
    ln -sfn "$f" "$WIKI_ZSH_COMP_DIR/$(basename "$f")"
    log "zsh    $WIKI_ZSH_COMP_DIR/$(basename "$f")"
  done
  for f in "$REPO"/completions/bash/*; do
    ln -sfn "$f" "$BASH_COMP_DIR/$(basename "$f")"
    log "bash   $BASH_COMP_DIR/$(basename "$f")"
  done
  # bash-completion loads on demand by command name; tdy shares today's script
  ln -sfn "$REPO/completions/bash/tdy" "$BASH_COMP_DIR/today"
  log "note   new zsh completions need: rm -f ~/.zcompdump* && exec zsh"
  case "$WIKI_ZSH_COMP_DIR" in
    /opt/homebrew/*) ;;  # already on fpath
    *) log "NOTE: add before compinit in ~/.zshrc: fpath=($WIKI_ZSH_COMP_DIR \$fpath)" ;;
  esac
}

install_pack() {
  log "repo: $REPO"
  mkdir -p "$SKILLS_DIR" "$BIN_DIR"

  # Symlinked, not copied: one source of truth, every vault gets fixes for free (ADR-0006).
  for skill in "$REPO"/skills/*/; do
    name="$(basename "$skill")"
    ln -sfn "$skill" "$SKILLS_DIR/$name"
    log "skill  $SKILLS_DIR/$name -> $name"
  done

  for tool in "$REPO"/bin/wiki-* "$REPO"/bin/create-daily-note "$REPO"/bin/today "$REPO"/bin/tdy; do
    name="$(basename "$tool")"
    ln -sfn "$tool" "$BIN_DIR/$name"
    log "bin    $BIN_DIR/$name"
  done

  install_completions

  echo
  if ! command -v wiki-search >/dev/null 2>&1; then
    log "WARNING: $BIN_DIR is not on your PATH. Add to ~/.zshrc:"
    log "  export PATH=\"\$HOME/.local/bin:\$PATH\""
  else
    log "wiki-search resolves: $(command -v wiki-search)"
  fi

  echo
  log "checking tools:"
  for t in rg fd git python3; do
    printf '    %-10s %s\n' "$t" "$(command -v "$t" 2>/dev/null || echo 'MISSING (required)')"
  done
  for t in pdftotext tesseract qmd; do
    printf '    %-10s %s\n' "$t" "$(command -v "$t" 2>/dev/null || echo '- (optional)')"
  done
}

# Point a vault's shared, non-data files back at this repo. Idempotent, and
# safe to re-run - it is also how a vault is repaired after the repo moves.
link_shared() {
  local dest="$1"
  mkdir -p "$dest/.wiki" "$dest/.githooks"
  ln -sfn "$REPO/templates/schema.json"        "$dest/.wiki/schema.json"
  ln -sfn "$REPO/vault-template/.githooks/pre-commit" "$dest/.githooks/pre-commit"

  if [ -d "$dest/.git" ]; then
    git -C "$dest" config core.hooksPath .githooks
    # These symlinks are machine-local wiring, not vault content. Committing
    # them would ship absolute paths to whoever clones the vault, and break on
    # any machine where the repo lives elsewhere. install.sh sync recreates
    # them, so git never needs to carry them. .git/info/exclude keeps this out
    # of the user's own .gitignore.
    local ex="$dest/.git/info/exclude"
    mkdir -p "$(dirname "$ex")"
    for pat in "/.wiki/" "/.githooks/"; do
      grep -qxF "$pat" "$ex" 2>/dev/null || echo "$pat" >> "$ex"
    done
    git -C "$dest" rm -r --cached --quiet --ignore-unmatch .wiki .githooks 2>/dev/null || true
  fi
  return 0
}

# Update existing vaults after this repo changes or moves.
sync_vaults() {
  [ "$#" -gt 0 ] || { echo "usage: install.sh sync <vault-path>..." >&2; exit 2; }
  install_pack
  echo
  for dest in "$@"; do
    if [ ! -f "$dest/.wiki.yml" ]; then
      log "skip   $dest - not a vault (no .wiki.yml)"
      continue
    fi
    link_shared "$dest"
    log "synced $dest"
    # CLAUDE.md is per-vault and never overwritten - but an old one that
    # duplicates the contract will contradict sk-wiki-core as sk-wiki-core evolves.
    if grep -q "Non-negotiable" "$dest/CLAUDE.md" 2>/dev/null; then
      log "  WARNING: CLAUDE.md restates the sk-wiki-core contract and has drifted."
      log "  Replace its generic half with a pointer - see vault-template/CLAUDE.md."
      log "  Your own 'Vault-specific notes' section is worth keeping."
    fi
  done
}

init_vault() {
  local dest="${1:?usage: install.sh vault <path> <work|personal>}"
  local class="${2:?usage: install.sh vault <path> <work|personal>}"
  local id; id="$(basename "$dest")"

  [ -e "$dest/.wiki.yml" ] && { echo "refusing: $dest is already a vault" >&2; exit 1; }

  mkdir -p "$dest"
  # -n so an existing directory is never clobbered
  cp -Rn "$REPO/vault-template/." "$dest/"

  # Tooling is linked, not copied, so fixes reach existing vaults (ADR-0006).
  # Only .wiki.yml and CLAUDE.md stay real files - they are per-vault data.
  link_shared "$dest"

  local today; today="$(date +%Y-%m-%d)"
  python3 - "$dest/.wiki.yml" "$id" "$class" "$today" <<'PY'
import sys, re, pathlib
p, vid, cls, today = pathlib.Path(sys.argv[1]), sys.argv[2], sys.argv[3], sys.argv[4]
s = p.read_text()
s = re.sub(r"^id: .*$", f"id: {vid}", s, count=1, flags=re.M)
s = re.sub(r"^name: .*$", f"name: {vid.title()} Wiki", s, count=1, flags=re.M)
s = re.sub(r"^class: .*$", f"class: {cls}", s, count=1, flags=re.M)
s = re.sub(r"^created: .*$", f"created: {today}", s, count=1, flags=re.M)
p.write_text(s)
PY

  if [ ! -d "$dest/.git" ]; then
    git -C "$dest" init -q
    git -C "$dest" config core.hooksPath .githooks
    git -C "$dest" add -A
    # git is the review surface and the undo (ADR-0005) - but a missing identity
    # must not leave a half-created vault behind.
    if ! git -C "$dest" commit -qm "wiki: initialise $id vault ($class)" 2>/dev/null; then
      log "NOTE: could not commit - git identity not set. The vault is fine; run:"
      log "  git config --global user.name  \"Your Name\""
      log "  git config --global user.email \"you@example.com\""
      log "  git -C $dest add -A && git -C $dest commit -m 'wiki: initialise $id vault'"
    fi
  fi

  log "vault ready: $dest  (class=$class, id=$id)"
  log "its own git repo, hooks enabled, no remote set"
  log "next: cd $dest && claude"
}

case "${1:-install}" in
  install) install_pack ;;
  vault)   shift; init_vault "$@" ;;
  sync)    shift; sync_vaults "$@" ;;
  *) echo "usage: install.sh [install | vault <path> <work|personal> | sync <vault>...]" >&2
     exit 2 ;;
esac
