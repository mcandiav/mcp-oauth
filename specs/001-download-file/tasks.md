# Tasks: Binary file download via MCP

**Input**: Design documents from `/specs/001-download-file/`

**Prerequisites**: plan.md, spec.md, research.md

## Phase 1: Speckit artefacts

- [x] T001 Create `specs/001-download-file/` with spec/plan/research/tasks/contracts
- [x] T002 [P] Write research findings and GO/NO GO criteria

## Phase 2: Foundational

- [x] T003 Verify SDK `resource_link` / `registerResource` / `ResourceTemplate` in installed SDK
- [x] T004 Add download env vars to `.env.example` and health payload

## Phase 3: User Story 1 - download_file (P1)

- [x] T005 [US1] Implement in-memory download token registry with TTL purge in `server.mjs`
- [x] T006 [US1] Register `ResourceTemplate` `mcp-oauth://files/{token}` with blob `resources/read`
- [x] T007 [US1] Implement tool `download_file` returning `resource_link` + metadata only
- [x] T008 [US1] Audit logs without binary/credentials

## Phase 4: User Story 2 - security (P2)

- [x] T009 [US2] Enforce ownerKey match, expiry, path resolver, size limit on issue and read
- [x] T010 [US2] Ensure no absolute paths exposed in responses

## Phase 5: User Story 3 - compatibility (P3)

- [x] T011 [US3] Leave `read_file` contract untouched
- [x] T012 [US3] Update README tool table + bitácora

## Phase 6: Polish

- [x] T013 Commit aislado + push a GitHub (deploy collab lo hace Miguel)
- [ ] T014 Evidencia ChatGPT post-deploy: GO o NO GO documentado
