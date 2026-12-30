import { z } from "zod";
import { digits, fail } from "./core.ts";

export { z };
export const id = z.guid();
export const text = (max: number) => z.string().trim().max(max);
export const optional = (max: number) => text(max).nullish().transform((v) => v || null);
export const phone = z.string().transform(digits).pipe(z.string().regex(/^\+9665\d{8}$/));

export function parse<T>(schema: z.ZodType<T>, value: unknown, code = "invalid_input"): T {
  const result = schema.safeParse(value);
  return result.success ? result.data : fail(code);
}
