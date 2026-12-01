export interface Thought {
  id: string;
  ts: number; // Unix epoch seconds from watch
  mode: "quick" | "split" | string;
  category: string;
  hints?: string[];
  text?: string;
}

export interface SyncRequest {
  thoughts: Thought[];
  device?: string;
  tzOffsetSec?: number;
}

export interface DigestPayload {
  subject: string;
  markdown: string;
  html: string;
  thoughtCount: number;
}

export interface Env {
  API_KEY: string;
  GEMINI_API_KEY: string;
  GEMINI_MODEL?: string;
  DELIVERY_PROVIDER?: string;
  RESEND_API_KEY?: string;
  FROM_EMAIL?: string;
  TO_EMAIL?: string;
}
