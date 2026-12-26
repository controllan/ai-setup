---
name: update-ai-setup
description: >
  Use when the user asks to update, upgrade, refresh, reinstall, or sync their
  ai-setup installation — agents, skills, instructions, or config. Trigger
  phrases include "update my ai-setup", "update ai-setup", "refresh my agents",
  "refresh my skills", "sync the AI setup".
---

# Update AI Setup

Refresh an existing ai-setup installation to the repo state. Every step is idempotent — safe to re-run. Assumes `bootstrap.sh` ran at least once.

## Variables

```bash
OPENCODE_CONFIG="${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}"
REPO_DIR="$(git rev-parse --show-toplevel 2>/dev/null)"
[ -f "$REPO_DIR/claude/install.sh" ] || REPO_DIR="$HOME/ai-setup"   # current project is not ai-setup
[ -f "$REPO_DIR/claude/install.sh" ] || REPO_DIR="$HOME/workspace/ai-setup"
PI_AGENT_DIR="${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}"
AGY_CONFIG="${AGY_CONFIG_DIR:-$HOME/.gemini/config}"
```

## Workflow

### 1. Update the repo itself

```bash
cd "$REPO_DIR" && git pull --ff-only
```

No checkout on this machine? Ask where the clone lives; if none, clone it:

```bash
git clone git@github.com:controllan/ai-setup.git ~/ai-setup
```

### 1b. Newer version? (state file decides)

```bash
INSTALLED="$(cat "$OPENCODE_CONFIG/.ai-setup-version" 2>/dev/null || echo "0.0.0")"
REPO_VER="$(grep -m1 -oE '^## \[[0-9]+\.[0-9]+\.[0-9]+\]' "$REPO_DIR/CHANGELOG.md" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+')"
[ "$INSTALLED" = "$REPO_VER" ] && echo "already on v$INSTALLED — verify only" || echo "updating v$INSTALLED → v$REPO_VER"
```

Versions match: skip to step 9 (verify-only). Otherwise run steps 2–8; step 9 stamps.

### 2. Merge config (never blind-copy)

Repo wins on defined keys. Live-only providers and agents survive. `plugins` and `skills` arrays union: repo entries first, then live-only, deduped. Caveman plugin entries are dropped by the merger.

The merger also normalizes V1 config to native V2 before merging: `provider`→`providers`, `agent`→`agents`, `plugin`→`plugins`, `mcp`→`mcp.servers`, `permission.task`→`permissions` with action `subagent`, `enabled`→`disabled`.

```bash
python3 "$REPO_DIR/opencode/merge-config.py" \
  "$REPO_DIR/opencode/opencode.json" \
  "$OPENCODE_CONFIG/opencode.json"
cp "$REPO_DIR/opencode/package.json" "$OPENCODE_CONFIG/package.json"
cd "$OPENCODE_CONFIG" && npm install --no-fund --no-audit
```

Assert merge kept local providers:

```bash
python3 - "$OPENCODE_CONFIG/opencode.json" <<'PY'
import json, sys
cfg = json.load(open(sys.argv[1]))
assert "providers" in cfg and cfg["providers"], "provider config empty"
assert cfg["default_agent"] == "orchestrator", cfg.get("default_agent")
assert "opencode-cmd-provider" in cfg["plugins"], cfg["plugins"]
assert not any("caveman" in str(p) for p in cfg["plugins"]), cfg["plugins"]
print("config merge: OK")
PY
```

### 3. Agents (13 files: orchestrator + 12 specialists, no model pins)

```bash
mkdir -p "$OPENCODE_CONFIG/agents"
cp "$REPO_DIR/agents/"*.md "$OPENCODE_CONFIG/agents/"
```

### 4. Repo skills (10)

```bash
for skill in brainstorming writing-plans visual-companion caveman go-review memory update-ai-setup verifying-github-actions living-docs public-posting-safety; do
  mkdir -p "$OPENCODE_CONFIG/skills/$skill"
  cp -R "$REPO_DIR/skills/$skill/." "$OPENCODE_CONFIG/skills/$skill/"
done
chmod +x "$OPENCODE_CONFIG/skills/visual-companion/scripts/start-server.sh" \
         "$OPENCODE_CONFIG/skills/visual-companion/scripts/stop-server.sh"
```

