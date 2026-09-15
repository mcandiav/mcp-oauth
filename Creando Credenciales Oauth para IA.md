# Creando Credenciales OAuth para IA

## Objetivo

Crear credenciales OAuth 2.0 en NetSuite para conectar herramientas de IA mediante MCP, sin tocar integraciones existentes que ya están operativas.

Este procedimiento se usó para crear una integración dedicada para Cursor MCP contra NetSuite Productivo.

## Principio de seguridad

No se deben reutilizar credenciales OAuth de otros conectores, como ChatGPT, Claude u otras integraciones productivas. Para cada cliente de IA conviene crear una integración separada con su propio `client_id` y `client_secret`.

Esto permite:

- Revocar un conector sin afectar otros.
- Auditar cada aplicación por separado.
- Evitar cambios sobre integraciones que ya funcionan.
- Separar ambientes Productivo y Sandbox.

## Datos necesarios antes de comenzar

Antes de crear la integración, confirmar:

- Ambiente NetSuite: Producción o Sandbox.
- Rol que usará el usuario para autorizar la conexión.
- Endpoint MCP de NetSuite.
- Redirect URI requerido por el cliente MCP.
- Alcance OAuth necesario para IA.

Para Cursor MCP Productivo se usó:

```text
Endpoint MCP:
https://6099999.suitetalk.api.netsuite.com/services/mcp/v1/suiteapp/com.netsuite.mcpstandardtools

Redirect URI:
http://localhost:40052/oauth/callback

Scope / Alcance:
NetSuite AI Connector Service

Política de consentimiento:
Preguntar siempre

Tipo de cliente:
Confidencial, no cliente público
```

## Paso 1: entrar a la gestión de integraciones

En NetSuite, ingresar con un usuario que tenga permisos para administrar integraciones.

Ir a:

```text
Configuración > Integración > Gestionar integraciones
```

En la lista de integraciones, no editar conectores existentes que ya estén funcionando.

Seleccionar:

```text
Nuevo
```

## Paso 2: completar datos generales de la integración

En el formulario de integración, completar:

```text
Nombre:
Cursor MCP NetSuite PR

Descripción:
Integración OAuth 2.0 para Cursor MCP NetSuite PR

Estado:
Habilitado
```

El nombre puede cambiarse según el cliente de IA o ambiente. Ejemplos recomendados:

```text
Cursor MCP NetSuite PR
Cursor MCP NetSuite SB
Claude MCP NetSuite PR
ChatGPT MCP NetSuite PR
```

## Paso 3: configurar OAuth 2.0

En la sección **OAuth 2.0**, marcar:

```text
Otorgamiento de código de autorización
```

No marcar:

```text
Cliente público
```

La opción **Cliente público** debe quedar desmarcada porque el cliente usará `client_id` y `client_secret`. Eso corresponde a un cliente confidencial.

## Paso 4: configurar Redirect URI

En el campo:

```text
Redireccionar URI
```

Ingresar exactamente:

```text
http://localhost:40052/oauth/callback
```

El valor debe coincidir exactamente con el `redirect_uri` que usa el cliente MCP remoto.

Si el puerto cambia en la configuración del cliente, también debe cambiarse aquí.

## Paso 5: configurar alcance OAuth para IA

En la sección **Alcance**, marcar únicamente:

```text
NetSuite AI Connector Service
```

No marcar al mismo tiempo:

```text
RESTlets
Servicios Web REST
SuiteAnalytics Connect
```

NetSuite indica que para usar **NetSuite AI Connector Service** no puede haber otros scopes marcados en la misma integración.

## Paso 6: configurar política de consentimiento

En:

```text
Política de consentimiento de OAuth 2.0
```

Seleccionar:

```text
Preguntar siempre
```

No usar una política tipo **Never Ask / Nunca preguntar**, porque NetSuite no permite combinarla con el scope **NetSuite AI Connector Service**.

## Paso 7: guardar la integración

Antes de guardar, validar que esté así:

```text
Nombre: Cursor MCP NetSuite PR
Estado: Habilitado
OAuth 2.0 Authorization Code Grant: marcado
Cliente público: desmarcado
Redirect URI: http://localhost:40052/oauth/callback
Alcance: solo NetSuite AI Connector Service
Política de consentimiento: Preguntar siempre
```

