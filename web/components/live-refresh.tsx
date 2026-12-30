"use client";
import { useRouter } from "next/navigation";
import { useEffect } from "react";
import { sessionToken } from "@/lib/api/client";
import { apiUrl } from "@/lib/env";

/**
 * Refreshes the page when the order changes, when the tab is opened again (live
 * events can be missed while it sleeps), and at a slow interval as a safety net.
 */
export function LiveRefresh({ orderId, seconds = 30 }: { orderId?: string; seconds?: number }) {
  const router = useRouter();
  useEffect(() => {
    const update = () => { if (document.visibilityState === "visible") router.refresh(); };
    document.addEventListener("visibilitychange", update);
    const timer = setInterval(update, seconds * 1000);

    let socket: WebSocket | undefined;
    let closed = false;
    let waiting: ReturnType<typeof setTimeout> | undefined;
    let again: ReturnType<typeof setTimeout> | undefined;
    const soon = () => { clearTimeout(waiting); waiting = setTimeout(update, 300); };
    const connect = () => {
      const token = sessionToken();
      if (!token || closed) return;
      socket = new WebSocket(`${apiUrl.replace(/^http/, "ws")}/live`, ["bearer", token]);
      // Catch up on anything that changed before joining or while disconnected.
      socket.onopen = soon;
      socket.onmessage = (event) => {
        const message = JSON.parse(String(event.data)) as { order_id: string };
        if (!orderId || message.order_id === orderId) soon();
      };
      socket.onclose = () => { if (!closed) again = setTimeout(connect, 5000); };
    };
    connect();

    return () => {
      closed = true;
      document.removeEventListener("visibilitychange", update);
      clearInterval(timer);
      clearTimeout(waiting);
      clearTimeout(again);
      socket?.close();
    };
  }, [orderId, router, seconds]);
  return null;
}