### 5. Caveman (skill + always-on rules; plugin disabled)

Caveman ships as the trimmed skill plus the `caveman` block in `AGENTS.md`. The dynamic plugin is disabled: OpenCode 2 changed the plugin API and the V1 caveman plugin no longer loads. Do not run the upstream installer and do not add a `plugins` entry.

Remove the old plugin directory so auto-discovery cannot load it. Seed the global caveman rules only when no `AGENTS.md` exists — never overwrite user instructions:

```bash
rm -rf "$OPENCODE_CONFIG/plugins/caveman"
[ -f "$OPENCODE_CONFIG/AGENTS.md" ] || cp "$REPO_DIR/opencode/AGENTS.template.md" "$OPENCODE_CONFIG/AGENTS.md"
```

Prune extras + cavecrew (`commands/caveman.md` is kept):

```bash
rm -rf "$OPENCODE_CONFIG/skills/caveman-commit" "$OPENCODE_CONFIG/skills/caveman-review" \
       "$OPENCODE_CONFIG/skills/caveman-compress" "$OPENCODE_CONFIG/skills/caveman-help" \
       "$OPENCODE_CONFIG/skills/caveman-stats" "$OPENCODE_CONFIG/skills/cavecrew"
rm -f "$OPENCODE_CONFIG/commands/caveman-commit.md" "$OPENCODE_CONFIG/commands/caveman-review.md" \
      "$OPENCODE_CONFIG/commands/caveman-compress.md" "$OPENCODE_CONFIG/commands/caveman-help.md" \
      "$OPENCODE_CONFIG/commands/caveman-stats.md"
rm -f "$OPENCODE_CONFIG/agents/cavecrew-builder.md" "$OPENCODE_CONFIG/agents/cavecrew-investigator.md" \
      "$OPENCODE_CONFIG/agents/cavecrew-reviewer.md"
```

Safe to re-run.

### 6. Remove superpowers artifacts

```bash
rm -rf "$OPENCODE_CONFIG/superpowers" "$OPENCODE_CONFIG/skills/superpowers"
rm -f "$OPENCODE_CONFIG/plugins/superpowers.js"
```

### 7. Pi (dual harness)

Source of truth: `pi/` in the repo. Existing installs keep local providers — the merge never drops provider keys absent from the repo.

Ensure Pi is installed and the agent dir exists:

```bash
command -v pi >/dev/null || brew install pi-coding-agent
brew outdated pi-coding-agent >/dev/null 2>&1 && brew upgrade pi-coding-agent || true
mkdir -p "$PI_AGENT_DIR"
```

Merge `pi/models.json` into live `models.json` (repo wins; live-only provider keys survive; python3 stdlib). Result: `commandcode` from repo (81 models); `ollama`, `omlx`, `mtplx`, `mlx-lm` untouched. Assert: no live-only provider lost.

```bash
python3 - "$REPO_DIR/pi/models.json" "$PI_AGENT_DIR/models.json" <<'PY'
import json, sys

repo_path, live_path = sys.argv[1], sys.argv[2]
repo = json.load(open(repo_path))
try:
    live = json.load(open(live_path))
except FileNotFoundError:
    live = {}

# No array unions: repo values replace. Live-only provider keys survive by dict merge.
UNION_PATHS = set()

def merge(repo_val, live_val, path):
    if isinstance(repo_val, dict) and isinstance(live_val, dict):
        out = dict(live_val)
        for key, value in repo_val.items():
            out[key] = merge(value, live_val[key], path + (key,)) if key in live_val else value
        return out
    if isinstance(repo_val, list) and isinstance(live_val, list) and path in UNION_PATHS:
        out = []
        for item in repo_val + live_val:
            if item not in out:
                out.append(item)
        return out
    return repo_val

merged = merge(repo, live, ())
# Belt-and-braces: never lose a live-only provider entry.
lost = [key for key in live.get("providers", {}) if key not in merged.get("providers", {})]
assert not lost, "local providers lost: " + ", ".join(lost)
with open(live_path, "w") as fh:
    fh.write(json.dumps(merged, indent=2, ensure_ascii=False) + "\n")
print("merged " + live_path)
PY
```

