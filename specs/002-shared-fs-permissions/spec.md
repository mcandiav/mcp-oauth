# Feature Specification: Shared filesystem permissions with Nextcloud

**Created**: 2026-12-09  
**Status**: Implementation  
**Version**: 1.0.1

## Summary

Garantizar que directorios y archivos creados por `mcp-oauth` sobre el volumen compartido con Nextcloud (`/srv/workspace`) usen grupo `33`, directorios `2775` y archivos `664`, sin romper el aislamiento OAuth.

## Requirements

- **FR-001**: El proceso MUST aplicar `umask 002` al iniciar y registrar uid/gid/umask efectivos.
- **FR-002**: Directorios creados por MCP MUST quedar en modo `2775`.
- **FR-003**: Archivos ordinarios escritos por MCP MUST quedar en modo `664`.
- **FR-004**: El contenedor SHOULD ejecutarse como UID/GID `33:33`.
- **FR-005**: Si el proceso es root, MAY corregir ownership a `MCP_SHARED_FS_UID:GID`.
- **FR-006**: El aislamiento por email autenticado MUST permanecer intacto.
- **FR-007**: No deploy sin aprobación explícita.

## Success Criteria

- Nuevos dirs/files creados por MCP son editables desde Nextcloud.
- Nextcloud puede crear archivos legibles/escribibles por MCP en el mismo árbol.
- `/health` reporta identidad de proceso y modos compartidos.
