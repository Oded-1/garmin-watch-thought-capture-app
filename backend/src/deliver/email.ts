import type { DigestPayload, Env } from "../types";
import type { DeliveryAdapter } from "./adapter";

export class EmailDeliveryAdapter implements DeliveryAdapter {
  readonly name = "email";
  private readonly apiKey: string;
  private readonly from: string;
  private readonly to: string;

  constructor(env: Env) {
    if (!env.RESEND_API_KEY) {
      throw new Error("Missing RESEND_API_KEY secret");
    }
    if (!env.TO_EMAIL) {
      throw new Error("Missing TO_EMAIL secret");
    }
    this.apiKey = env.RESEND_API_KEY;
    this.from = env.FROM_EMAIL || "Quick Thought <onboarding@resend.dev>";
    this.to = env.TO_EMAIL;
  }

  async send(digest: DigestPayload): Promise<void> {
    const res = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${this.apiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        from: this.from,
        to: [this.to],
        subject: digest.subject,
        html: digest.html,
        text: digest.markdown,
      }),
    });

    if (!res.ok) {
      const body = await res.text();
      throw new Error(`Resend email failed (${res.status}): ${body}`);
    }
  }
}