Merge `pi/settings.json` (repo wins; `packages` unioned repo-first, deduped; live-only keys like `theme`, `lastChangelogVersion` preserved).

```bash
python3 - "$REPO_DIR/pi/settings.json" "$PI_AGENT_DIR/settings.json" <<'PY'
import json, sys

repo_path, live_path = sys.argv[1], sys.argv[2]
repo = json.load(open(repo_path))
try:
    live = json.load(open(live_path))
except FileNotFoundError:
    live = {}

# Arrays unioned instead of replaced: repo entries first, then live-only entries, deduped.
UNION_PATHS = {("packages",)}

def merge(repo_val, live_val, path):
    if isinstance(repo_val, dict) and isinstance(live_val, dict):
        out = dict(live_val)
        for key, value in repo_val.items():
            out[key] = merge(value, live_val[key], path + (key,)) if key in live_val else value
        return out
    if isinstance(repo_val, list) and isinstance(live_val, list) and path in UNION_PATHS:
        out = []
        for item in repo_val + live_val:
            if item not in out:
                out.append(item)
        return out
    return repo_val

merged = merge(repo, live, ())
with open(live_path, "w") as fh:
    fh.write(json.dumps(merged, indent=2, ensure_ascii=False) + "\n")
print("merged " + live_path)
PY
```

Copy repo files over live (repo wins):

```bash
mkdir -p "$PI_AGENT_DIR/agents" "$PI_AGENT_DIR/extensions/pi-permission-system"
cp "$REPO_DIR/pi/AGENTS.md" "$PI_AGENT_DIR/AGENTS.md"
cp "$REPO_DIR/pi/agents/"*.md "$PI_AGENT_DIR/agents/"
cp "$REPO_DIR/pi/extensions/pi-permission-system/config.json" "$PI_AGENT_DIR/extensions/pi-permission-system/config.json"
```

Symlink skills — `$OPENCODE_CONFIG/skills` is the only skills source. Real dir → warn + skip (never delete user data); symlink → replace:

```bash
if [ -d "$PI_AGENT_DIR/skills" ] && [ ! -L "$PI_AGENT_DIR/skills" ]; then
  echo "WARN: skills is a real dir — skipping symlink"
else
  rm -f "$PI_AGENT_DIR/skills" && ln -sfn "$OPENCODE_CONFIG/skills" "$PI_AGENT_DIR/skills"
fi
```

Ensure packages:

```bash
for pkg in @narumitw/pi-plan-mode @juicesharp/rpiv-todo @gotgenes/pi-permission-system @tintinweb/pi-subagents; do
  pi list | grep -q "npm:$pkg" || pi install "npm:$pkg"
done
```

### 7b. Antigravity CLI (`agy`, when installed)

Source of truth: `antigravity/` + `skills/` in the repo. Runs whenever `agy` is on `PATH` or `~/.gemini/config` exists:

```bash
if command -v agy >/dev/null 2>&1 || [ -d "$AGY_CONFIG" ]; then
  mkdir -p "$AGY_CONFIG/agents" "$AGY_CONFIG/skills"
  cp "$REPO_DIR/antigravity/AGENTS.md" "$AGY_CONFIG/AGENTS.md"
  cp "$REPO_DIR/antigravity/agents/"*.md "$AGY_CONFIG/agents/"
  for skill in brainstorming writing-plans visual-companion caveman go-review memory update-ai-setup verifying-github-actions living-docs public-posting-safety; do
    mkdir -p "$AGY_CONFIG/skills/$skill"
    cp -R "$REPO_DIR/skills/$skill/." "$AGY_CONFIG/skills/$skill/"
  done
  chmod +x "$AGY_CONFIG/skills/visual-companion/scripts/start-server.sh" \
           "$AGY_CONFIG/skills/visual-companion/scripts/stop-server.sh"
fi
```

### 7c. Claude Code (when installed)

Source of truth: `claude/` + `skills/`. Global, idempotent; run it even when step 1b says verify-only:

```bash
if command -v claude >/dev/null 2>&1 || [ -d "${CLAUDE_CONFIG_DIR:-$HOME/.claude}" ]; then
  bash "$REPO_DIR/claude/install.sh"
fi
```

