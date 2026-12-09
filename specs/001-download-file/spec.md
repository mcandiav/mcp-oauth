# Feature Specification: Binary file download via MCP

**Feature Branch**: `main` (feature dir `001-download-file`)

**Created**: 2026-12-09

**Status**: Draft → Implementation

**Input**: User description: "Agregar tool `download_file` para transferir archivos binarios al sandbox de ChatGPT sin Base64 en el contexto del modelo"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Descargar binario al entorno de ejecución (Priority: P1)

Un usuario autenticado pide a ChatGPT que obtenga un archivo de su workspace (p. ej. un MP4) y lo use en Python/ffprobe dentro del sandbox, sin pegar Base64 en el chat.

**Why this priority**: Es el valor central del feature; sin materialización real no hay entrega útil.

**Independent Test**: Invocar `download_file` desde ChatGPT sobre un archivo conocido; verificar archivo físico en el sandbox, tamaño y SHA-256.

**Acceptance Scenarios**:

1. **Given** un archivo autorizado en el workspace del usuario, **When** ChatGPT llama `download_file`, **Then** recibe metadatos + `resource_link` sin Base64 en el contexto del modelo.
2. **Given** ese `resource_link`, **When** el host materializa el recurso, **Then** el archivo aparece en el entorno de ejecución con tamaño y SHA-256 iguales al original.
3. **Given** materialización exitosa, **When** se inspecciona con Python/ffprobe, **Then** el archivo es legible.

---

### User Story 2 - Seguridad de aislamiento (Priority: P2)

Ningún cliente puede usar `download_file` o `resources/read` para salir del workspace del email autenticado ni reutilizar tokens ajenos.

**Why this priority**: El servidor ya es multiusuario; un fallo aquí rompe el modelo de confianza.

**Independent Test**: Probar traversal, token ajeno, token expirado y request sin auth.

**Acceptance Scenarios**:

1. **Given** rutas con `../` o absolutas, **When** se llama `download_file`, **Then** se rechaza.
2. **Given** un token emitido para el usuario A, **When** el usuario B intenta `resources/read`, **Then** se rechaza.
3. **Given** un token expirado o manipulado, **When** se lee el recurso, **Then** se rechaza.

---

### User Story 3 - Compatibilidad con lectura textual existente (Priority: P3)

`read_file` sigue comportándose igual (incluido Base64 opcional para inline).

**Why this priority**: Evitar regresiones en clientes actuales.

**Independent Test**: Llamar `read_file` sobre un texto pequeño y confirmar contrato previo.

**Acceptance Scenarios**:

1. **Given** el servidor actualizado, **When** se usa `read_file`, **Then** input/output schemas y comportamiento previos se mantienen.

### Edge Cases

- Archivo inexistente o directorio en lugar de archivo.
- Archivo que supera `MCP_DOWNLOAD_MAX_BYTES`.
- Symlink que escapa del workspace.
- Host ChatGPT que no llama `resources/read` (regresión conocida) → resultado **NO GO** documentado, sin fallback Base64 en contexto.
- Archivos grandes que el túnel/host rechace pese a pasar el límite del servidor.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: El sistema MUST exponer la tool MCP `download_file` con entrada `relative_path`.
- **FR-002**: `download_file` MUST devolver metadatos (nombre, bytes, MIME, SHA-256, URI) sin contenido Base64 en `structuredContent` ni en texto destinado al modelo.
- **FR-003**: `download_file` MUST incluir un bloque de contenido `resource_link` consumible por el host MCP.
- **FR-004**: El servidor MUST implementar `resources/read` para URIs emitidas, devolviendo el binario solo en ese canal (`blob`).
- **FR-005**: Emisión y lectura MUST revalidar identidad OAuth/workspace del email autenticado.
- **FR-006**: MUST reutilizar el resolvedor seguro de rutas existente (sin absolutas, sin traversal, sin symlink escape).
- **FR-007**: MUST soportar límites configurables de tamaño y TTL de referencia.
- **FR-008**: MUST auditar operación sin registrar contenido binario ni credenciales.
- **FR-009**: MUST NOT modificar el contrato de `read_file`.
- **FR-010**: Si ChatGPT no materializa el archivo, el equipo MUST emitir informe NO GO con evidencias; MUST NOT sustituir silenciosamente por Base64 en contexto.

### Key Entities

- **DownloadReference**: Token opaco temporal ligado a email, ruta relativa, MIME, tamaño, SHA-256 y expiración.
- **WorkspaceFile**: Archivo real bajo el workspace del usuario autenticado.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: ChatGPT puede obtener un archivo de prueba sin Base64 visible en el contexto del modelo.
- **SC-002**: Tras materialización exitosa, tamaño y SHA-256 del archivo en el sandbox coinciden 100% con el original.
- **SC-003**: Pruebas de aislamiento (traversal, cross-user, token inválido/expirado, sin auth) rechazan el acceso en todos los casos.
- **SC-004**: `read_file` permanece operativo sin cambios de contrato.
- **SC-005**: Si la materialización falla en el host, existe un informe NO GO explícito (no se considera éxito mostrar solo URL/metadatos).

## Assumptions

- El servicio productivo corre en collab (`https://docs.at-once.cl/mcp`) y el deploy lo realiza Miguel.
- OAuth Cloudflare Access existente se reutiliza sin cambios de proveedor.
- El SDK MCP instalado soporta `resource_link` y `resources/read` (verificado en `@modelcontextprotocol/sdk` 1.29.x).
- La materialización final depende del host ChatGPT; el servidor solo implementa el contrato MCP correcto.
