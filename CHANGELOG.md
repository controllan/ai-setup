# Changelog

All notable changes to this project are documented here. Versioning follows
SemVer (`feat!`/`BREAKING CHANGE` → major, `feat` → minor, else patch —
determined from conventional commits since the previous tag). Each finished
feature branch ends with a dated entry below plus a `vX.Y.Z` tag and GitHub
release. The updater skill (`skills/update-ai-setup`) syncs local installs to
the newest version listed here.

## [Unreleased]

### Changed

- Claude Code lean lifecycle to cut token use: small changes without subagents,
  one spec with a short plan section instead of spec + plan, developers test and commit their own part,
  one combined review at the end, `tools:` allowlist per specialist.

## [1.2.0] - 2026-12-27

### Changed

- Claude Code agents pin a model tier instead of inheriting the session model:
  Haiku (coders, tests, git), Sonnet (orchestrator, reviewers, writer, UX),
  Opus (software architect only).

## [1.1.0] - 2026-12-27

### Added

- Claude Code as a harness: `claude/` (13 agents, global `CLAUDE.md`,
  settings merge, `install.sh`). The `memory` skill installs as
  `obsidian-memory`.
- Antigravity CLI as a harness: `antigravity/` (global rules, 13 agents,
  install docs) and updater support.
- `living-docs` skill (router-pattern docs).
- `public-posting-safety` skill + universal rule in all agents/AGENTS.md
  (OpenCode, Pi, Antigravity, Claude Code): before creating or editing public
  content (GitHub issue/comment/PR/review/release, public chat/web), draft
  exact text, redact secrets/private URLs/hostnames/tunnel IDs/PII/local
  paths/confidential data, wait for explicit user approval. Overrides
  conflicting skill text (including built-in `report`).

### Removed

- `golem-plugin` skill; it now lives in the plugin template repository.

### Fixed

- Updater skill loops include `living-docs`; repo lookup works from other projects.
- `living-docs` frontmatter is valid YAML.
- `visual-companion` no longer points at the OpenCode skills path.

## [1.0.0] - 2026-12-15

### Breaking

- OpenCode 2 native config: `providers`, `agents`, `plugins`, `mcp.servers`,
  ordered `permissions` with action `subagent`.
- Caveman dynamic plugin disabled: OpenCode 2 changed the plugin API and the V1
  plugin no longer loads. Skill + always-on `AGENTS.md` rules stay.

### Added

- `opencode/merge-config.py`: V1→V2 config normalization + deep merge; preserves
  live-only providers and agents, drops caveman plugin entries.
- `opencode/AGENTS.template.md`: global caveman rules template, seeded on fresh installs.
- `golem-plugin` skill: plugin API boundaries, `plugintest`, launcher local
  loop, pin/bump for `controllan/golem-*` plugin repos from
  `golem-plugin-template`.

### Changed

- Delegation wording: `Task`/`subagent_type` → `subagent`/`agent`.
- Updater and INSTALL verify V2 shape, plugin list, and agent discovery.
- SonarQube token file created during install; missing file no longer logs a
  warning.
- GitHub Actions workflows now always `runs-on: self-hosted` (never
  GitHub-hosted runners) — rule in `github-actions-engineer` agent,
  `verifying-github-actions` skill audit, `AGENTS.md` universal rule.

### Fixed

- Updater skill list now includes `golem-plugin` (9 skills).

## [0.3.0] - 2026-10-04

### Added

- Pi (`pi-coding-agent`) as second harness: shared config snapshot in `pi/`
  (models.json, settings.json, AGENTS.md, 12 agents, permission policy).
- 81 `commandcode` models (defaults `commandcode` /
  `deepseek/deepseek-v4.1-flash`); Pi packages: pi-plan-mode, rpiv-todo,
  pi-permission-system, pi-subagents.
- Updater + INSTALL.md sync Pi: install, deep-merge models/settings, copy
  agents/AGENTS.md/permission config, symlink skills, ensure packages.

### Changed

- `memory` skill is trigger-only: no session-start auto-load. Read/write happens
  only when the user refers to memory ("remember", "check memory", …).
- Pi local providers (`ollama`, `omlx`, `mtplx`, `mlx-lm`) and local settings
  keys stay machine-local; the repo never stores them.

## [0.2.0] - 2026-09-28

### Breaking

- Superpowers removed: clone, skills symlink, plugin symlink. `brainstorming`,
  `writing-plans`, `visual-companion` are vendored + adapted instead (compact
  doc style, explicit spec/plan user approval gates).
- Caveman extras pruned: `caveman-commit`, `caveman-review`, `caveman-compress`,
  `caveman-help`, `caveman-stats` skills + commands; cavecrew skill + 3 agents.
  `/caveman` command and the trimmed base skill stay.
- SonarQube MCP is opt-in: committed `"enabled": false`; enable per project via
  project `opencode.json`.
- Docs moved: `docs/superpowers/{specs,plans}` → `docs/specs`, `docs/plans`.

### Added

- Updater deep-merges `opencode.json`: repo wins, live-only provider keys
  survive, `plugin` and `skills.paths` arrays unioned.
- Repo config lists plugins `./plugins/caveman/plugin.js` and
  `opencode-cmd-provider`.
- Compact doc style for committed specs/plans (caveman ultra + Simplified
  Technical English).

### Changed

- Agent prompts and `AGENTS.md` compacted; orchestrator gained explicit spec and
  plan user-approval gates (technical-writer authors both).
- `go-review` skill compacted (content preserved); live copy kept in sync.

## [0.1.0] - 2026-09-16

Initial versioned release of the AI stack.

### Added

- 13 OpenCode agents: `orchestrator` primary entrypoint + 12 specialist
  subagents (architect, go/java/frontend/wasm developers, actions engineer,
  git-expert, ux-ui-designer, test-engineer, technical-writer, code + security
  reviewers). All inherit the session model (no per-agent pins).
- Orchestrator team lifecycle: brainstorm (superpowers skill when installed,
  ask-to-confirm, never guess) → architect/ux gates → technical-writer plan →
  per-logical-part loop (implement + e2e test → review → git-expert commit)
  → security review per finished feature/component/phase.
- `AGENTS.md` routing guardrail: Task-tool delegation to specialists only;
  `general`/`explore`/`build`/`plan` denied via `opencode.json` Task
  allowlists; `default_agent: orchestrator`; specialists are leaf workers.
- Updater skill: "update my ai-setup" refreshes the local install to the repo
  version, tracked in `~/.config/opencode/.ai-setup-version`.
- Rules: tests live in the project folder (never temp dirs); pnpm-first
  frontend toolchain; KISS / 2+ replica / no-artificial-delays standards.
