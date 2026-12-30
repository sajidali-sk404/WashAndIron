import "server-only";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { cache } from "react";
import { request } from "../api/shared";
import { sessionCookie } from "../env";
import type { Locale } from "../i18n";
import type { StaffRole } from "../types";

export type { StaffRole };
export interface Staff {
  userId: string;
  role: StaffRole;
  branchId: string | null;
}
export interface Profile {
  id: string;
  full_name: string | null;
  phone: string | null;
  email: string | null;
  locale: "ar" | "en";
  staff: { role: StaffRole; branch_id: string | null } | null;
}

/** Asked on every request, so signing out or removing a role takes effect at once. */
export const getMe = cache(async (): Promise<Profile | null> => {
  const token = (await cookies()).get(sessionCookie)?.value;
  if (!token) return null;
  const result = await request<Profile>("/rpc/my_profile", {}, token);
  return result.ok ? result.data : null;
});

export const getUserId = async (): Promise<string | null> => (await getMe())?.id ?? null;

/** Only accounts that use Google have one. */
export const getEmail = async (): Promise<string | null> => (await getMe())?.email ?? null;

export async function getStaff(): Promise<Staff | null> {
  const me = await getMe();
  return me?.staff ? { userId: me.id, role: me.staff.role, branchId: me.staff.branch_id } : null;
}

export async function hasRole(...roles: StaffRole[]): Promise<boolean> {
  const staff = await getStaff();
  return Boolean(staff && roles.includes(staff.role));
}
/** For pages: sends guests to sign-in and everyone else to the no-permission screen. */
export async function requireRole(lang: Locale, path: string, ...roles: StaffRole[]): Promise<Staff> {
  const staff = await getStaff();
  if (staff && roles.includes(staff.role)) return staff;
  redirect((await getUserId()) ? `/${lang}/no-access` : `/${lang}/login?next=/${lang}${path}`);
}

export async function requireUser(lang: Locale, path: string): Promise<string> {
  const userId = await getUserId();
  if (!userId) redirect(`/${lang}/login?next=/${lang}${path}`);
  return userId;
}

/** Staff do not shop: every customer page sends them to their own work. */
export async function keepStaffOut(lang: Locale): Promise<void> {
  const staff = await getStaff();
  if (staff) redirect(homeFor(staff.role, lang));
}

/** Where each role starts after signing in. */
export function homeFor(role: StaffRole | undefined, lang: Locale): string {
  if (role === "laundry_staff") return `/${lang}/floor`;
  if (role === "rider") return `/${lang}/no-access`;
  return role ? `/${lang}/dashboard` : `/${lang}/track`;
}
