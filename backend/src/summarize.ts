import type { DigestPayload, Env, Thought } from "./types";

interface CleanedItem {
  time: string;
  category: string;
  summary: string;
}

interface GeminiStructuredOutput {
  headline: string;
  items: CleanedItem[];
}

const CATEGORY_STYLES: Record<string, { bg: string; fg: string; border: string }> = {
  "To-do": { bg: "#dbeafe", fg: "#1d4ed8", border: "#93c5fd" },
  Respond: { bg: "#ffe4e6", fg: "#be123c", border: "#fda4af" },
  Idea: { bg: "#f3e8ff", fg: "#6b21a8", border: "#d8b4fe" },
  Personal: { bg: "#ccfbf1", fg: "#0f766e", border: "#5eead4" },
  Health: { bg: "#dcfce7", fg: "#15803d", border: "#86efac" },
  School: { bg: "#e0e7ff", fg: "#3730a3", border: "#a5b4fc" },
  Project: { bg: "#fef3c7", fg: "#b45309", border: "#fcd34d" },
  Shopping: { bg: "#ffedd5", fg: "#c2410c", border: "#fdba74" },
};

function getCategoryStyle(category: string): { bg: string; fg: string; border: string } {
  return CATEGORY_STYLES[category] ?? { bg: "#f1f5f9", fg: "#334155", border: "#cbd5e1" };
}

function isFreeNote(category: string): boolean {
  const c = category.trim().toLowerCase();
  return c === "" || c === "free note" || c === "thought";
}

function stripCategoryPrefix(text: string): string {
  return text.replace(/^(free\s*note|thought)\s*[:\-–—]\s*/i, "").trim();
}

export function formatLocalTime(epochSec: number, tzOffsetSec: number): string {
  const localMs = (epochSec + tzOffsetSec) * 1000;
  const d = new Date(localMs);
  const months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
  const month = months[d.getUTCMonth()];
  const day = d.getUTCDate();
  const hh = String(d.getUTCHours()).padStart(2, "0");
  const mm = String(d.getUTCMinutes()).padStart(2, "0");
  return `${month} ${day}, ${hh}:${mm}`;
}

export function formatThoughtLine(t: Thought, tzOffsetSec: number): string {
  const timeStr = formatLocalTime(t.ts, tzOffsetSec);
  const hints = (t.hints ?? []).map((h) => h.trim()).filter(Boolean);
  const text = (t.text ?? "").trim();
  const content = [...hints, text].filter(Boolean).join(" ") || "(no hint — category & time only)";
  const modeTag = t.mode === "split" ? "3-Way" : "Quick";
  return `- ${timeStr} | [${t.category || "Thought"}] (${modeTag}) | ${content}`;
}

