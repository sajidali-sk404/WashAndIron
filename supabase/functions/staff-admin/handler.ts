import type { Db } from "../_shared/db.ts";
import { AppError, fromDb } from "../_shared/errors.ts";
import { normaliseDigits, parseBody, z } from "../_shared/validate.ts";

const Role = z.enum([
  "rider",
  "laundry_staff",
  "dispatcher",
  "branch_manager",
  "owner",
]);

const Body = z.discriminatedUnion("action", [
  z.strictObject({
    action: z.literal("create"),
    phone: z.string().transform(normaliseDigits).pipe(
      z.string().regex(/^\+9665\d{8}$/),
    ),
    full_name: z.string().trim().min(1).max(120),
    role: Role,
    branch_id: z.uuid().nullable(),
  }),
  z.strictObject({
    action: z.literal("update"),
    user_id: z.uuid(),
    role: Role.optional(),
    branch_id: z.uuid().nullable().optional(),
    active: z.boolean().optional(),
  }),
]);

// Staff rows are written with the owner's own token, so Row Level Security
// applies and the audit log records who did it. The admin client only creates
// the account.
export async function staffAdmin(
  req: Request,
  deps: { callerId: string; user: Db; admin: Db },
): Promise<Response> {
  const owner = await deps.user.from("staff_members").select("id")
    .eq("user_id", deps.callerId).eq("role", "owner").eq("active", true)
    .maybeSingle();
  if (owner.error) throw fromDb(owner.error);
  if (!owner.data) throw new AppError("not_allowed", 403);

  const body = await parseBody(req, Body);

  if (body.action === "update") {
    const { action: _action, user_id, ...changes } = body;
    const { data, error } = await deps.user.from("staff_members")
      .update(changes).eq("user_id", user_id).select("user_id").maybeSingle();
    if (error) throw writeError(error);
    if (!data) throw new AppError("not_found", 404);
    return Response.json({ user_id });
  }

  const found = await deps.admin.rpc("find_user_id_by_phone", {
    p_phone: body.phone,
  });
  if (found.error) throw fromDb(found.error);
  let userId: string | null = found.data;
  if (!userId) {
    const created = await deps.admin.auth.admin.createUser({
      phone: body.phone,
      phone_confirm: true,
    });
    if (created.error) throw new AppError("account_not_created", 409);
    userId = created.data.user.id as string;
  }

  const inserted = await deps.user.from("staff_members")
    .insert({ user_id: userId, role: body.role, branch_id: body.branch_id });
  if (inserted.error) throw writeError(inserted.error);

  const named = await deps.admin.from("profiles")
    .update({ full_name: body.full_name }).eq("id", userId);
  if (named.error) throw fromDb(named.error);

  return Response.json({ user_id: userId }, { status: 201 });
}

function writeError(error: { code?: string; message: string }): AppError {
  if (error.code === "23505") return new AppError("already_staff", 409);
  if (error.code === "23514" || error.code === "23503") {
    return new AppError("invalid_input");
  }
  return fromDb(error);
}
