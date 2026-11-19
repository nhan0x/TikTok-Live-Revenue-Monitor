/**
 * Phase 2 skeleton: only a health endpoint that also checks the database.
 * OAuth, signing and TikTok API calls arrive in Phase 3.
 *
 * Uses Node's built-in http module on purpose — the service will expose a
 * handful of routes, so a framework is not needed yet.
 */
import http from "node:http";
import { Pool } from "pg";

const port = Number(process.env.PORT ?? 3000);
const pool = new Pool({ connectionString: process.env.DATABASE_URL, max: 5 });

function log(level: "info" | "error", msg: string, extra: Record<string, unknown> = {}) {
  // Structured JSON logs (one line per event) so `docker logs` can be grepped/parsed.
  console.log(JSON.stringify({ ts: new Date().toISOString(), level, msg, ...extra }));
}

function send(res: http.ServerResponse, status: number, body: unknown) {
  res.writeHead(status, { "content-type": "application/json" });
  res.end(JSON.stringify(body));
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url ?? "/", "http://localhost");

  if (req.method === "GET" && url.pathname === "/health") {
    try {
      await pool.query("SELECT 1");
      return send(res, 200, { status: "ok", db: "ok" });
    } catch (err) {
      log("error", "health db check failed", { error: (err as Error).message });
      return send(res, 503, { status: "degraded", db: "unreachable" });
    }
  }

  send(res, 404, { error: "not_found" });
});

server.listen(port, () => log("info", "backend listening", { port }));

function shutdown() {
  log("info", "shutting down");
  server.close(() => pool.end().finally(() => process.exit(0)));
}
process.on("SIGTERM", shutdown);
process.on("SIGINT", shutdown);
