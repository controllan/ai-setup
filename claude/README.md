# Claude Code Setup

Global Claude Code configuration mirroring the OpenCode, Pi, and Antigravity specialist team setup. Applies to all projects, in the CLI and the desktop app.

## Install

From the repo root:

```bash
bash claude/install.sh
```

Then start a new session. Re-run the same command to update. `CLAUDE_CONFIG_DIR` overrides `~/.claude`.

| Repo source | Installed to |
|---|---|
| `claude/agents/*.md` (13) | `~/.claude/agents/` |
| `skills/*` (10) | `~/.claude/skills/` |
| `claude/CLAUDE.md` | `~/.claude/CLAUDE.md` |
| `claude/settings.json` (merged) | `~/.claude/settings.json` (backup: `settings.json.bak`) |

`CLAUDE.md` is overwritten only while it keeps the `managed by ai-setup` first line. The merge keeps your own keys and unions permission lists.

## Model tiers

Set with `model:` in each file under `claude/agents/`.

| Tier | Agents |
|---|---|
| `haiku` | go-developer, java-developer, frontend-developer, go-wasm-developer, github-actions-engineer, test-engineer, git-expert |
| `sonnet` | orchestrator, code-reviewer, security-reviewer, technical-writer, ux-ui-designer |
| `opus` | software-architect |

The orchestrator pin also sets the model of the main session.

## Lean lifecycle

Keeps token use low. Differs from the other harnesses.

- Small changes: the orchestrator does them itself.
- One spec with a short `## Plan` section, one approval. No separate plan file.
- Developers write tests and commit their own part.
- One `code-reviewer` pass at the end; `security-reviewer` only for auth, user input, secrets, dependencies.
- Specialists have a fixed `tools:` list, so they get no MCP tools. Add names there if an agent needs one.

## Differences from OpenCode

| Topic | OpenCode | Claude Code |
|---|---|---|
| Default entrypoint | `default_agent` | `agent` in `settings.json` |
| Delegation | `subagent` tool, `agent` | `Agent` tool, `subagent_type` |
| Blocked built-ins | `general`, `explore`, `build`, `plan` | `general-purpose`, `Explore`, `Plan`, `claude` |
| Leaf specialists | permission `deny` | `disallowedTools: Agent` |
| Read-only reviewers | prompt rule | no `Edit`/`Write`/`NotebookEdit` |
| Models | inherit session | pinned per agent (see [Model tiers](#model-tiers)) |
| Instructions | `AGENTS.md` | `~/.claude/CLAUDE.md`; project `AGENTS.md` is read when the project has no `CLAUDE.md` |
| `memory` skill | `memory` | `obsidian-memory` (`/memory` is a built-in command) |
| Permissions | see `opencode.json` | secrets denied; `rm -rf`, `sudo`, force push ask |

Notes:

- `agent` makes the orchestrator prompt replace the default Claude Code system prompt. To undo, remove `"agent"` from `~/.claude/settings.json`, or start one session with `claude --agent claude`.
- The deny rules apply to every project, including built-in features that use those agent types.
- Permission rules do not cover every way a shell command can read a file.

## Verify

```bash
ls ~/.claude/agents/*.md | wc -l   # expect 13
ls ~/.claude/skills                # expect 10 dirs
python3 -m json.tool ~/.claude/settings.json
```

## Optional MCP servers

Not installed (OpenCode ships them disabled). Add per user when needed, with the key in your environment:

```bash
claude mcp add obsidian --scope user --env OBSIDIAN_API_KEY="$(cat ~/.config/opencode/.secrets/obsidian-api-key)" --env OBSIDIAN_HOST=127.0.0.1 --env OBSIDIAN_PORT=27124 -- uvx mcp-obsidian
```

This stores the key in `~/.claude.json`. See [Obsidian setup](../mcp/obsidian-setup.md).