A `WARN` about `CLAUDE.md` means the user owns that file: report it, do not overwrite.

### 8. AGENTS.md routing guardrail

Offer to copy it into the current project — ask first, never overwrite an existing project `AGENTS.md` without confirmation:

```bash
cp "$REPO_DIR/AGENTS.md" /path/to/your/project/AGENTS.md
```

### 9. Verify + stamp

```bash
python3 -m json.tool "$OPENCODE_CONFIG/opencode.json" >/dev/null && echo "config JSON: OK" || echo "config JSON: INVALID"
python3 - "$OPENCODE_CONFIG/opencode.json" <<'PY'
import json, sys
cfg = json.load(open(sys.argv[1]))
assert cfg["mcp"]["servers"]["sonarqube"]["disabled"] is True, "sonarqube must be disabled"
assert cfg["default_agent"] == "orchestrator", cfg.get("default_agent")
assert "opencode-cmd-provider" in cfg["plugins"], cfg["plugins"]
assert not any("caveman" in str(p) for p in cfg["plugins"]), cfg["plugins"]
assert cfg.get("providers"), "provider config empty"
for name in ("orchestrator", "go-developer", "security-reviewer"):
    assert name in cfg["agents"], "agent missing from config: " + name
print("config merge: OK")
PY
python3 - "$OPENCODE_CONFIG/opencode.json" <<'PY'
import json, sys
cfg = json.load(open(sys.argv[1]))
allowed = {r["resource"] for r in cfg["agents"]["orchestrator"]["permissions"] if r["effect"] == "allow"}
expected = {"software-architect", "go-developer", "java-developer", "frontend-developer",
            "go-wasm-developer", "github-actions-engineer", "git-expert", "ux-ui-designer",
            "test-engineer", "technical-writer", "code-reviewer", "security-reviewer"}
assert allowed == expected, (allowed, expected)
print("subagent allowlist: OK")
PY
opencode --version
for skill in brainstorming writing-plans visual-companion caveman go-review memory update-ai-setup verifying-github-actions living-docs public-posting-safety; do
  [ -f "$OPENCODE_CONFIG/skills/$skill/SKILL.md" ] && echo "$skill: OK" || echo "$skill: MISSING"
done
[ -x "$OPENCODE_CONFIG/skills/visual-companion/scripts/start-server.sh" ] && echo "companion scripts: OK" || echo "companion scripts: MISSING"
[ ! -e "$OPENCODE_CONFIG/superpowers" ] && [ ! -e "$OPENCODE_CONFIG/skills/superpowers" ] && [ ! -e "$OPENCODE_CONFIG/plugins/superpowers.js" ] && echo "superpowers removed: OK" || echo "superpowers artifacts: FOUND"
[ ! -e "$OPENCODE_CONFIG/skills/cavecrew" ] && [ ! -e "$OPENCODE_CONFIG/skills/caveman-commit" ] && echo "prune: OK" || echo "prune: INCOMPLETE"
[ ! -e "$OPENCODE_CONFIG/plugins/caveman" ] && echo "caveman plugin disabled: OK" || echo "caveman plugin still present: FIX"
ls "$OPENCODE_CONFIG/agents/"*.md | wc -l   # repo ships 13; older extra agents may remain
grep -rn "^model:" "$OPENCODE_CONFIG/agents/" && echo "MODEL PINS: fix" || echo "no model pins: OK"
echo "=== Pi (dual harness) ==="
pi --version
python3 -m json.tool "$PI_AGENT_DIR/models.json" >/dev/null && echo "pi models JSON: OK" || echo "pi models JSON: INVALID"
python3 - "$PI_AGENT_DIR/models.json" <<'PY'
import json, sys
providers = json.load(open(sys.argv[1]))["providers"]
assert "commandcode" in providers, "commandcode provider missing"
assert len(providers["commandcode"]["models"]) == 81, "expected 81 commandcode models, got " + str(len(providers["commandcode"]["models"]))
print("pi models: 81 commandcode models: OK")
PY
python3 - "$PI_AGENT_DIR/settings.json" <<'PY'
import json, sys
cfg = json.load(open(sys.argv[1]))
for pkg in ("npm:@narumitw/pi-plan-mode", "npm:@juicesharp/rpiv-todo", "npm:@gotgenes/pi-permission-system", "npm:@tintinweb/pi-subagents"):
    assert pkg in cfg["packages"], "package missing: " + pkg
assert cfg["defaultProvider"] == "commandcode", cfg["defaultProvider"]
assert cfg["defaultModel"] == "deepseek/deepseek-v4.1-flash", cfg["defaultModel"]
print("pi settings: OK")
PY
ls "$PI_AGENT_DIR/agents/"*.md | wc -l   # expect 12
[ -L "$PI_AGENT_DIR/skills" ] && [ "$(readlink "$PI_AGENT_DIR/skills")" = "$OPENCODE_CONFIG/skills" ] && echo "pi skills symlink: OK" || echo "pi skills symlink: MISSING"
for pkg in @tintinweb/pi-subagents @narumitw/pi-plan-mode @juicesharp/rpiv-todo @gotgenes/pi-permission-system; do pi list | grep -q "npm:$pkg" && echo "pi pkg $pkg: OK" || echo "pi pkg $pkg: MISSING"; done
if command -v agy >/dev/null 2>&1 || [ -d "$AGY_CONFIG/agents" ]; then
  echo "=== Antigravity CLI ==="
  ls "$AGY_CONFIG/agents/"*.md | wc -l   # expect 13
  grep -q 'caveman-begin' "$AGY_CONFIG/AGENTS.md" && echo "agy AGENTS.md: OK" || echo "agy AGENTS.md: MISSING"
  for skill in brainstorming writing-plans visual-companion caveman go-review memory update-ai-setup verifying-github-actions living-docs public-posting-safety; do
    [ -f "$AGY_CONFIG/skills/$skill/SKILL.md" ] && echo "agy skill $skill: OK" || echo "agy skill $skill: MISSING"
  done
  command -v agy >/dev/null 2>&1 && agy agents || true
fi
```

