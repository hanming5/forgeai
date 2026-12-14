import { onRequest as handleMcpServer } from "../mcp-server/[[path]].js";

export async function onRequest(context) {
  return handleMcpServer(context);
}
