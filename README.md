# mcp-oauth

Servidor MCP HTTP multiusuario para exponer operaciones controladas de filesystem sobre workspaces aislados por usuario autenticado con Cloudflare Access.

Este proyecto nace como copia/evolución de `docs-mcp`, pero cambia el requisito central: ya no debe existir una raíz documental común para todos los usuarios. `mcp-oauth` debe publicar un solo endpoint MCP y resolver automáticamente el workspace permitido a partir del email autenticado.

Este `README.md` es la fuente de verdad técnica del proyecto `mcp-oauth`. Si el código no cumple lo descrito aquí, el proyecto está incompleto.

## Bitácora de cambios

| Fecha | Cambio | Rol | Motivo | Impacto | Sección |
|---|---|---|---|---|---|
| 2026-12-09 | `chmod`/`chown` compartidos pasan a best-effort (`EPERM`/`EACCES` no tumba la request). | Programador | Con `USER 33:33`, `chmod` sobre dirs aún owned por root rompía todo MCP (`EPERM`). | `VERSION` 1.0.2. Repair one-shot de ownership sigue recomendado. | 8.1 |
| 2026-12-09 | Compatibilidad de permisos con Nextcloud sobre `/srv/workspace`: umask `002`, dirs `2775`, files `664`, contenedor `USER 33:33`. | Programador | MCP creaba dirs/files root/2755/644 incompatibles con escritura Nextcloud (33:33). | `server.mjs`, `Dockerfile`, `VERSION` 1.0.1. Requiere repair one-shot de objetos ya creados como root. | 8, 10, 19 |
| 2026-12-09 | Se agrega tool `download_file` + `resources/read` para transferencia binaria vía `resource_link` sin Base64 en el contexto del modelo. | Programador | Permitir materialización de archivos (p. ej. MP4) en el sandbox de ChatGPT. | Nueva tool; vars `MCP_DOWNLOAD_*`; Speckit `specs/001-download-file/`. Deploy collab pendiente de aprobación. | 10, 12, 14 |

---

## 1. Objetivo funcional

`mcp-oauth` debe permitir que varias personas usen IA conectada al mismo MCP sin que sus archivos, carpetas o configuraciones se mezclen.

El servidor debe exponer un único endpoint:

```text
/mcp
```

Ejemplo público esperado:

```text
https://docs.at-once.cl/mcp
```

Cada usuario autenticado por Cloudflare Access debe operar solo dentro de su propio workspace.

Ejemplo:

```text
mcandia@at-once.cl -> /workspaces/mcandia_at-once_cl/
usuario@cliente.cl -> /workspaces/usuario_cliente_cl/
```

La IA no debe poder elegir, modificar ni saltar a otra raíz de workspace.

---

## 2. Diferencia con docs-mcp

`docs-mcp` es el proyecto base de MCP documental con workspace único.

`mcp-oauth` es la versión multiusuario con aislamiento por identidad.

| Aspecto | docs-mcp | mcp-oauth |
|---|---|---|
| Endpoint | Uno | Uno |
| Workspace | Raíz común | Raíz por usuario |
| Identidad | Opcional o configurable | Obligatoria |
| Autorización | Global | Por email autenticado |
| Cloudflare Access | Protege acceso | Protege acceso y entrega identidad |
| Escalabilidad | Puede requerir un MCP por usuario | Un MCP para múltiples usuarios |

Regla principal:

```text
No crear un MCP por usuario.
Crear un MCP multiusuario que calcule el workspace desde el login.
```

---

## 3. Arquitectura esperada

Flujo lógico:

```text
Usuario / IA
  -> ChatGPT u otro cliente MCP
  -> Cloudflare Access
  -> mcp-oauth
  -> validación JWT Cloudflare
  -> extracción de email
  -> resolución/creación de workspace
  -> tools MCP operando solo bajo esa carpeta
```

Flujo de aislamiento:

