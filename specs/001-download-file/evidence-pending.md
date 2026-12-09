# Evidencia de materialización ChatGPT — pendiente

**Estado**: PENDIENTE de deploy en collab y prueba real.

Tras desplegar esta versión en `https://docs.at-once.cl/mcp`, validar:

1. ChatGPT invoca `download_file` sobre un archivo conocido.
2. No aparece Base64 del archivo en el contexto del modelo.
3. El host materializa un archivo real (p. ej. bajo `/mnt/data`).
4. Python abre el archivo.
5. ffprobe (si aplica) lo inspecciona.
6. `size` y `sha256` coinciden con el original.

Si falla la materialización: completar informe **NO GO** aquí con capturas/logs (sin secretos). No usar Base64 en contexto como sustituto.
