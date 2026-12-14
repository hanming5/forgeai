# Guía de Registro e Incorporación en modelcontextprotocol.io y Directorios MCP

Esta guía especifica los pasos necesarios para registrar, publicar e incorporar **ForgeAI MCP Server** en el ecosistema oficial de **Model Context Protocol** ([modelcontextprotocol.io](https://modelcontextprotocol.io/)) y en los registros comunitarios más importantes (Smithery.ai, Glama.ai, Awesome-MCP).

---

## 📋 Resumen de Configuración en el Proyecto

El repositorio de ForgeAI incluye todos los artefactos requeridos por el estándar MCP:

| Artefacto | Ubicación en el Proyecto | Propósito |
|---|---|---|
| **Servidor Python STDIO** | `tools/mcp/forgeai_mcp_server.py` | Ejecución JSON-RPC 2.0 sobre stdio |
| **Manifiesto PEP 621** | `pyproject.toml` | Empaquetado PyPI e instalación mediante `pip`/`uvx` |
| **Configuración Smithery** | `smithery.yaml` | Indexación automática en Smithery AI Registry |
| **Descubrimiento Remoto** | `website/public/.well-known/mcp.json` | Endpoint manifiesto alineado a `modelcontextprotocol.io` |

---

## 🚀 1. Publicación en PyPI para `uvx` / `pip`

Publicar en PyPI permite que cualquier usuario o cliente MCP (Claude Desktop, Cursor, Roo Code) ejecute el servidor inmediatamente sin clonar el repositorio:

```bash
# 1. Instalar herramientas de construcción
pip install build twine

# 2. Compilar los paquetes wheel y sdist
python -m build

# 3. Subir a PyPI
python -m twine upload dist/*
```

Una vez publicado, los usuarios podrán configurarlo directamente en su cliente MCP con:
```json
{
  "mcpServers": {
    "forgeai": {
      "command": "uvx",
      "args": ["forgeai-mcp-server"]
    }
  }
}
```

---

## 📦 2. Registro en Smithery AI (smithery.ai)

Smithery AI es uno de los registros de servidores MCP más utilizados. Para registrar ForgeAI:

1. Ingresar a [https://smithery.ai](https://smithery.ai).
2. Iniciar sesión con GitHub.
3. Hacer clic en **Import Repository** y seleccionar `ikhode/forgeai`.
4. Smithery detectará automáticamente el archivo `smithery.yaml` creado en la raíz del proyecto.
5. Confirmar el registro para obtener la URL oficial en Smithery: `smithery.ai/server/forgeai-mcp-server`.

---

## 🌐 3. Registro en Glama MCP (glama.ai/mcp/servers)

1. Navegar a [https://glama.ai/mcp/servers](https://glama.ai/mcp/servers).
2. Hacer clic en **Add Server**.
3. Proporcionar la URL del repositorio GitHub (`https://github.com/ikhode/forgeai`) o la URL remota del manifiesto (`https://forgeai-blc.pages.dev/.well-known/mcp.json`).

---

## 🐙 4. Envío de Pull Request a `modelcontextprotocol/servers` / `awesome-mcp-servers`

Para aparecer listado en los repositorios de referencia comunitarios de Model Context Protocol:

### Repositorio: `punkpeye/awesome-mcp-servers`
1. Fork al repositorio `punkpeye/awesome-mcp-servers`.
2. Editar `README.md` bajo la sección **Finance & Quantitative Trading** o **Software Engineering**:
   ```markdown
   - [ForgeAI MCP Server](https://github.com/ikhode/forgeai) - Official MCP Server for MetaTrader 5 Deep Learning, FSS Schema validation, deterministic MQL5 code generation, and MetaEditor CLI compilation.
   ```
3. Enviar el Pull Request.

---

## 🔍 5. Validación del Endpoint Remoto `.well-known/mcp.json`

Al desplegar la aplicación en Cloudflare Pages (`https://forgeai-blc.pages.dev`), la especificación de `modelcontextprotocol.io` requiere que el archivo `.well-known/mcp.json` responda correctamente en la URL:

```bash
curl -i https://forgeai-blc.pages.dev/.well-known/mcp.json
```

Debe retornar HTTP `200 OK` con cabecera `Content-Type: application/json` y el esquema `$schema: "https://modelcontextprotocol.io/schemas/mcp.json"`.
