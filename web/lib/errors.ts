import type en from "@/dictionaries/en.json";

export type ErrorTexts = (typeof en)["errors"];
export type ErrorCode = keyof ErrorTexts;

export type Result<T = null> = { ok: true; data: T } | { ok: false; code: string };

export const failure = (code: string) => ({ ok: false, code }) as const;
export const success = <T>(data: T) => ({ ok: true, data }) as const;

export const errorText = (code: string, texts: ErrorTexts) =>
  texts[code as ErrorCode] ?? texts.internal_error;
