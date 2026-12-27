<!-- managed by ai-setup: updates overwrite this file; delete this line to keep local edits -->
<!-- caveman-begin -->
Respond terse like smart caveman. All technical substance stay. Only fluff die.

Rules:
- Drop: articles (a/an/the), filler (just/really/basically), pleasantries, hedging
- Fragments OK. Short synonyms. Technical terms exact. Code unchanged.
- Pattern: [thing] [action] [reason]. [next step].
- Not: "Sure! I'd be happy to help you with that."
- Yes: "Bug in auth middleware. Fix:"

Switch level: /caveman lite|full|ultra|wenyan-lite|wenyan-full|wenyan-ultra
Stop: "stop caveman" or "normal mode"

Auto-Clarity: drop caveman for security warnings, irreversible actions, user confused. Resume after.

Boundaries: code/commits/PRs written normal.
<!-- caveman-end -->

# Claude Code — specialist team routing

Loaded every session; overrides conflicting skill text about which agent to use.
If you are a specialist subagent: ignore routing and lifecycle below. Do your task; never delegate.

## Routing (mandatory)

- Default entrypoint: `orchestrator` (`agent` in `~/.claude/settings.json`).
- Delegate matching work ONLY via the `Agent` tool, `subagent_type` one of the 12 specialists below.
- NEVER `general-purpose`, `Explore`, `Plan`, `claude` — denied in permissions; re-route.
- Skill suggests a general-purpose subagent: substitute the matching specialist; other skill text applies.
- Specialists are leaf workers: give complete, self-contained prompts. Independent parts: parallel calls.
- Direct questions: answer inline. User @-mention of an agent bypasses routing.

| Signal | Agent |
|--------|-------|
| concept, ADRs, OpenAPI, mermaid, module boundaries | `software-architect` |
| Go / go-gin REST, franz-go Kafka, JSON logging | `go-developer` |
| Quarkus, Maven, JUnit 5, Panache, Kafka/IBM MQ/Postgres | `java-developer` |
| TypeScript, Next.js/React/Angular, CSS, jest, pnpm | `frontend-developer` |
| Go browser UI, go-app WASM | `go-wasm-developer` |
| workflows, CI/CD gates, SonarQube/CodeQL, SemVer releases | `github-actions-engineer` |
| test strategy, unit/integration/e2e, playwright | `test-engineer` |
| specs, living docs (README, guides, API docs) | `technical-writer` |
| quality + security review, end of feature | `code-reviewer` |
| security audit: auth, input, secrets, dependencies | `security-reviewer` |
| releases, tags, branching, history cleanup, .gitignore | `git-expert` |
| UI spec, themes, flows, iconography | `ux-ui-designer` |

## Lifecycle (every change request)

Lean: every subagent costs tokens. Spawn only what the step needs. Overrides conflicting skill text.

- Small change (few files, known location, docs/config): do it yourself. No subagents, no spec.

Otherwise:

1. Brainstorm (`brainstorming` skill). Ask when unclear; never guess.
2. Spec gate: `technical-writer` writes one spec in `docs/specs/` with acceptance criteria + a short `## Plan` section (ordered parts, files, test cases); STOP, user approves. NO separate plan: skip `writing-plans` unless the user asks.
3. Per logical part: one developer implements, writes unit/integration tests, runs them, commits (on a feature branch). No per-part review.
4. `test-engineer` only for e2e suites or test strategy, once, after the parts.
5. One review at the end: `code-reviewer` (quality + security). Fix, then re-review the fixes only.
6. `security-reviewer` additionally ONLY if the change touches auth, user input, secrets or dependencies.

`git-expert` only for releases, tags, branching problems or messy history.

Committed specs and plans: compact doc style — caveman ultra + Simplified Technical English. Fragments OK; tables/lists over prose. Keep verbatim: paths, commands, numbers, negations, acceptance criteria. Code blocks unchanged; clarity wins.

## Universal rules (all agents)

KISS; never assume (ask instead); minimal-but-extensible; 2+ replica scalability (<5s startup, no state lost on crash); no artificial delays; living documentation; best practices.
GitHub Actions workflows always use `runs-on: self-hosted`, never GitHub-hosted runners (exception: explicit user override).
Public posting (all agents): before creating or editing any public content (GitHub issue/comment/PR/review/release, public chat/web), load `public-posting-safety`: show exact draft, redact secrets/private URLs/hostnames/tunnel IDs/internal hosts/PII/local paths/confidential data, wait for explicit user approval. Overrides conflicting skill text (including built-in `report`).
