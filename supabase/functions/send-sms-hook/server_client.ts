import { requireEnv } from "../_shared/secrets.ts";

function secretKey(): string {
  const named = Deno.env.get("SUPABASE_SECRET_KEYS");
  const key = named ? JSON.parse(named).default : undefined;
  return key || requireEnv("SUPABASE_SECRET_KEY");
}

// Calls a database function with the secret key, in the `{ data, error }` shape.
export function serverClient(fetcher: typeof fetch = fetch) {
  const url = requireEnv("SUPABASE_URL");
  const key = secretKey();
  return {
    async rpc(name: string, args: Record<string, unknown>) {
      const response = await fetcher(`${url}/rest/v1/rpc/${name}`, {
        method: "POST",
        headers: { apikey: key, "Content-Type": "application/json" },
        body: JSON.stringify(args),
        signal: AbortSignal.timeout(3_000),
      });
      if (!response.ok) {
        await response.body?.cancel();
        return { data: null, error: { message: "request_failed" } };
      }
      return { data: await response.json(), error: null };
    },
  };
}
