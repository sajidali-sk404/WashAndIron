"use client";
import { apiUrl, sessionCookie } from "../env";
import { request } from "./shared";

export const sessionToken = () =>
  document.cookie.split("; ").find((c) => c.startsWith(`${sessionCookie}=`))?.slice(sessionCookie.length + 1) ?? null;

export const saveSession = (token: string) => {
  const secure = window.location.protocol === "https:" ? "; secure" : "";
  document.cookie = `${sessionCookie}=${token}; path=/; max-age=2592000; samesite=lax${secure}`;
};

export const post = <T>(path: string, body?: unknown) => request<T>(path, body, sessionToken());

/** Returns the HTTP status; 409 means the file already arrived. */
export async function putFile(bucket: string, path: string, file: Blob): Promise<number> {
  try {
    const response = await fetch(`${apiUrl}/files/${bucket}/${path}`, {
      method: "PUT", body: file, headers: { "Content-Type": file.type, Authorization: `Bearer ${sessionToken()}` },
    });
    return response.status;
  } catch {
    return 0;
  }
}
