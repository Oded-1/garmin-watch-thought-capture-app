import { createDeliveryAdapter } from "./deliver/adapter";
import { summarizeThoughts } from "./summarize";
import type { Env, SyncRequest, Thought } from "./types";

const MAX_THOUGHTS_PER_BATCH = 60;
const MAX_FIELD_LEN = 300;

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "Content-Type": "application/json",
      "Cache-Control": "no-store",
    },
  });
}

function timingSafeEqual(a: string, b: string): boolean {
  const enc = new TextEncoder();
  const bufA = enc.encode(a);
  const bufB = enc.encode(b);
  if (bufA.length !== bufB.length) {
    return false;
  }
  let diff = 0;
  for (let i = 0; i < bufA.length; i++) {
    diff |= bufA[i] ^ bufB[i];
  }
  return diff === 0;
}

function sanitizeThought(item: unknown): Thought | null {
  if (!item || typeof item !== "object") return null;
  const obj = item as Record<string, unknown>;
  if (typeof obj.id !== "string" || obj.id.length === 0 || obj.id.length > 80) return null;
  if (typeof obj.ts !== "number" || !Number.isFinite(obj.ts)) return null;

  const category =
    typeof obj.category === "string" && obj.category.trim().length > 0
      ? obj.category.trim().slice(0, 50)
      : "Thought";

  const mode = typeof obj.mode === "string" ? obj.mode.slice(0, 20) : "quick";

  const hints = Array.isArray(obj.hints)
    ? obj.hints
        .filter((h): h is string => typeof h === "string" && h.trim().length > 0)
        .slice(0, 10)
        .map((h) => h.trim().slice(0, 60))
    : [];

  const text = typeof obj.text === "string" ? obj.text.trim().slice(0, MAX_FIELD_LEN) : "";

  return {
    id: obj.id,
    ts: obj.ts,
    mode,
    category,
    hints,
    text,
  };
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);

    if (request.method === "GET" && (url.pathname === "/" || url.pathname === "/health")) {
      return jsonResponse({
        ok: true,
        service: "garmin-thought-capture",
        version: "1.2.0",
        delivery: env.DELIVERY_PROVIDER || "email",
        model: env.GEMINI_MODEL || "gemini-flash-lite-latest",
      });
    }

    if (request.method === "POST" && url.pathname === "/thoughts") {
      const startedAt = Date.now();

      if (!env.API_KEY) {
        return jsonResponse({ ok: false, error: "Server API_KEY not configured" }, 500);
      }
      const providedKey = request.headers.get("X-API-Key") ?? "";
      if (!timingSafeEqual(providedKey, env.API_KEY)) {
        return jsonResponse({ ok: false, error: "Unauthorized" }, 401);
      }

      let body: SyncRequest;
      try {
        body = (await request.json()) as SyncRequest;
      } catch {
        return jsonResponse({ ok: false, error: "Invalid JSON body" }, 400);
      }

      if (!Array.isArray(body.thoughts) || body.thoughts.length === 0) {
        return jsonResponse({ ok: true, acceptedIds: [], message: "No thoughts to process" });
      }

      const seen = new Set<string>();
      const validThoughts: Thought[] = [];
      for (const raw of body.thoughts.slice(0, MAX_THOUGHTS_PER_BATCH)) {
        const clean = sanitizeThought(raw);
        if (clean && !seen.has(clean.id)) {
          seen.add(clean.id);
          validThoughts.push(clean);
        }
      }

      if (validThoughts.length === 0) {
        return jsonResponse({ ok: false, error: "No valid thought objects in payload" }, 400);
      }

      const tzOffsetSec =
        typeof body.tzOffsetSec === "number" && Number.isFinite(body.tzOffsetSec)
          ? body.tzOffsetSec
          : 0;

      try {
        const { digest, usedFallback, modelUsed } = await summarizeThoughts(validThoughts, tzOffsetSec, env);
        const adapter = createDeliveryAdapter(env);
        await adapter.send(digest);

        console.log(
          JSON.stringify({
            event: "thoughts_delivered",
            count: validThoughts.length,
            deliveredVia: adapter.name,
            modelUsed,
            usedFallback,
            ms: Date.now() - startedAt,
          })
        );

        return jsonResponse({
          ok: true,
          acceptedIds: validThoughts.map((t) => t.id),
          deliveredVia: adapter.name,
          modelUsed,
          subject: digest.subject,
          usedFallback,
        });
      } catch (err) {
        const message = err instanceof Error ? err.message : String(err);
        console.error(
          JSON.stringify({
            event: "thoughts_delivery_failed",
            count: validThoughts.length,
            error: message,
            ms: Date.now() - startedAt,
          })
        );
        // Return 502 so the watch keeps thoughts safely queued and retries automatically
        return jsonResponse({ ok: false, error: message }, 502);
      }
    }

    return jsonResponse({ ok: false, error: "Not found" }, 404);
  },
};