```text
request MCP
  -> validar identidad
  -> email = claim validado
  -> workspace = WORKSPACES_ROOT + sanitize(email)
  -> ejecutar operación solo dentro de workspace
```

El cliente MCP puede pedir leer, escribir, buscar o borrar archivos, pero siempre con rutas relativas. El servidor debe convertir esas rutas relativas a rutas absolutas internas bajo el workspace autorizado.

---

## 4. Identidad y autenticación

Cloudflare Access es el proveedor de acceso definido para este proyecto.

El servidor debe aceptar el JWT validable desde estos headers:

```http
Authorization: Bearer <jwt>
```

```http
Cf-Access-Jwt-Assertion: <jwt>
```

La identidad confiable debe salir del JWT validado, no de parámetros enviados por la IA.

El claim principal para resolver workspace será:

```text
email
```

También puede registrarse en auditoría:

```text
sub
aud
iss
exp
iat
```

---

## 5. Validación obligatoria del JWT

El servidor debe validar el JWT antes de ejecutar cualquier tool MCP.

Validaciones mínimas:

1. firma contra JWKS de Cloudflare Access;
2. issuer esperado;
3. audience esperado;
4. expiración;
5. presencia de email;
6. scopes solo si `OAUTH_REQUIRED_SCOPES` tiene valores.

Si `OAUTH_REQUIRED_SCOPES` está vacío, el servidor no debe bloquear por scopes.

Si el token falta, está expirado, no valida o no contiene email, la request debe rechazarse.

---

## 6. Resolución de workspace por email

El código debe implementar una función conceptual equivalente a:

```text
getWorkspaceForRequest(req)
```

Esa función debe:

1. validar la identidad Cloudflare;
2. extraer el email autenticado;
3. normalizar el email a nombre seguro de carpeta;
4. crear el directorio si no existe;
5. devolver la raíz efectiva del workspace para esa request.

Ejemplo de normalización:

```text
mcandia@at-once.cl -> mcandia_at-once_cl
usuario@cliente.cl -> usuario_cliente_cl
```

Caracteres permitidos recomendados para el nombre derivado:

```text
a-z A-Z 0-9 _ - .
```

Los demás caracteres deben reemplazarse por `_` o rechazarse de forma controlada.

---

## 7. Estructura de directorios

La raíz multiusuario debe definirse por variable de entorno:

```env
MCP_WORKSPACES_ROOT=/workspaces
```

Estructura esperada:

```text
/workspaces/
  mcandia_at-once_cl/
    files...
  usuario_cliente_cl/
    files...
```

Si en el futuro se requiere aislar además por agente/IA, se podrá extender a:

```text
/workspaces/
  mcandia_at-once_cl/
    chatgpt/
    claude/
    cursor/
```

Esa separación por agente no es obligatoria para la primera versión. La primera versión debe aislar por usuario/email.

---

## 8. Reglas obligatorias de seguridad de filesystem

Todas las tools deben cumplir estas reglas:

1. No aceptar rutas absolutas enviadas por el cliente.
2. No aceptar rutas con traversal fuera del workspace.
3. Bloquear `../` y variantes equivalentes.
4. Resolver toda ruta final contra el workspace del email autenticado.
5. Verificar que la ruta resuelta siga dentro del workspace autorizado.
6. No seguir symlinks que apunten fuera del workspace.
7. No usar una variable global única tipo `MCP_WORKSPACE_ROOT` como raíz final compartida para todos.
8. No aceptar `workspace`, `root`, `basePath` o equivalentes desde la request del cliente.
9. No aceptar token por query string.
10. No usar `MCP_AUTH_MODE=none` en exposición pública.

Regla principal:

```text
El usuario/IA puede elegir una ruta relativa dentro de su espacio.
El servidor elige la raíz absoluta del workspace.
```

### 8.1 Permisos compartidos con Nextcloud

En collab, `mcp-oauth` y Nextcloud comparten el bind host `/srv/workspace`.

Contrato de escritura del MCP:

| Objeto | Modo | Propietario objetivo |
|---|---|---|
| Directorios | `2775` (setgid) | UID/GID `MCP_SHARED_FS_UID`/`MCP_SHARED_FS_GID` (default `33:33`) cuando el proceso puede `chown` |
| Archivos ordinarios | `664` | Idem |

Comportamiento del proceso:

1. Al iniciar aplica `process.umask(0o002)` y registra uid/gid/umask efectivos en logs y `/health`.
2. Toda creación de directorio (`WORKSPACES_ROOT`, workspace por email, `make_dir`, padres de `write_file`) usa `ensureSharedDir` → intenta `chmod 2775`.
3. Toda escritura de archivo ordinario (`write_file`) intenta `chmod 664` tras `writeFile`.
4. Si el proceso corre como root, también intenta `chown` al UID/GID compartido. El `Dockerfile` ejecuta como `USER 33:33` para alinear ownership sin root.
5. Si `chmod`/`chown` falla con `EPERM`/`EACCES` (p. ej. dir histórico owned por root), la operación continúa: no se aborta la request MCP.

El aislamiento multiusuario OAuth no cambia: cada email sigue limitado a su subcarpeta.

Orden recomendado en collab:

1. Inspección VP de ownership/permisos actuales.
2. Repair one-shot de objetos ya creados como root (**antes** o junto al primer deploy con `USER 33:33`; si no, el MCP no podrá escribir en dirs `2755` root).
3. Deploy de la imagen nueva.
4. Prueba bidireccional.

Reparación one-shot (solo tras VP y aprobación; ejemplo):

```bash
# EN collab — inspección previa (no destructiva)
find /srv/workspace -maxdepth 2 -printf '%M %u %g %p\n' | head

# EN collab — repair (requiere Procede)
chown -R 33:33 /srv/workspace
find /srv/workspace -type d -exec chmod 2775 {} +
find /srv/workspace -type f -exec chmod 664 {} +
```

Prueba bidireccional esperada tras deploy:

1. MCP crea archivo → Nextcloud lo edita.
2. Nextcloud crea archivo en el workspace del usuario → MCP lo lee/escribe.
3. `stat` muestra grupo `33`, dirs `2775`, files `664`.

---

## 9. Creación automática de workspace

Cuando un usuario autenticado entra por primera vez, el servidor debe crear su carpeta si no existe.

Ejemplo:

```text
email validado: mcandia@at-once.cl
workspace calculado: /workspaces/mcandia_at-once_cl/
```

Si la carpeta no existe, el servidor la crea.

Esto no debe requerir crear manualmente un MCP por usuario.

---

## 10. Variables de entorno requeridas

Ejemplo base:

```env
MCP_CONTAINER_NAME=mcp-oauth

MCP_BIND_ADDRESS=127.0.0.1
MCP_HOST_PORT=8787
MCP_CONTAINER_PORT=8787

PORT=8787
MCP_PORT=8787
MCP_HOST=0.0.0.0

MCP_WORKSPACES_HOST_PATH=D:/MCP/workspaces
MCP_WORKSPACES_CONTAINER_PATH=/workspaces
MCP_WORKSPACES_ROOT=/workspaces

MCP_MAX_INLINE_BYTES=1000000
MCP_DOWNLOAD_MAX_BYTES=50000000
MCP_DOWNLOAD_TOKEN_TTL_MS=900000
MCP_SHARED_FS_UID=33
MCP_SHARED_FS_GID=33
MCP_HTTP_JSON_LIMIT=25mb

MCP_AUTH_MODE=oauth
MCP_PUBLIC_URL=https://docs.at-once.cl/mcp

OAUTH_ISSUER=https://at-once.cloudflareaccess.com
OAUTH_AUDIENCE=replace-with-cloudflare-access-aud-tag
OAUTH_JWKS_URL=https://at-once.cloudflareaccess.com/cdn-cgi/access/certs
OAUTH_REQUIRED_SCOPES=

# Git write tools are disabled by default.
MCP_GIT_WRITE_ENABLED=false
MCP_GIT_PUSH_ENABLED=false
```

