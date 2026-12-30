"use server";
import { headers } from "next/headers";
import { refresh } from "next/cache";
import { z } from "zod";
import { failure, type Result } from "@/lib/errors";
import { callRpc, post } from "@/lib/api/server";

const Id = z.guid();
const valid = (...ids: string[]) => ids.every((id) => Id.safeParse(id).success);

export async function confirmOrder(orderId: string, revision: number): Promise<Result<unknown>> {
  if (!valid(orderId) || !Number.isInteger(revision)) return failure("invalid_input");
  return callRpc("confirm_order", { p_order_id: orderId, p_revision: revision });
}

export async function requestCorrection(orderId: string, note: string): Promise<Result<unknown>> {
  if (!valid(orderId)) return failure("invalid_input");
  return callRpc("request_correction", { p_order_id: orderId, p_note: note.trim().slice(0, 500) || undefined });
}

export async function decideIssue(issueId: string, decision: "proceed" | "return"): Promise<Result<unknown>> {
  if (!valid(issueId) || !["proceed", "return"].includes(decision)) return failure("invalid_input");
  return callRpc("decide_issue", { p_issue_id: issueId, p_decision: decision });
}

export async function cancelOrder(orderId: string, reason: string): Promise<Result<unknown>> {
  if (!valid(orderId)) return failure("invalid_input");
  return callRpc("cancel_order", { p_order_id: orderId, p_reason: reason.trim().slice(0, 500) || undefined });
}

export async function issueDeliveryCode(orderId: string): Promise<Result<string>> {
  if (!valid(orderId)) return failure("invalid_input");
  return callRpc<string>("issue_delivery_code", { p_order_id: orderId });
}

export async function fileComplaint(id: string, orderId: string, message: string): Promise<Result<unknown>> {
  const text = z.string().trim().min(1).max(2000).safeParse(message);
  if (!valid(id, orderId) || !text.success) return failure("invalid_input");
  return callRpc("file_complaint", { p_id: id, p_order_id: orderId, p_message: text.data });
}

/** The server decides the amount and gives the provider's payment page. */
export async function startPayment(orderId: string): Promise<Result<{ url: string }>> {
  if (!valid(orderId)) return failure("invalid_input");
  const origin = (await headers()).get("origin") ?? "";
  const referer = (await headers()).get("referer") ?? "";
  return post<{ url: string }>("/payments/start", { order_id: orderId, return_to: referer.startsWith(`${origin}/`) ? referer : undefined });
}

export async function checkPayment(orderId: string): Promise<Result<{ paid: boolean }>> {
  if (!valid(orderId)) return failure("invalid_input");
  const result = await post<{ paid: boolean }>("/payments/check", { order_id: orderId });
  if (result.ok) refresh();
  return result;
}
