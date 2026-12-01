import type { DigestPayload, Env, Thought } from "./types";

interface GeminiSection {
  category: string;
  items: { time: string; summary: string }[];
}

interface GeminiStructuredOutput {
  subject: string;
  highlights: string[];
  sections: GeminiSection[];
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
  "Free Note": { bg: "#e0f2fe", fg: "#0369a1", border: "#7dd3fc" },
};

function getCategoryStyle(category: string): { bg: string; fg: string; border: string } {
  return CATEGORY_STYLES[category] ?? { bg: "#f1f5f9", fg: "#334155", border: "#cbd5e1" };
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
  const isSingle = thoughts.length === 1;
  const mdLines: string[] = [];

  if (!isSingle && structured.highlights.length > 0) {
    mdLines.push("## Key Takeaways");
    for (const h of structured.highlights) {
      mdLines.push(`- ${h}`);
    }
    mdLines.push("");
  }

  for (const sec of structured.sections) {
    mdLines.push(`## ${sec.category}`);
    for (const item of sec.items) {
      mdLines.push(`- **${item.time}** — ${item.summary}`);
    }
    mdLines.push("");
  }

  mdLines.push("---");
  mdLines.push("### Raw Watch Log");
  for (const t of thoughts) {
    mdLines.push(formatThoughtLine(t, tzOffsetSec));
  }

  const timeSpan =
    thoughts.length === 1
      ? formatLocalTime(thoughts[0].ts, tzOffsetSec)
      : `${formatLocalTime(thoughts[0].ts, tzOffsetSec)} – ${formatLocalTime(thoughts[thoughts.length - 1].ts, tzOffsetSec)}`;

  const highlightsHtml =
    !isSingle && structured.highlights.length > 0
      ? `<div style="background:#eff6ff;border:1px solid #bfdbfe;border-left:4px solid #2563eb;padding:14px 16px;border-radius:10px;margin-bottom:20px;">
          <div style="font-weight:700;font-size:11px;letter-spacing:0.06em;text-transform:uppercase;color:#1d4ed8;margin-bottom:8px;">Key Takeaways</div>
          <ul style="margin:0;padding-left:18px;color:#0f172a;font-size:14px;">
            ${structured.highlights.map((h) => `<li style="margin:5px 0;">${escapeHtml(h)}</li>`).join("")}
          </ul>
        </div>`
      : "";

  const sectionsHtml = structured.sections
    .map((sec) => {
      const style = getCategoryStyle(sec.category);
      return `<div style="background:#ffffff;border:1px solid #e2e8f0;border-radius:12px;padding:14px 16px;margin-bottom:14px;">
        <div style="margin-bottom:10px;">
          <span style="display:inline-block;background:${style.bg};color:${style.fg};border:1px solid ${style.border};font-size:12px;font-weight:700;padding:3px 10px;border-radius:999px;">
            ${escapeHtml(sec.category)}
          </span>
        </div>
        <ul style="margin:0;padding-left:18px;color:#0f172a;font-size:15px;">
          ${sec.items
            .map(
              (item) =>
                `<li style="margin:7px 0;"><span style="color:#64748b;font-size:12px;font-weight:600;">${escapeHtml(item.time)}</span><br/><span>${escapeHtml(item.summary)}</span></li>`
            )
            .join("")}
        </ul>
      </div>`;
    })
    .join("");

  const rawHtml = thoughts
    .map((t) => `<li style="margin:4px 0;font-family:ui-monospace,SFMono-Regular,Menlo,monospace;font-size:11px;">${escapeHtml(formatThoughtLine(t, tzOffsetSec).slice(2))}</li>`)
    .join("");

  const html = `<!doctype html>
<html>
  <body style="margin:0;padding:0;background:#f8fafc;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#0f172a;line-height:1.55;">
    <div style="max-width:600px;margin:0 auto;padding:24px 16px;">
      <div style="background:#0f172a;color:#f8fafc;border-radius:14px;padding:18px 20px;margin-bottom:18px;">
        <div style="font-size:11px;font-weight:700;letter-spacing:0.08em;text-transform:uppercase;color:#38bdf8;margin-bottom:6px;">
          Garmin Quick Thought &bull; ${thoughts.length === 1 ? "1 Note" : `${thoughts.length} Notes`}
        </div>
        <div style="font-size:19px;font-weight:700;line-height:1.3;margin-bottom:6px;">
          ${escapeHtml(structured.subject)}
        </div>
        <div style="font-size:12px;color:#94a3b8;">
          ${escapeHtml(timeSpan)}
        </div>
      </div>

      ${highlightsHtml}
      ${sectionsHtml}

      <details style="margin-top:20px;background:#f1f5f9;border-radius:10px;padding:10px 14px;color:#475569;font-size:12px;">
        <summary style="cursor:pointer;font-weight:600;">Raw Watch Log (${thoughts.length})</summary>
        <ul style="padding-left:18px;margin:8px 0 0 0;">${rawHtml}</ul>
      </details>
    </div>
  </body>
</html>`;

  return {
    subject: structured.subject,
    markdown: mdLines.join("\n"),
    html,
    thoughtCount: thoughts.length,
  };
}