Notas:

- `MCP_PUBLIC_URL` debe incluir `/mcp`.
- `OAUTH_ISSUER` es el Team Domain de Cloudflare Access.
- `OAUTH_AUDIENCE` es el Application Audience (AUD) Tag de la aplicación Cloudflare Access.
- `OAUTH_JWKS_URL` normalmente termina en `/cdn-cgi/access/certs`.
- `MCP_WORKSPACES_ROOT` es la raíz multiusuario, no el workspace final de cada usuario.

---

## 11. Comportamiento de sesión Cloudflare Access

La expiración de sesión o token de Cloudflare no debe borrar workspaces.

Cuando vence la sesión o el token, el usuario deberá autenticarse nuevamente si Cloudflare lo exige. Después de autenticarse, el mismo email debe resolver al mismo workspace.

Ejemplo:

```text
Día 1: mcandia@at-once.cl -> /workspaces/mcandia_at-once_cl/
Día 31: reautentica -> /workspaces/mcandia_at-once_cl/
```

La sesión expira. El workspace permanece.

---

## 12. Tools MCP esperadas

El servidor debe exponer al menos estas tools, todas operando dentro del workspace del usuario autenticado:

| Tool | Propósito |
|---|---|
| `list_files` | Lista archivos dentro del workspace del usuario. |
| `read_file` | Lee contenido dentro del workspace del usuario (texto o Base64 inline). |
| `download_file` | Emite un `resource_link` temporal para transferir un archivo binario al host MCP sin Base64 en el contexto del modelo. El host debe resolver la URI con `resources/read`. |
| `write_file` | Crea o reemplaza archivos dentro del workspace del usuario. |
| `delete_path` | Borra archivos o carpetas dentro del workspace del usuario. |
| `make_dir` | Crea directorios dentro del workspace del usuario. |
| `stat_path` | Devuelve metadata dentro del workspace del usuario. |
| `search_files` | Busca archivos por nombre o contenido dentro del workspace del usuario. |
| `git_status` | Muestra estado Git si el workspace lo permite. |
| `git_add` | Agrega rutas permitidas al indice Git del workspace autenticado. |
| `git_commit` | Crea un commit Git dentro del workspace autenticado. |
| `git_push` | Publica commits al remoto configurado del workspace autenticado, solo si esta habilitado por variable de entorno. |

Cada tool debe declarar `inputSchema` y `outputSchema`.

Si ChatGPT muestra la advertencia `ESQUEMA DE SALIDA RECOMENDADO`, la tool se considera incompleta.

### 12.1 `download_file` (transferencia binaria)

Contrato detallado: `specs/001-download-file/contracts/download_file.md`.

Comportamiento:

1. El cliente pasa solo `relative_path` dentro del workspace autenticado.
2. El servidor valida path, tamaño (`MCP_DOWNLOAD_MAX_BYTES`), calcula SHA-256 y MIME.
3. Emite URI opaca `mcp-oauth://files/{token}` con TTL (`MCP_DOWNLOAD_TOKEN_TTL_MS`).
4. La respuesta incluye metadatos + bloque `resource_link` (sin Base64 en `structuredContent`).
5. Cuando el host llama `resources/read`, el servidor revalida auth/ownership/TTL/path/SHA-256 y entrega `blob` solo en ese canal.

Reglas:

- No sustituye a `read_file`.
- No crea enlaces HTTPS públicos.
- No expone rutas absolutas internas.
- Mostrar solo metadatos o un link **no** cuenta como transferencia exitosa: hace falta materialización real en el sandbox del host.
- Si el host ChatGPT no materializa el recurso, el resultado es **NO GO** (ver `specs/001-download-file/research.md`).

---

## 13. Auditoría mínima

Cada operación debe registrar al menos:

