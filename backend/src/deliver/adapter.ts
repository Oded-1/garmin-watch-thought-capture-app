import type { DigestPayload, Env } from "../types";
import { EmailDeliveryAdapter } from "./email";

export interface DeliveryAdapter {
  readonly name: string;
  send(digest: DigestPayload): Promise<void>;
}

/**
 * Factory for choosing where summarized thoughts are sent.
 * Currently uses Email (Resend). To switch later (e.g. Notion, Telegram, Obsidian),
 * add a new file implementing DeliveryAdapter and add a case here.
 */
export function createDeliveryAdapter(env: Env): DeliveryAdapter {
  const provider = (env.DELIVERY_PROVIDER || "email").toLowerCase();
  switch (provider) {
    case "email":
      return new EmailDeliveryAdapter(env);
    default:
      throw new Error(`Unsupported DELIVERY_PROVIDER: "${provider}"`);
  }
}