On success, stamp the version:

```bash
echo "$REPO_VER" > "$OPENCODE_CONFIG/.ai-setup-version"
```

## Releasing a new version (maintainer — inside the ai-setup repo)

Every finished feature branch that changes the stack ends with a release:

1. **Determine the bump** from conventional commits since the last tag:
   ```bash
   git fetch --tags
   git log "$(git describe --tags --abbrev=0 2>/dev/null || git rev-list --max-parents=0 HEAD)"..HEAD --pretty=format:'%s'
   ```
   `feat!`/`BREAKING CHANGE` → major, `feat` → minor, anything else → patch.
2. **CHANGELOG.md**: move the `## [Unreleased]` entries under a new
   `## [X.Y.Z] - YYYY-MM-DD` heading; leave a fresh empty `## [Unreleased]`
   on top.
3. **Commit, tag, push**: `docs: release vX.Y.Z`, then
   `git tag -a vX.Y.Z -m "vX.Y.Z" && git push --follow-tags` (annotated — `--follow-tags` ignores lightweight tags).
4. **GitHub release** (needs `gh auth status` green — see INSTALL.md Step 10):
   ```bash
   gh release create "vX.Y.Z" --title "vX.Y.Z" --notes "See CHANGELOG.md"
   ```

Users pick the release up automatically next time they say "update my ai-setup".

### Maintaining the commandcode model list

`pi/models.json` is a manual snapshot; `pi update` refreshes Pi bundled catalogs only. Regenerate with `MODEL_DEALS` keys from `~/.cache/opencode/packages/opencode-cmd-provider@latest/node_modules/opencode-cmd-provider/dist/src/deals/catalog.js`, enrich `reasoning`/`thinkingLevelMap`/`compat`/`contextWindow`/`maxTokens`/`input`/`cost` from the pi bundled catalogs (`.../pi-ai/dist/providers/data/*.json`), and keep local providers (`ollama`, `omlx`, `mtplx`, `mlx-lm`) out of the repo copy.

## Rules

- Ask before overwriting a project's `AGENTS.md` or installing anything the user previously declined.
- Never commit or print secrets (`.secrets/` contents stay private).
- End with a compact OK/MISSING table. Tell the user to restart their opencode session and any running Pi session so the new agents, skills, and config take effect.