Luego presionar:

```text
Guardar
```

## Paso 8: obtener credenciales OAuth

Después de guardar, NetSuite mostrará o permitirá ver:

```text
Clave de consumidor / ID de cliente
Secreto del consumidor / Secreto del cliente
```

Estos dos valores son un par inseparable.

No mezclar:

```text
client_id de una integración
client_secret de otra integración
```

Debe usarse siempre:

```text
client_id A + client_secret A
```

## Paso 9: configurar Cursor MCP

En Cursor, la configuración debe quedar en:

```text
C:\Users\Chile\.cursor\mcp.json
```

La entrada de NetSuitePR debe usar `mcp-remote` con OAuth estático:

```json
{
  "command": "npx",
  "args": [
    "-y",
    "mcp-remote@latest",
    "https://6099999.suitetalk.api.netsuite.com/services/mcp/v1/suiteapp/com.netsuite.mcpstandardtools",
    "--static-oauth-client-info",
    "{\"client_id\":\"CLIENT_ID\",\"client_secret\":\"CLIENT_SECRET\"}"
  ]
}
```

Reemplazar `CLIENT_ID` y `CLIENT_SECRET` por el par generado en NetSuite.

## Paso 10: iniciar autorización OAuth

Al activar el MCP desde Cursor, `mcp-remote` abre una URL de autorización de NetSuite similar a:

```text
https://6099999.app.netsuite.com/app/login/oauth2/authorize.nl?...&scope=mcp&redirect_uri=http%3A%2F%2Flocalhost%3A40052%2Foauth%2Fcallback
```

En NetSuite, seleccionar el rol correcto:

```text
mcandia4 ReadOnly (Oauth2)
```

Luego esperar la redirección al callback local:

```text
http://localhost:40052/oauth/callback
```

Si el navegador queda detenido o no redirige, revisar el redirect URI, scope y rol autorizado.

## Problemas comunes

### 1. Dynamic Client Registration falla

Síntoma típico:

```text
Cannot POST /register
Invalid OAuth error response
```

Causa:

El servidor OAuth no acepta registro dinámico de clientes.

Solución:

Usar `--static-oauth-client-info` con un `client_id` y `client_secret` creados previamente en NetSuite.

### 2. Puerto local ocupado

Síntoma típico:

```text
EADDRINUSE: address already in use 127.0.0.1:40052
```

Causa:

Quedó un proceso `mcp-remote` anterior escuchando el callback OAuth.

Solución:

Identificar y detener solo el proceso `node.exe` relacionado con `mcp-remote` y el endpoint NetSuite afectado.

### 3. Scope incorrecto

Síntoma:

NetSuite permite crear la integración, pero el login no completa o el conector no obtiene permisos correctos.

Solución:

Para MCP/IA, usar solo:

```text
NetSuite AI Connector Service
```

No combinarlo con RESTlets, Servicios Web REST o SuiteAnalytics Connect en la misma integración.

### 4. Client ID y Client Secret no corresponden

Síntoma:

OAuth abre NetSuite, pero no completa correctamente o se comporta de forma inconsistente.

Causa:

Se mezcló un `client_id` de una integración con un `client_secret` de otra.

Solución:

Generar o copiar nuevamente el par correcto desde la misma integración.

## Recomendación para Sandbox

Para Sandbox no reutilizar las credenciales de Productivo.

Crear otra integración dedicada:

```text
Cursor MCP NetSuite SB
```

Usar el endpoint Sandbox:

```text
https://6099999-sb1.suitetalk.api.netsuite.com/services/mcp/v1/suiteapp/com.netsuite.mcpstandardtools
```

Y generar un nuevo par OAuth propio para Sandbox.

## Resultado esperado

Al finalizar correctamente:

```text
Acer: operativo, sin cambios.
NetSuitePR: operativo con OAuth propio para Cursor.
NetSuiteSB: pendiente o configurado por separado.
```

El conector MCP debe aparecer en Cursor como conectado y disponible para usar herramientas de NetSuite mediante OAuth.
