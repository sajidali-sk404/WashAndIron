import "server-only";
import { refresh } from "next/cache";
import { cookies } from "next/headers";
import { getUserId, hasRole } from "../auth/require-role";
import { sessionCookie } from "../env";
import { failure, type Result, success } from "../errors";
import type { StaffRole } from "../types";
import { request } from "./shared";

export const sessionToken = async () => (await cookies()).get(sessionCookie)?.value ?? null;

/** A call with the visitor's own session. The backend decides what they may see and do. */
export const post = async <T>(path: string, body?: unknown) => request<T>(path, body, await sessionToken());
export const rpc = <T>(name: string, args?: object) => post<T>(`/rpc/${name}`, args);

/** For page data: a failure shows the error screen. */
export async function read<T>(name: string, args?: object): Promise<T> {
  const result = await rpc<T>(name, args);
  if (!result.ok) throw new Error(`${name}_unavailable`);
  return result.data;
}

/**
 * Calls a workflow function for a signed-in user, then refreshes the page.
 * Roles are checked here for a clear answer and again by the backend.
 */
export async function callRpc<T = unknown>(name: string, args: object = {}, roles?: readonly StaffRole[]): Promise<Result<T>> {
  if (!(await getUserId())) return failure("signed_out");
  if (roles && !(await hasRole(...roles))) return failure("not_allowed");
  const result = await rpc<T>(name, args);
  if (!result.ok) return result;
  refresh();
  return success(result.data);
}
