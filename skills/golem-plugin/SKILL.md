---
name: golem-plugin
description: Use when creating, editing, testing, or releasing a golem plugin — controllan/golem-* repos from golem-plugin-template, plugin.Register/Enable, plugintest tests, the launcher local-path dev loop, or the go.mod pseudo-pin + go.work bump flow (scripts/bump-golem.sh).
---

# Golem plugin

Private-core golem plugins only: core is `controllan/golem` (sibling checkout, default `../golem`), plugins are sibling repos `golem-<name>` (module `github.com/controllan/golem-<name>`). Core docs are referenced, never copied: sibling `../golem/docs/plugins.md`, `../golem/AGENTS.md`.

Custom content (blocks/items/entities, resource packs, data-driven tables, recipes, item NBT limits, world generators): see [custom-content.md](custom-content.md).

## When to use

Triggers: creating/editing/testing/releasing a golem plugin; `golem-<name>` repos; `plugin.Register`; `plugintest`; launcher local-path loop; go.work pin/bump.

| Work | Agent |
|---|---|
| Plugin code, scripts, go.mod pin | `go-developer` |
| plugintest / e2e tests | `test-engineer` |
| GitHub Actions workflows/actions | `github-actions-engineer` |
| Review | `code-reviewer`, `security-reviewer` |
| Commits | `git-expert` |
| Docs (README/AGENTS/CONTRIBUTING/skill) | `technical-writer` |

## API boundaries

- Import only `github.com/golem-mc/golem/plugin`, `github.com/golem-mc/golem/registry`, `github.com/golem-mc/golem/nbt`; `plugintest` in `_test.go` only.
- Everything else is core `internal/` and is not an API.
- Cookbook/API table: sibling core `docs/plugins.md` ("Writing a plugin", "What the launcher refuses").

## Lifecycle

- `init()` calls `plugin.Register("<name>", &<Name>{})`.
- `Enable(s plugin.Server) error`: store `s`, log via `s.Logger().Info(...)`, register commands/listeners through `s`, return the registration error. Error/panic leaves the plugin disabled, server running.
- `Disable()`: registrations made through `s` are removed by the server.
- Enable order = import-path order after worlds load; disable reverse.

## Scheduler & threading

- Listeners, commands and tick tasks run on the tick goroutine and may call anything.
- `RunAsync` may call only documented-safe calls. Pattern: keep the UUID, re-lookup via `s.Player(id)` inside `RunTask`; check handles with `IsValid` across ticks. Pointer to core `docs/plugins.md`, no copy-paste.

## Local loop

- `mise install && mise run setup` — generates `go.work` against the sibling core and verifies its HEAD equals the `go.mod` pin (`GOLEM_CORE_DIR` = relative sibling override, default `../golem`).
- `mise run dev` / `mise run build:server` — launcher local paths: `"server": "../golem"`, `"plugins": ["../golem-<name>"]`.
- Edit → restart. Plugins are trusted code, no hot reload.

## Pin & bump

- The `go.mod` pseudo-pin is the source of truth; resolution is the generated, gitignored `go.work` (`use (. ../golem)`).
- Bump: `scripts/bump-golem.sh <core-sha|tag>`.
- NEVER commit `go.work`/`go.work.sum` or any golem `replace`. Approaches B (`insteadOf`/`GOPRIVATE`) and C (committed `replace`) are rejected (spec §2).

## Testing

- E2E layer = `plugintest` in-process real-server tests: `plugintest.Start(t)` (options as needed, e.g. `plugintest.Ops("Alice")`); `Join/Run/Messages/Op/Name/Handle`; `Console/RunTicks(n)/HoldTicks()/Host()`. Import `plugintest` from `_test.go` only.
- Plain unit tests for pure logic. ≤1 test per behaviour; extend the existing test before adding; prefer table-driven.
- Waits counted in ticks (`HoldTicks`/`RunTicks`/`Messages(n)`); hold/freeze the loop when counting ticks or reading self-changing state. Stay well under 10s per test. NO `time.Sleep`-style waits, no playwright/browser e2e.

## Release flow

- Conventional Commit PR titles (squash-merged); release-please tag-only, initial version `0.1.0`, `CHANGELOG.md` created on the first release PR.
- Launcher builds plugins from source at tag; no binaries, no GoReleaser for plugins.

## Never

- No `internal/` imports; no `plugintest` outside `_test.go`.
- No committed secrets, `go.work`/`go.work.sum`, or golem `replace`.
- No sleeps/fixed waits in code/scripts/tests; no browser e2e.
- No copying core rules/docs into plugin repos — reference sibling `../golem/docs/plugins.md` and `../golem/AGENTS.md`.
