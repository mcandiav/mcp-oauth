# Implementation Plan: Binary file download via MCP

**Branch**: `main` | **Date**: 2026-12-09 | **Spec**: [spec.md](./spec.md)

## Summary

Agregar `download_file` y soporte `resources/read` en `server.mjs` para emitir referencias binarias temporales autenticadas, sin alterar `read_file` ni la arquitectura OAuth.

## Technical Context

**Language/Version**: Node.js (ESM)  
**Primary Dependencies**: `@modelcontextprotocol/sdk` ^1.17.4 (lock 1.29.0), Express 5, jose, zod  
**Storage**: Filesystem workspace por usuario; tokens de descarga en memoria  
**Testing**: Prueba manual/ChatGPT + casos de seguridad locales tras deploy en collab  
**Target Platform**: Contenedor Docker en EasyPanel (collab), URL `https://docs.at-once.cl/mcp`  
**Project Type**: web-service (MCP Streamable HTTP)  
**Constraints**: Sin Base64 en contexto del modelo; sin URLs públicas; sin deploy automático desde este hilo  
**Scale/Scope**: Una tool nueva + resource template; documentación Speckit + README

## Constitution Check

- Aislamiento por email: se mantiene.
- Un comando/cambio controlado: feature acotado en `server.mjs` + docs.
- No secretos en repo: solo variables nuevas documentadas en `.env.example`.
- README del producto es fuente de verdad: se actualiza junto al código.

## Project Structure

```text
specs/001-download-file/
├── spec.md
├── plan.md
├── research.md
├── tasks.md
├── contracts/download_file.md
└── checklists/requirements.md

server.mjs                 # tool + resource template + registry
.env.example               # MCP_DOWNLOAD_* 
README.md                  # tool table + bitácora
```

**Structure Decision**: Monolito actual (`server.mjs`); sin módulos nuevos salvo que el tamaño lo exija. Se implementa en el mismo archivo para mínimo impacto operativo.

## Implementation approach

1. Registry global `Map(token → { ownerKey, relativePath, mimeType, bytes, sha256, expiresAt, fileName })`.
2. Resource template `mcp-oauth://files/{token}` con `resources/read` que revalida owner + TTL + path seguro y devuelve `blob`.
3. Tool `download_file`: resuelve archivo, hashea, registra token, responde `resource_link` + metadatos.
4. Vars: `MCP_DOWNLOAD_MAX_BYTES` (default 50MB), `MCP_DOWNLOAD_TOKEN_TTL_MS` (default 15m).
5. Auditoría JSON en logs sin contenido binario.

## Complexity Tracking

Ninguna violación que requiera justificación adicional.
