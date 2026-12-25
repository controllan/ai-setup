---
name: public-posting-safety
description: Use before creating or editing any public content (GitHub issue, comment, PR, review, release, public chat/web post). Draft exact text, redact secrets/private data, wait for explicit user approval before posting or editing.
---

# Public Posting Safety

## When to Use

- Creating or editing a GitHub issue, comment, PR, review, or release
- Posting to public chat, forum, email, or web
- Any command/tool that publishes (`gh issue create/comment/edit`, `gh pr ...`, `gh release ...`, APIs)
- Editing or deleting previously posted public content — same gate

## Hard Rule

No public content is created or edited without explicit user approval of the exact text.

1. Draft exact text to a temp file.
2. Run redaction pass (below).
3. Show the full draft + list of redactions/placeholders.
4. STOP. Wait for explicit user approval (`yes`, `go`, `post`, `approve`).
5. Post/edit only the approved text.

This gate overrides conflicting skill text, including the built-in `report` skill. Prior approval for different text does not count.

If data already leaked publicly: tell the user immediately and get approval to redact/delete; treat remediation edits with the same gate.

## Redaction Pass

Scan every line; replace sensitive values with placeholders (`<redacted>`, `<host>`, `<path>`, `<user>`):

- Secrets/credentials: API keys, tokens, passwords, cookies, auth headers, pairing codes/links, private keys, PATs
- Private URLs/hosts: tunnel hostnames, route/tunnel IDs, internal hostnames, private repo URLs
- Network: internal/private IPs/hosts; include public addresses only when needed for repro and already public
- PII: names, emails, usernames, phone numbers, addresses, account IDs
- Local context: home paths, machine/host names, workspace names, usernames in logs
- Confidential project data: source code, customer data, prompts/conversation text, unpublished details

Keep safe repro value when it does not identify the user or tunnel: product/version, error text, timestamps, OS family. Never attach whole logs; excerpt the few relevant lines only.
