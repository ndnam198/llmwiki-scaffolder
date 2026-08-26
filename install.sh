#!/usr/bin/env bash
# LLM Wiki installer.
#   ./install.sh                          install skills + CLI tools
#   ./install.sh vault ~/wiki/work work   create a vault
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_DIR="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"
BIN_DIR="${WIKI_BIN_DIR:-$HOME/.local/bin}"

log() { printf '  %s\n' "$*"; }

install_pack() {
  log "repo: $REPO"
  mkdir -p "$SKILLS_DIR" "$BIN_DIR"

  # Symlinked, not copied: one source of truth, every vault gets fixes for free (ADR-0006).
  for skill in "$REPO"/skills/*/; do
    name="$(basename "$skill")"
    ln -sfn "$skill" "$SKILLS_DIR/$name"
    log "skill  $SKILLS_DIR/$name -> $name"
  done

  for tool in "$REPO"/bin/wiki-*; do
    name="$(basename "$tool")"
    ln -sfn "$tool" "$BIN_DIR/$name"
    log "bin    $BIN_DIR/$name"
  done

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

init_vault() {
  local dest="${1:?usage: install.sh vault <path> <work|personal>}"
  local class="${2:?usage: install.sh vault <path> <work|personal>}"
  local id; id="$(basename "$dest")"

  [ -e "$dest/.wiki.yml" ] && { echo "refusing: $dest is already a vault" >&2; exit 1; }

  mkdir -p "$dest"
  # -n so an existing directory is never clobbered
  cp -Rn "$REPO/vault-template/." "$dest/"

  # Vault carries its own schema pointer so wiki-lint works even outside the repo.
  mkdir -p "$dest/.wiki"
  ln -sfn "$REPO/templates/schema.json" "$dest/.wiki/schema.json"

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
  *) echo "usage: install.sh [install | vault <path> <work|personal>]" >&2; exit 2 ;;
esac
