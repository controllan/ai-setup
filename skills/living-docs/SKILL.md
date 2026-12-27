---
name: living-docs
description: >
  Use when creating or restructuring project documentation, when a repo's AGENTS.md grows into a mega-file, when setting up docs for a new repo, or whenever a change must keep docs in sync. Router pattern: slim AGENTS.md index over focused docs/*.md topics, a state/changelog doc, and update-the-routed-doc rules tied to each change.
---

# Living Docs (Router Pattern)

Documentation that any model can pick up cold and that stays true as the
code moves. One slim router + focused topic docs + a state file — never
one mega AGENTS.md.

## Structure

```
AGENTS.md                 <- router ONLY (aim < 60 lines)
docs/
  architecture.md         <- how the code is put together, subsystem map, invariants
  building.md             <- setup, build/test commands, generation steps
  <operations>.md         <- local server / deploy / runbook topics
  state.md                <- current status, open issues, append-only changelog
  <domain>.md             <- feature reference, deviations, specs, ...
README.md                 <- human-facing summary + link to AGENTS.md
```

Rules:

- **AGENTS.md is a router, not a document.** It contains: one-line repo
  purpose, sibling-repo pointers, a task→doc router table, and a short
  golden-rules list. Nothing else. If a section needs detail, it belongs
  in the routed doc.
- **One topic per doc.** Split when a doc mixes concerns or passes
  ~150 lines. Name files by topic (`architecture.md`, `building.md`,
  `local-server.md`), not by category dumps (`misc.md`).
- **No duplication.** Each fact lives in exactly one doc; other docs link
  to it. The router never paraphrases routed content.
- **`state.md` is append-only history.** Current status snapshot (rewrite
  freely) + open-issue pointers + dated changelog entries (append-only).
  A fresh session reads it to learn what happened and what is blocked.
- **README stays human-level**: what it is, how to run it, link to
  AGENTS.md. Feature detail that changes often goes to routed docs.

## Keeping docs alive (the actual point)

Every code change updates the doc that owns the topic **in the same
commit**:

| Change | Update |
|---|---|
| New/changed subsystem, file, invariant | `architecture.md` |
| New/changed command, flag, build step | `building.md` / ops doc |
| Behavior deviates from upstream/spec | deviations doc (e.g. `differences.md`) |
| Feature added/changed user-visibly | README feature list + routed doc |
| Status, known bug, milestone | `state.md` snapshot + changelog entry |
| New routed topic | new `docs/<topic>.md` **and** a router row |

Verification before committing doc changes: every router link resolves,
no routed doc contradicts another, `state.md` snapshot matches reality
(branch, open issues), changelog got its entry.

## Anti-patterns

- Mega AGENTS.md (>150 lines of prose) — split it.
- Docs that only get written at creation and rot — the update table above
  is mandatory, not aspirational.
- Changelog in git log only — future sessions don't read history first;
  `state.md` is the entry point.
- Copying the same fact into README + AGENTS + topic doc "for safety".
- Router rows with no target file, or target files with no router row.

## When to apply

- New repo/project (bounded or architectural work): scaffold AGENTS.md
  router + `docs/` topics sized to the project — tiny repos may start
  with just `state.md` + one topic doc; don't invent empty files.
- Existing repo whose AGENTS.md is a mega-file: split along topic lines,
  keep every fact (move, don't rewrite from memory), add the router.
- Any change in a repo that already follows the pattern: update the
  routed doc in the same commit; if you touched a routed topic and the
  doc is now wrong, fixing it is part of the task, not a follow-up.
