# Contract: `download_file`

## Tool

**Name**: `download_file`

### Input

```json
{
  "relative_path": "videos/escena.mp4"
}
```

| Field | Type | Required | Notes |
|---|---|---|---|
| `relative_path` | string | yes | Relativa al workspace del email autenticado |

### Output `structuredContent`

```json
{
  "relative_path": "videos/escena.mp4",
  "file_name": "escena.mp4",
  "bytes": 4511909,
  "mime_type": "video/mp4",
  "sha256": "<hex>",
  "uri": "mcp-oauth://files/<token>",
  "expires_at": "2026-12-09T21:00:00.000Z"
}
```

MUST NOT include Base64 file content.

### Output `content`

1. Text breve con metadatos (sin payload).
2. Bloque:

```json
{
  "type": "resource_link",
  "uri": "mcp-oauth://files/<token>",
  "name": "escena.mp4",
  "mimeType": "video/mp4",
  "size": 4511909,
  "description": "Authenticated workspace binary download reference"
}
```

## Resource read

**URI template**: `mcp-oauth://files/{token}`

**Result**:

```json
{
  "contents": [
    {
      "uri": "mcp-oauth://files/<token>",
      "mimeType": "video/mp4",
      "blob": "<base64>"
    }
  ]
}
```

Base64 únicamente en este canal host↔servidor.

## Errors

| Condition | Behavior |
|---|---|
| Missing/invalid auth | 401 (existing) |
| Path absolute / traversal / symlink escape | tool/resource error |
| Not a file | tool error |
| Over size limit | tool error |
| Unknown/expired/foreign token | `resources/read` error (-32002 style / thrown) |
