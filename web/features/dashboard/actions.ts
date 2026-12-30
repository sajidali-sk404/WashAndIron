"use server";
import { z } from "zod";
import { failure, type Result } from "@/lib/errors";
import { callRpc } from "@/lib/api/server";

const valid = (...ids: string[]) => ids.every((id) => z.guid().safeParse(id).success);

export async function assignRider(orderId: string, riderId: string, kind: "pickup" | "delivery"): Promise<Result<unknown>> {
  if (!valid(orderId, riderId) || !["pickup", "delivery"].includes(kind)) return failure("invalid_input");
  return callRpc("assign_rider", { p_order_id: orderId, p_rider_id: riderId, p_kind: kind }, ["owner", "branch_manager", "dispatcher"]);
}

export async function sendOut(orderId: string): Promise<Result<unknown>> {
  if (!valid(orderId)) return failure("invalid_input");
  return callRpc("send_out_for_delivery", { p_order_id: orderId }, ["owner", "branch_manager", "dispatcher"]);
}

export async function closeComplaint(id: string, response: string): Promise<Result<unknown>> {
  const text = z.string().trim().min(1).max(2000).safeParse(response);
  if (!valid(id) || !text.success) return failure("invalid_input");
  return callRpc("close_complaint", { p_id: id, p_response: text.data }, ["owner", "branch_manager"]);
}

export async function requestInvoice(orderId: string): Promise<Result<unknown>> {
  if (!valid(orderId)) return failure("invalid_input");
  return callRpc("request_invoice", { p_order_id: orderId }, ["owner", "branch_manager"]);
}