```text
fecha/hora
email autenticado
tool ejecutada
ruta relativa solicitada
resultado
error si corresponde
```

La auditoría no debe registrar secretos ni contenido completo de archivos sensibles.

---

## 14. Criterios de aceptación

El proyecto se considera aceptado cuando:

- [ ] existe un solo endpoint `/mcp`;
- [ ] Cloudflare Access protege el endpoint;
- [ ] `server.mjs` acepta token desde `Authorization: Bearer`;
- [ ] `server.mjs` acepta token desde `Cf-Access-Jwt-Assertion`;
- [ ] el JWT se valida con issuer, audience, expiración y JWKS;
- [ ] el email se obtiene desde el token validado;
- [ ] el workspace se calcula desde el email;
- [ ] el workspace se crea automáticamente si no existe;
- [ ] dos usuarios distintos reciben carpetas distintas;
- [ ] ningún usuario puede listar, leer, escribir ni borrar fuera de su carpeta;
- [ ] rutas absolutas y `../` son rechazadas;
- [ ] todas las tools usan el workspace calculado por request;
- [ ] ninguna tool usa una raíz global compartida como workspace final;
- [ ] todas las tools tienen `outputSchema`;
- [ ] `download_file` existe, declara `outputSchema` y no incluye Base64 del archivo en `structuredContent`;
- [ ] `resources/read` sirve URIs `mcp-oauth://files/{token}` solo al owner autenticado y no expirado;
- [ ] `git_add`, `git_commit` y `git_push` existen si se habilita operacion Git de escritura;
- [ ] `git_add` y `git_commit` requieren `MCP_GIT_WRITE_ENABLED=true`;
- [ ] `git_push` requiere `MCP_GIT_WRITE_ENABLED=true` y `MCP_GIT_PUSH_ENABLED=true`;
- [ ] la expiración de sesión no borra datos.

---

## 15. Criterios de rechazo

El entregable debe rechazarse si ocurre cualquiera de estos casos:

1. el servidor permite `MCP_AUTH_MODE=none` en producción;
2. el usuario puede indicar manualmente la raíz del workspace;
3. una IA puede pasar una ruta absoluta;
4. una IA puede usar `../` para salir de su carpeta;
5. dos emails distintos terminan usando la misma carpeta sin intención explícita;
6. `server.mjs` solo usa `Authorization` y no lee `Cf-Access-Jwt-Assertion`;
7. el email se toma desde body/query/header no validado;
8. el código valida presencia de token pero no firma/issuer/audience;
9. las tools siguen apuntando a una raíz compartida única;
10. se siguen creando despliegues MCP separados por usuario.

---

## 16. Decisión vigente

La decisión vigente del proyecto es:

```text
Un solo MCP multiusuario.
Cloudflare Access como proveedor de identidad.
Email autenticado como base de aislamiento.
Workspace automático por email.
Aislamiento aplicado dentro del servidor MCP.
```

---

## 17. Estado de mantenimiento

Este README debe actualizarse antes o junto con cualquier cambio relevante de:

- autenticación;
- Cloudflare Access;
- resolución de workspace;
- estructura de carpetas;
- tools MCP;
- reglas de seguridad;
- despliegue Docker/EasyPanel;
- comportamiento multiusuario.

Si existe contradicción entre código y README, el entregable no debe considerarse cerrado hasta corregir la contradicción.

---

## 19. Versionado de producto

- Archivo `VERSION` = fuente de verdad del producto MCP.
- Subject de commit/deploy EasyPanel:

```text
[V<VERSION>@<hash_corto>] <brief description>
```

Ejemplo: `[V1.0.1@abc1234] fix: shared workspace permissions for Nextcloud`

---

## 18. Pendiente de implementacion: Git por directorio relativo (2026-11-21)

**Estado: PENDIENTE. Solo decision y requisitos documentados; no implementado ni desplegado.**

### Objetivo

