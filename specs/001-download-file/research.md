# Research: MCP binary transfer for ChatGPT

**Date**: 2026-12-09  
**Feature**: `001-download-file`  
**SDK verified**: `@modelcontextprotocol/sdk@1.29.0`

## Decision

Implementar transferencia binaria mediante:

1. Tool `download_file` → respuesta con `content[].type = "resource_link"` + metadatos en `structuredContent` (sin Base64).
2. Capability/resources handler `resources/read` → `BlobResourceContents.blob` (Base64 **solo** en canal host↔servidor).

No usar Base64 en el contexto del modelo. No chunking textual. No URLs públicas permanentes.

## Mechanisms evaluated

| Mecanismo | ¿Sirve? | Notas |
|---|---|---|
| `read_file` Base64 en structuredContent | No para el objetivo | Contamina contexto; ya existe y se preserva |
| URL HTTPS pública | No | Enlace público permanente / red del sandbox |
| Widget / upload manual | No | Intervención manual prohibida |
| MCP `resource_link` + `resources/read` | Sí (condicional al host) | Camino empírico documentado |

## Evidence

1. **MCP spec**: resources binarios via `blob` Base64; tools pueden devolver `resource_link`; el link no garantiza aparición en `resources/list`.
2. **SDK 1.29.0**: exporta `ResourceTemplate`, `registerResource`, y schema `resource_link` en `CallToolResult`.
3. **Stack Overflow Agents (2026-11-14)**: materialización real a `/mnt/data` vía `resource_link` sin Base64 en contexto del modelo.
4. **Nextcloud MCP (#2005, dic 2026)**: PASS hasta ~7.86 MiB raw vía Secure MCP Tunnel (límite ~10 MiB serializado + Base64).
5. **OpenAI Community #1409031**: regresión en entorno nuevo de ChatGPT: host a veces **no** llama `resources/read` → `-32002 Unknown resource`. Autor reportó (2026-11-26) que sigue roto en el harness nuevo.

## Risks

- **Host-dependent**: devolver `resource_link` no garantiza materialización.
- **Size limits**: túneles/host pueden fallar por encima de ~7–10 MiB aunque el servidor acepte más.
- **NO GO criterion**: metadatos/URL sin archivo físico en sandbox = fallo.

## Compatibility with mcp-oauth

- OAuth JWT + workspace por email se reutilizan.
- Resolvedor de rutas existente se reutiliza.
- `read_file` no se modifica.
- Registro de tokens en memoria del proceso, TTL configurable, binding por `ownerKey` (email).

## GO / NO GO rule

- **GO**: archivo aparece en sandbox, Python/ffprobe lo abren, size y SHA-256 coinciden, sin Base64 en contexto, sin intervención manual.
- **NO GO**: cualquier fallo de materialización del host; documentar evidencias; no sustituir por Base64 en contexto.
