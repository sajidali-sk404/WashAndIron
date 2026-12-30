import { apiUrl } from "../env";
import { failure, type Result, success } from "../errors";

/** One POST to the backend. Every failure comes back as a stable code. */
export async function request<T>(path: string, body: unknown, token?: string | null): Promise<Result<T>> {
  try {
    const response = await fetch(`${apiUrl}${path}`, {
      method: "POST", cache: "no-store", body: JSON.stringify(body ?? {}),
      headers: { "Content-Type": "application/json", ...(token ? { Authorization: `Bearer ${token}` } : {}) },
    });
    const reply = (await response.json()) as { data?: T; error?: { code: string } };
    return reply.error ? failure(reply.error.code) : success(reply.data as T);
  } catch {
    return failure("internal_error");
  }
}
