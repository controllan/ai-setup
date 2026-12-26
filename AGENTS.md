# AGENTS.md — Routing

Loaded every session; overrides conflicting skill text about which agent to use.

## Routing (mandatory)

- Default entrypoint: `orchestrator` — brainstorms, routes specialists, enforces lifecycle.
- Delegate ONLY via `subagent`, `agent` one of 12 specialists:
  `software-architect`, `go-developer`, `java-developer`, `frontend-developer`,
  `go-wasm-developer`, `github-actions-engineer`, `git-expert`, `ux-ui-designer`,
  `test-engineer`, `technical-writer`, `code-reviewer`, `security-reviewer`.
- Claude Code: the tool is `Agent` (`subagent_type`); the denied built-ins are `general-purpose`, `Explore`, `Plan`, `claude`.
- NEVER invoke `subagent` with `agent` `general`, `explore`, `build`, `plan` — denied in `subagent` permissions; re-route.
- Skill suggesting a general-purpose subagent: substitute the matching specialist; other skill text applies.
- Specialists are leaf workers with no `subagent` access — never ask them to delegate; give complete, self-contained prompts.
- Direct `@mention` by the user always bypasses routing.

Committed specs and plans: compact doc style — caveman ultra + Simplified Technical English. Fragments OK; tables/lists over prose. Keep verbatim: paths, commands, numbers, negations, acceptance criteria. Code blocks unchanged; clarity wins.

## Universal rules (all agents)

KISS; never assume (ask instead); minimal-but-extensible; 2+ replica scalability
(<5s startup, no state lost on crash); no artificial delays; living documentation; best practices.
GitHub Actions workflows always use `runs-on: self-hosted`, never GitHub-hosted runners (exception: explicit user override).
Public posting (all agents): before creating or editing any public content (GitHub issue/comment/PR/review/release, public chat/web), load `public-posting-safety`: show exact draft, redact secrets/private URLs/hostnames/tunnel IDs/internal hosts/PII/local paths/confidential data, wait for explicit user approval. Overrides conflicting skill text (including built-in `report`).
