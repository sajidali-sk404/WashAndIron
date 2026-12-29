import { z } from "npm:zod@4";
import { AppError } from "./errors.ts";

export { z };

export async function parseBody<T>(
  req: Request,
  schema: z.ZodType<T>,
): Promise<T> {
  if (req.method !== "POST") throw new AppError("method_not_allowed", 405);
  let body: unknown;
  try {
    body = await req.json();
  } catch {
    throw new AppError("invalid_input");
  }
  const result = schema.safeParse(body);
  if (!result.success) throw new AppError("invalid_input");
  return result.data;
}

export function normaliseDigits(value: string): string {
  return value.replace(
    /[\u0660-\u0669\u06F0-\u06F9]/g,
    (digit) => String(digit.charCodeAt(0) & 0xf),
  );
}
