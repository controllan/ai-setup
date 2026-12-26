#!/usr/bin/env bash
# Install the ai-setup stack for Claude Code, globally. Idempotent.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"

mkdir -p "$CLAUDE_DIR/agents" "$CLAUDE_DIR/skills"
cp "$REPO_DIR/claude/agents/"*.md "$CLAUDE_DIR/agents/"

for dir in "$REPO_DIR/skills/"*/; do
  skill="$(basename "$dir")"
  target="$skill"
  # "memory" would replace Claude Code's built-in /memory command.
  [ "$skill" = "memory" ] && target="obsidian-memory"
  mkdir -p "$CLAUDE_DIR/skills/$target"
  cp -R "$dir." "$CLAUDE_DIR/skills/$target/"
  if [ "$target" != "$skill" ]; then
    sed "s/^name: $skill\$/name: $target/" "$dir/SKILL.md" > "$CLAUDE_DIR/skills/$target/SKILL.md"
  fi
done
chmod +x "$CLAUDE_DIR/skills/visual-companion/scripts/"*.sh

# Never overwrite user instructions: only a missing file or one still marked as managed.
if [ ! -f "$CLAUDE_DIR/CLAUDE.md" ] || grep -q '^<!-- managed by ai-setup' "$CLAUDE_DIR/CLAUDE.md"; then
  [ -f "$CLAUDE_DIR/CLAUDE.md" ] && cp "$CLAUDE_DIR/CLAUDE.md" "$CLAUDE_DIR/CLAUDE.md.bak"
  cp "$REPO_DIR/claude/CLAUDE.md" "$CLAUDE_DIR/CLAUDE.md"
else
  echo "WARN: $CLAUDE_DIR/CLAUDE.md is not managed by ai-setup - not overwritten; compare and merge by hand"
fi

python3 "$REPO_DIR/claude/merge-settings.py" "$REPO_DIR/claude/settings.json" "$CLAUDE_DIR/settings.json"
echo "Claude Code install: OK ($CLAUDE_DIR). Start a new session to load it."