Permitir que las herramientas Git operen sobre repositorios ubicados en subdirectorios del workspace **del usuario autenticado**, sin obligar a que el repositorio este en la raiz del workspace y sin alterar el aislamiento multiusuario actual.

### Contrato requerido

- Incorporar el parametro opcional `relative_dir` (por defecto `"."`) a `git_status`, `git_diff`, `git_add`, `git_commit` y `git_push`.
- Implementar `git_diff`, que actualmente no existe en `mcp-oauth/server.mjs`.
- Resolver `relative_dir` **despues** de validar el JWT de Cloudflare y calcular el workspace correspondiente al email. El directorio de trabajo (`cwd`) de cada operacion Git debe ser el repositorio seleccionado dentro de ese workspace.
- Mantener las opciones y respuestas actuales de las herramientas compatibles con los clientes existentes; no hacer obligatorio `relative_dir`.
- `git_add` debe seguir recibiendo rutas relativas al repositorio seleccionado y conservar sus comprobaciones de seguridad.
- Rechazar directorios absolutos, traversal, enlaces simbolicos que escapen del workspace y rutas que apunten a repositorios de otros usuarios.
- Verificar que el directorio seleccionado pertenece al repositorio previsto: no recorrer silenciosamente hasta un repositorio padre distinto ni permitir Git fuera del workspace. Considerar `GIT_DIR`, `GIT_WORK_TREE`, `core.worktree` y configuraciones externas que puedan alterar la raiz efectiva; no aceptar overrides peligrosos del cliente.
- Conservar `MCP_GIT_WRITE_ENABLED` para `git_add`/`git_commit` y `MCP_GIT_PUSH_ENABLED` adicionalmente para `git_push`; no ampliar permisos por introducir `relative_dir`.
- Conservar autenticacion OAuth, validacion JWT, aislamiento por email y auditoria. Registrar en auditoria el directorio relativo seleccionado sin exponer tokens ni secretos.

### Ejemplo esperado

```text
Usuario autenticado -> /workspaces/usuario_a/
relative_dir = "proyecto-a"
git_status -> ejecuta Git solo en /workspaces/usuario_a/proyecto-a/

relative_dir omitido -> "."
git_status -> comportamiento anterior sobre /workspaces/usuario_a/
```

### Verificaciones previas a cualquier despliegue

1. Confirmar rama, estado Git y diferencias pendientes en el proyecto `mcp-oauth`; no mezclar cambios ajenos.
2. Verificar la imagen y configuracion efectivas de EasyPanel y reconciliar `docker-compose.yml` con el modelo multiusuario documentado.
3. Revisar el montaje real de workspaces, permisos del usuario del contenedor, disponibilidad de Git y posible impacto del despliegue.
4. Ejecutar pruebas unitarias/integracion de rutas validas, `relative_dir="."`, repo anidado, repo inexistente, traversal, symlinks, identidad cruzada, Git con worktree externo y permisos write/push deshabilitados.
5. Confirmar que las operaciones sin permiso no modifican datos; las pruebas de escritura deben realizarse en repositorios descartables y aislados.
6. Documentar los resultados y realizar un commit **solo de los archivos correspondientes a este cambio**, con identificacion de la rama; no desplegar sin autorizacion expresa.

### Criterios de aceptacion adicionales

- [ ] Las cinco herramientas Git admiten `relative_dir` opcional.
- [ ] `git_diff` esta implementada y dispone de `inputSchema` y `outputSchema`.
- [ ] El comportamiento actual sin `relative_dir` se mantiene.
- [ ] Ninguna operacion Git accede fuera del workspace autorizado, tampoco por configuracion de Git o enlaces.
- [ ] Dos usuarios no pueden operar sobre los repositorios del otro.
- [ ] Los flags de autorizacion de escritura y push conservan su funcionamiento.
- [ ] Pruebas completadas; README, codigo y despliegue quedan coherentes.

**No modificar el servicio operativo, el Docker, Cloudflare ni los archivos de codigo como parte de esta tarea documental.**