function buildFallbackOutput(thoughts: Thought[], tzOffsetSec: number): GeminiStructuredOutput {
  const byCategory = new Map<string, { time: string; summary: string }[]>();
  for (const t of thoughts) {
    const cat = t.category || "Thought";
    const list = byCategory.get(cat) ?? [];
    const hints = (t.hints ?? []).map((h) => h.trim()).filter(Boolean);
    const text = (t.text ?? "").trim();
    const combined = [...hints, text].filter(Boolean).join(" ") || "Category logged (no hint)";
    list.push({ time: formatLocalTime(t.ts, tzOffsetSec), summary: combined });
    byCategory.set(cat, list);
  }

  const sections: GeminiSection[] = Array.from(byCategory.entries()).map(([category, items]) => ({
    category,
    items,
  }));

  const firstContent = [...(thoughts[0].hints ?? []), thoughts[0].text ?? ""]
    .map((s) => s.trim())
    .filter(Boolean)
    .join(" ");

  const subject =
    thoughts.length === 1
      ? `${thoughts[0].category || "Thought"}: ${firstContent || formatLocalTime(thoughts[0].ts, tzOffsetSec)}`
      : `${thoughts.length} Watch Thoughts (${formatLocalTime(thoughts[thoughts.length - 1].ts, tzOffsetSec)})`;

  return {
    subject: subject.slice(0, 75),
    highlights: [],
    sections,
  };
}

async function callGeminiWithRetry(endpoint: string, apiKey: string, prompt: string): Promise<Response> {
  const body = JSON.stringify({
    contents: [{ parts: [{ text: prompt }] }],
    generationConfig: {
      temperature: 0.2,
      responseMimeType: "application/json",
    },
  });

  const headers = {
    "Content-Type": "application/json",
    "x-goog-api-key": apiKey,
  };

  let res = await fetch(endpoint, { method: "POST", headers, body });
  if (res.status === 429 || res.status >= 500) {
    await new Promise((resolve) => setTimeout(resolve, 750));
    res = await fetch(endpoint, { method: "POST", headers, body });
  }
  return res;
}

export async function summarizeThoughts(
  thoughts: Thought[],
  tzOffsetSec: number,
  env: Env
): Promise<{ digest: DigestPayload; usedFallback: boolean }> {
  const sorted = [...thoughts].sort((a, b) => a.ts - b.ts);
  const rawList = sorted.map((t) => formatThoughtLine(t, tzOffsetSec)).join("\n");

  if (!env.GEMINI_API_KEY) {
    return {
      digest: renderDigest(buildFallbackOutput(sorted, tzOffsetSec), sorted, tzOffsetSec),
      usedFallback: true,
    };
  }

  const model = env.GEMINI_MODEL || "gemini-flash-latest";
  const endpoint = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`;
  const isSingle = sorted.length === 1;

  const prompt = `You are a concise, thoughtful personal assistant organizing quick notes captured on a 5-button Garmin watch (day and night).

Raw watch entries:
${rawList}

Rules:
1. Clean up watch shorthand, capitalization, and minor typos into natural, crisp phrasing.
2. NEVER invent facts or details that weren't in the input.
3. If an entry says "(no hint — category & time only)", phrase it as a helpful time-anchored memory cue (e.g., "Quick Health reminder logged — pause and recall what came to mind around this time").
4. Group entries by category and keep each entry's exact timestamp.
5. Write a crisp email subject line (max 65 chars, no emojis). For a single note, make it directly describe that note (e.g., "To-do: Call Mom").
6. ${isSingle ? 'Return an empty "highlights" array [] since there is only 1 note.' : 'Provide 1-3 short, non-redundant bullet highlights prioritizing actionable to-dos and standout ideas.'}

Return ONLY valid JSON matching this schema:
{
  "subject": "string",
  "highlights": ["string"],
  "sections": [
    {
      "category": "string",
      "items": [
        { "time": "string", "summary": "string" }
      ]
    }
  ]
}`;

  try {
    const res = await callGeminiWithRetry(endpoint, env.GEMINI_API_KEY, prompt);

    if (!res.ok) {
      console.error("Gemini API error:", res.status, await res.text());
      return {
        digest: renderDigest(buildFallbackOutput(sorted, tzOffsetSec), sorted, tzOffsetSec),
        usedFallback: true,
      };
    }

    const data = (await res.json()) as {
      candidates?: Array<{ content?: { parts?: Array<{ text?: string }> } }>;
    };
    const rawText = data.candidates?.[0]?.content?.parts?.[0]?.text ?? "";
    const cleaned = rawText.replace(/^```json\s*/i, "").replace(/```\s*$/, "").trim();
    const parsed = JSON.parse(cleaned) as Partial<GeminiStructuredOutput>;

    if (
      typeof parsed.subject === "string" &&
      Array.isArray(parsed.sections) &&
      parsed.sections.length > 0
    ) {
      const normalized: GeminiStructuredOutput = {
        subject: parsed.subject.trim().slice(0, 80) || "Watch Thoughts",
        highlights: Array.isArray(parsed.highlights)
          ? parsed.highlights.filter((h): h is string => typeof h === "string" && h.trim().length > 0)
          : [],
        sections: parsed.sections,
      };
      return {
        digest: renderDigest(normalized, sorted, tzOffsetSec),
        usedFallback: false,
      };
    }
  } catch (err) {
    console.error("Gemini summarize fallback triggered:", err);
  }

  return {
    digest: renderDigest(buildFallbackOutput(sorted, tzOffsetSec), sorted, tzOffsetSec),
    usedFallback: true,
  };
}
