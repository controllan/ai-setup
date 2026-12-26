# Antigravity CLI Setup (`agy`)

Global Antigravity CLI (`agy`) configuration mirroring the OpenCode and Pi specialist team setup.

## Architecture

- **Orchestrator (session model — `inherit`)**: Runs on whatever model you select in `/model` (recommended: **Gemini Neon (High)**). Coordinates brainstorming, specs, plans, reviews, and parallel delegation.
- **12 Specialist Subagents (Google Gemini Helium tiers)**: Invoked via `invoke_subagent` with scoped tool allowlists (no `invoke_subagent` on specialists — leaf workers enforced at tool level; no `write_file`/`edit_file` on `code-reviewer` and `security-reviewer` — read-only enforced at tool level).
- **Strict Delegation**:
  - `~/.gemini/config/AGENTS.md` applies automatically in every `agy` session (even with the default agent — no `--agent` flag needed).
  - `~/.gemini/config/agents/orchestrator.md` (`agy --agent orchestrator` or `/agents` → `orchestrator`) omits `write_file` and `edit_file` completely so edits are structurally forced through specialists.

## Model Tiering

Frontmatter `model:` sets the fallback tier (`inherit`, `flash`, `flash_lite`). The orchestrator passes exact Google model labels via `invoke_subagent(Model=...)`:

| Agent | Frontmatter `model` | `invoke_subagent` `Model` | Tool Scope |
|---|---|---|---|
| `orchestrator` | `inherit` | *(session model — Gemini Neon)* | Coordination, read, shell, delegation (no `write_file`/`edit_file`) |
| `software-architect` | `flash` | `Gemini Helium (XHigh)` | Read, write, edit, shell, web (leaf) |
| `security-reviewer` | `flash` | `Gemini Helium (XHigh)` | Read-only + shell + web (no write/edit, leaf) |
| `code-reviewer` | `flash` | `Gemini Helium (High)` | Read-only + shell + web (no write/edit, leaf) |
| `go-developer` | `flash` | `Gemini Helium (High)` | Full dev tools (leaf) |
| `java-developer` | `flash` | `Gemini Helium (High)` | Full dev tools (leaf) |
| `frontend-developer` | `flash` | `Gemini Helium (High)` | Full dev tools (leaf) |
| `go-wasm-developer` | `flash` | `Gemini Helium (High)` | Full dev tools (leaf) |
| `github-actions-engineer` | `flash` | `Gemini Helium (High)` | Full dev tools (leaf) |
| `test-engineer` | `flash` | `Gemini Helium (High)` | Full dev tools (leaf) |
| `technical-writer` | `flash` | `Gemini Helium (Medium)` | Read, write, edit, shell, web (leaf) |
| `ux-ui-designer` | `flash` | `Gemini Helium (Medium)` | Read, write, edit, shell, web (leaf) |
| `git-expert` | `flash_lite` | `Gemini Helium (Low)` | Read, write, edit, shell (leaf) |

## Directory Layout

Installed into `~/.gemini/config/` (shared automatically across Antigravity CLI, App, and IDE):

```text
~/.gemini/config/
├── AGENTS.md                 # Always-on Caveman + orchestrator routing + model matrix
├── agents/                   # 13 custom agents (orchestrator + 12 specialists)
│   ├── orchestrator.md
│   ├── software-architect.md
│   ├── security-reviewer.md
│   ├── code-reviewer.md
│   ├── go-developer.md
│   ├── java-developer.md
│   ├── frontend-developer.md
│   ├── go-wasm-developer.md
│   ├── github-actions-engineer.md
│   ├── test-engineer.md
│   ├── technical-writer.md
│   ├── ux-ui-designer.md
│   └── git-expert.md
└── skills/                   # 8 workflow & utility skills
    ├── brainstorming/
    ├── writing-plans/
    ├── visual-companion/
    ├── caveman/
    ├── go-review/
    ├── memory/
    ├── update-ai-setup/
    └── verifying-github-actions/
```

## Install

From the repo root (`REPO_DIR="$HOME/workspace/ai-setup"` or `"$HOME/ai-setup"`):

```bash
AGY_CONFIG="${AGY_CONFIG_DIR:-$HOME/.gemini/config}"
mkdir -p "$AGY_CONFIG/agents" "$AGY_CONFIG/skills"

# Global always-on rules (Caveman + orchestrator routing + model matrix)
cp "$REPO_DIR/antigravity/AGENTS.md" "$AGY_CONFIG/AGENTS.md"

# 13 custom agents (orchestrator + 12 specialists)
cp "$REPO_DIR/antigravity/agents/"*.md "$AGY_CONFIG/agents/"

# 10 skills
for skill in brainstorming writing-plans visual-companion caveman go-review memory update-ai-setup verifying-github-actions living-docs public-posting-safety; do
  mkdir -p "$AGY_CONFIG/skills/$skill"
  cp -R "$REPO_DIR/skills/$skill/." "$AGY_CONFIG/skills/$skill/"
done
chmod +x "$AGY_CONFIG/skills/visual-companion/scripts/start-server.sh" \
         "$AGY_CONFIG/skills/visual-companion/scripts/stop-server.sh"
```

## Usage

1. Select Gemini Neon in Antigravity CLI (persists across sessions):
   ```bash
   agy --model gemini-4-neon-high
   ```
   Or switch interactively inside `agy` with `/model` → **Gemini Neon (High)**.
2. Start normally (`agy`) — `~/.gemini/config/AGENTS.md` makes the default session follow the orchestrator lifecycle and delegate to the 12 Helium specialists.
3. For **strict tool-enforced delegation** (orchestrator cannot edit files directly), launch with:
   ```bash
   agy --agent orchestrator
   ```
   Or switch inside the TUI via `/agents` → `orchestrator`.
4. To make `agy` default globally to `--agent orchestrator` (`settings.json` has no `defaultAgent` key), add the `agy()` shell wrapper from [`shell/.zshrc`](../shell/.zshrc) to `~/.zshrc` (subcommands like `agy models`/`agy agents`/`agy plugin` and explicit `--agent` pass through; `command agy` bypasses the wrapper).
5. Reload skills without restarting using `/skills reload`. Monitor running subagents with `/agents` (jump to pending approvals with `Alt+J`, fast-approve with `Ctrl+K`).

## Verify

```bash
agy agents
ls "$HOME/.gemini/config/agents/"*.md | wc -l   # expect 13
for skill in brainstorming writing-plans visual-companion caveman go-review memory update-ai-setup verifying-github-actions living-docs public-posting-safety; do
  [ -f "$HOME/.gemini/config/skills/$skill/SKILL.md" ] && echo "$skill: OK" || echo "$skill: MISSING"
done
grep -q 'caveman-begin' "$HOME/.gemini/config/AGENTS.md" && echo "AGENTS.md: OK"
```

## Optional MCP Servers

Obsidian, GitHub, and SonarQube MCP servers are opt-in (disabled by default). Add any server you need globally with `agy mcp add` or in `~/.gemini/config/mcp_config.json` (see [Obsidian setup](../mcp/obsidian-setup.md)).
