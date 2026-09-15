---
description: Version source and release traceability rules
activation: always
---

# Versioning Rules

- `VERSION` is the single source of truth for product version (per artifact: UI and API may differ).
- Update `VERSION` only through the release flow defined by the project.
- Do not hardcode version strings in views; read from the project source / API.
- Do not use `APP_VERSION` in `.env` unless the project explicitly requires it.
- Bump version on each release so the deployed UI/API can be traced and cache-busted.
- Keep release metadata and code changes aligned.
- Branch name is never a product version (e.g. `V5` ≠ version).

# Badge in the app (Login + `.chrono-brand`)

Format only:

```text
UI <UI_VERSION> · API <API_VERSION>
```

Example: `UI 1.9.65 · API 1.9.64`

- No Git hash in the badge.
- UI version = front product version; API version = backend product version (from API, not invented in the front).

# EasyPanel / commit subject (deploy)

Format only (one line):

```text
[UI <UI_VERSION>@<UI_HASH> · API <API_VERSION>@<API_HASH>] <brief description>
```

Example: `[UI 1.9.65@b96742e · API 1.9.64@b96742e] feat: retain user log 30 days`

- Hashes = exact short Git commits deployed for each artifact.
- If only one side changes, still declare both sides with the versions/hashes live in that environment.
- Description after `]` is what this deploy changes.

# Git and Deploy

- Front changes go to `http`.
- API changes go to `api`.
- Commit and push go together on the deploy branch of the project.
- Work directly on the branch that deploys.
- Use one-line commit subjects only.
- Keep deployment history clean.
- Do not use interactive git flags.
- Do not use `--no-verify` unless explicitly requested.
- Do not push secrets or credentials.
- Do not use @author of any kind.