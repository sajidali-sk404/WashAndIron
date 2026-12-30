"use server";
import { refresh } from "next/cache";
import { z } from "zod";
import { cookies } from "next/headers";
import { callRpc, post, rpc } from "@/lib/api/server";
import { getUserId } from "@/lib/auth/require-role";
import { sessionCookie } from "@/lib/env";
import { failure, type Result, success } from "@/lib/errors";

export async function saveName(input: string): Promise<Result> {
  if (!(await getUserId())) return failure("signed_out");
  const name = z.string().trim().min(1).max(120).safeParse(input);
  if (!name.success) return failure("bad_name");
  const result = await rpc("update_profile", { full_name: name.data });
  if (!result.ok) return result;
  refresh();
  return success(null);
}

const text = (max: number) => z.string().trim().max(max).transform((v) => v || null);
const AddressInput = z.object({
  id: z.guid(),
  zone_id: z.guid(),
  label: text(60),
  district: z.string().trim().min(1).max(120),
  street: z.string().trim().min(1).max(200),
  building: text(60),
  notes: text(500),
  latitude: z.number().min(-90).max(90),
  longitude: z.number().min(-180).max(180),
});

export async function addAddress(input: z.input<typeof AddressInput>): Promise<Result<{ id: string }>> {
  if (!(await getUserId())) return failure("signed_out");
  const address = AddressInput.safeParse(input);
  if (!address.success) return failure("invalid_input");
  // The id comes from the browser, so a repeated request hits the same row.
  const result = await rpc("add_address", address.data);
  if (!result.ok) return result;
  refresh();
  return success({ id: address.data.id });
}

export async function removeAddress(id: string): Promise<Result> {
  if (!(await getUserId())) return failure("signed_out");
  if (!z.guid().safeParse(id).success) return failure("invalid_input");
  const result = await rpc("remove_address", { p_id: id });
  if (!result.ok) return result;
  refresh();
  return success(null);
}

export async function signOut(): Promise<Result> {
  await post("/auth/signout");
  (await cookies()).delete(sessionCookie);
  return success(null);
}

export async function deleteAccount(): Promise<Result> {
  const result = await callRpc("delete_account");
  if (!result.ok) return result;
  await signOut();
  return success(null);
}