function escapeHtml(str: string): string {
  return str
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

function renderDigest(structured: GeminiStructuredOutput, thoughts: Thought[], tzOffsetSec: number): DigestPayload {
  const isSingle = structured.items.length === 1;
  const cleanHeadline = stripCategoryPrefix(structured.headline) || "Watch note";
  const subject = `Thought - ${cleanHeadline}`.slice(0, 85);

  // Markdown version (for plain-text email + future adapters)
  const mdLines: string[] = [];
  if (isSingle) {
    const only = structured.items[0];
    const catPrefix = !isFreeNote(only.category) ? `[${only.category}] ` : "";
    mdLines.push(`${catPrefix}${only.summary}`);
    mdLines.push(`_${only.time}_`);
  } else {
    for (const item of structured.items) {
      const catPrefix = !isFreeNote(item.category) ? `[${item.category}] ` : "";
      mdLines.push(`- ${catPrefix}${item.summary} (${item.time})`);
    }
  }
  mdLines.push("");
  mdLines.push("---");
  mdLines.push("Raw Watch Log:");
  for (const t of thoughts) {
    mdLines.push(formatThoughtLine(t, tzOffsetSec));
  }

  // Minimal, uncrowded HTML body
  let mainContentHtml: string;
  if (isSingle) {
    const only = structured.items[0];
    const badgeHtml = !isFreeNote(only.category)
      ? (() => {
          const st = getCategoryStyle(only.category);
          return `<span style="display:inline-block;background:${st.bg};color:${st.fg};border:1px solid ${st.border};font-size:11px;font-weight:700;padding:2px 9px;border-radius:999px;margin-right:8px;vertical-align:middle;">${escapeHtml(only.category)}</span>`;
        })()
      : "";

    mainContentHtml = `
      <div style="font-size:21px;font-weight:700;color:#f8fafc;line-height:1.35;margin:8px 0 12px 0;">
        ${escapeHtml(stripCategoryPrefix(only.summary))}
      </div>
      <div style="font-size:12px;color:#94a3b8;">
        ${badgeHtml}<span style="vertical-align:middle;">${escapeHtml(only.time)}</span>
      </div>`;
  } else {
    const listItemsHtml = structured.items
      .map((item) => {
        const badgeHtml = !isFreeNote(item.category)
          ? (() => {
              const st = getCategoryStyle(item.category);
              return `<span style="display:inline-block;background:${st.bg};color:${st.fg};border:1px solid ${st.border};font-size:11px;font-weight:700;padding:1px 8px;border-radius:999px;margin-right:6px;">${escapeHtml(item.category)}</span>`;
            })()
          : "";
        return `<li style="margin:10px 0;color:#f8fafc;font-size:15px;line-height:1.45;">
          ${badgeHtml}<span>${escapeHtml(stripCategoryPrefix(item.summary))}</span>
          <span style="color:#94a3b8;font-size:12px;margin-left:6px;">(${escapeHtml(item.time)})</span>
        </li>`;
      })
      .join("");

    mainContentHtml = `
      <ul style="margin:10px 0 4px 0;padding-left:18px;">
        ${listItemsHtml}
      </ul>`;
  }

  const rawHtml = thoughts
    .map(
      (t) =>
        `<li style="margin:4px 0;font-family:ui-monospace,SFMono-Regular,Menlo,monospace;font-size:11px;">${escapeHtml(formatThoughtLine(t, tzOffsetSec).slice(2))}</li>`
    )
    .join("");

  const html = `<!doctype html>
<html>
  <body style="margin:0;padding:0;background:#f8fafc;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#0f172a;line-height:1.5;">
    <div style="max-width:560px;margin:0 auto;padding:20px 14px;">
      <div style="background:#0f172a;color:#f8fafc;border-radius:14px;padding:18px 20px;">
        <div style="font-size:11px;font-weight:700;letter-spacing:0.08em;text-transform:uppercase;color:#38bdf8;">
          Garmin Quick Thought${thoughts.length > 1 ? ` &bull; ${thoughts.length} Notes` : ""}
        </div>
        ${mainContentHtml}
      </div>

      <details style="margin-top:14px;background:#f1f5f9;border-radius:10px;padding:10px 14px;color:#475569;font-size:12px;">
        <summary style="cursor:pointer;font-weight:600;">Raw Watch Log (${thoughts.length})</summary>
        <ul style="padding-left:18px;margin:8px 0 0 0;">${rawHtml}</ul>
      </details>
    </div>
  </body>
</html>`;

  return {
    subject,
    markdown: mdLines.join("\n"),
    html,
    thoughtCount: thoughts.length,
  };
}

function buildFallbackOutput(thoughts: Thought[], tzOffsetSec: number): GeminiStructuredOutput {
  const items: CleanedItem[] = thoughts.map((t) => {
    const hints = (t.hints ?? []).map((h) => h.trim()).filter(Boolean);
    const text = (t.text ?? "").trim();
    const raw = [...hints, text].filter(Boolean).join(" ");
    const cat = t.category || "";
    const summary = raw || (!isFreeNote(cat) ? `${cat} reminder` : "Quick note");
    return {
      time: formatLocalTime(t.ts, tzOffsetSec),
      category: cat,
      summary,
    };
  });

  const headline =
    items.length === 1
      ? items[0].summary
      : `${items.length} notes (${items[0].summary})`;

  return { headline: headline.slice(0, 65), items };
}

async function callGeminiModel(
  model: string,
  apiKey: string,
  prompt: string,
  timeoutMs = 5000
): Promise<{ ok: true; text: string } | { ok: false; status: number; detail: string }> {
  const endpoint = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`;
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);

  try {
    const res = await fetch(endpoint, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "x-goog-api-key": apiKey,
      },
      body: JSON.stringify({
        contents: [{ parts: [{ text: prompt }] }],
        generationConfig: {
          temperature: 0.2,
          responseMimeType: "application/json",
        },
      }),
      signal: controller.signal,
    });

    if (!res.ok) {
      return { ok: false, status: res.status, detail: await res.text() };
    }

    const data = (await res.json()) as {
      candidates?: Array<{
        content?: { parts?: Array<{ text?: string; thought?: boolean }> };
      }>;
    };
    const parts = data.candidates?.[0]?.content?.parts ?? [];
    const answerParts = parts
      .filter((p) => !p.thought && typeof p.text === "string")
      .map((p) => p.text as string);
    const rawText = (answerParts.length > 0 ? answerParts : parts.map((p) => p.text ?? "")).join("").trim();
    return { ok: true, text: rawText };
  } catch (err) {
    const detail = err instanceof Error ? err.message : String(err);
    return { ok: false, status: 0, detail };
  } finally {
    clearTimeout(timer);
  }
}

export async function summarizeThoughts(
  thoughts: Thought[],
  tzOffsetSec: number,
  env: Env
): Promise<{ digest: DigestPayload; usedFallback: boolean; modelUsed: string | null }> {
  const sorted = [...thoughts].sort((a, b) => a.ts - b.ts);
  const rawList = sorted.map((t) => formatThoughtLine(t, tzOffsetSec)).join("\n");

  if (!env.GEMINI_API_KEY) {
    return {
      digest: renderDigest(buildFallbackOutput(sorted, tzOffsetSec), sorted, tzOffsetSec),
      usedFallback: true,
      modelUsed: null,
    };
  }

  const primaryModel = env.GEMINI_MODEL || "gemini-flash-lite-latest";
  const candidateModels = Array.from(
    new Set([primaryModel, "gemini-flash-lite-latest", "gemini-flash-latest"])
  );

  const prompt = `Clean up quick notes typed on a 5-button Garmin watch.

Raw entries:
${rawList}

Rules:
1. Expand abbreviations, missing vowels, shorthand, and typos into clean natural English (e.g., "Txt frnd" -> "Text friend", "cll dntst" -> "Call dentist", "ToDo watch" -> "To-do: watch").
2. NEVER invent details that weren't in the input.
3. NEVER prefix with "Free Note:" or "Thought:". Just output the clean note itself.
4. If an entry says "(no hint — category & time only)", output a short cue like "Health reminder" (using its category).
5. "headline" will be placed right after "Thought - " in the email subject (max 60 chars, no emojis). For 1 note, set "headline" to the cleaned note itself (e.g. "Text friend"). For multiple notes, write a brief summary (e.g. "Call Mom, watch notes & Health").

Return ONLY valid JSON:
{
  "headline": "string",
  "items": [
    { "time": "string", "category": "string", "summary": "string" }
  ]
}`;

  for (const model of candidateModels) {
    const result = await callGeminiModel(model, env.GEMINI_API_KEY, prompt, 5000);
    if (!result.ok) {
      console.error(`Gemini error (${model}, status ${result.status}):`, result.detail);
      continue;
    }

    try {
      const cleaned = result.text.replace(/^```json\s*/i, "").replace(/```\s*$/, "").trim();
      const parsed = JSON.parse(cleaned) as Partial<GeminiStructuredOutput>;

      if (
        typeof parsed.headline === "string" &&
        Array.isArray(parsed.items) &&
        parsed.items.length > 0
      ) {
        const validItems: CleanedItem[] = parsed.items
          .filter((i): i is CleanedItem => Boolean(i && typeof i.summary === "string"))
          .map((i, idx) => ({
            time: typeof i.time === "string" && i.time.trim() ? i.time : formatLocalTime(sorted[Math.min(idx, sorted.length - 1)].ts, tzOffsetSec),
            category: typeof i.category === "string" ? i.category : sorted[Math.min(idx, sorted.length - 1)].category || "",
            summary: stripCategoryPrefix(i.summary),
          }));

        if (validItems.length > 0) {
          return {
            digest: renderDigest(
              { headline: parsed.headline.trim().slice(0, 65), items: validItems },
              sorted,
              tzOffsetSec
            ),
            usedFallback: false,
            modelUsed: model,
          };
        }
      }
    } catch (err) {
      console.error(`Gemini JSON parse failed (${model}):`, err);
    }
  }

  return {
    digest: renderDigest(buildFallbackOutput(sorted, tzOffsetSec), sorted, tzOffsetSec),
    usedFallback: true,
    modelUsed: null,
  };
}
