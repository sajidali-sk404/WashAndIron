import { fail } from "../core.ts";
import type { Env } from "../env.ts";

export interface ProviderPayment {
  id: string;
  status: "paid" | "failed" | "pending";
  amountHalalas: number;
  refundedHalalas: number;
  currency: string;
  // The id of our payment row, set by the client in the provider metadata.
  paymentId: string | null;
  invoiceId?: string | null;
}

export interface Invoice { id: string; url: string }

export interface PaymentProvider {
  /** A payment page on the provider's site, so card numbers never reach us. */
  createInvoice(amountHalalas: number, description: string, returnUrl: string, paymentId: string): Promise<Invoice>;
  /** The payment that settled the invoice, or null while nobody has paid. */
  invoicePayment(invoiceId: string): Promise<ProviderPayment | null>;
  cancelInvoice(invoiceId: string): Promise<void>;
  fetchPayment(providerPaymentId: string): Promise<ProviderPayment>;
  refund(
    providerPaymentId: string,
    amountHalalas: number,
  ): Promise<{ refundId: string }>;
}

export class MoyasarProvider implements PaymentProvider {
  constructor(
    private readonly secretKey: string,
    // Wrapped: Workers refuse `fetch` when it is called as another object's method.
    private readonly fetcher: typeof fetch = (input, init) => fetch(input, init),
  ) {}

  async createInvoice(amountHalalas: number, description: string, returnUrl: string, paymentId: string): Promise<Invoice> {
    const body = await this.request("/invoices", { method: "POST", body: JSON.stringify({
      amount: amountHalalas, currency: "SAR", description, success_url: returnUrl, back_url: returnUrl,
      metadata: { payment_id: paymentId } }) });
    return { id: String(body.id), url: String(body.url) };
  }

  async invoicePayment(invoiceId: string): Promise<ProviderPayment | null> {
    const body = await this.request(`/invoices/${encodeURIComponent(invoiceId)}`);
    const paid = (body.payments as { id: string; status: string }[] | undefined)
      ?.find((p) => ["paid", "captured", "refunded"].includes(p.status));
    return paid ? this.fetchPayment(paid.id) : null;
  }

  async cancelInvoice(invoiceId: string): Promise<void> {
    await this.request(`/invoices/${encodeURIComponent(invoiceId)}/cancel`, { method: "PUT" });
  }

  async fetchPayment(providerPaymentId: string): Promise<ProviderPayment> {
    const body = await this.request(
      `/payments/${encodeURIComponent(providerPaymentId)}`,
    );
    return {
      id: String(body.id),
      status: ["paid", "captured", "refunded"].includes(String(body.status))
        ? "paid"
        : ["failed", "voided", "expired"].includes(String(body.status))
        ? "failed"
        : "pending",
      amountHalalas: Number(body.amount),
      refundedHalalas: Number(body.refunded ?? 0),
      currency: String(body.currency),
      paymentId:
        (body.metadata as { payment_id?: string } | null)?.payment_id ?? null,
      invoiceId: body.invoice_id ? String(body.invoice_id) : null,
    };
  }

  // Moyasar documents no idempotency key for refunds; callers compare
  // `refundedHalalas` before calling.
  async refund(
    providerPaymentId: string,
    amountHalalas: number,
  ): Promise<{ refundId: string }> {
    const body = await this.request(
      `/payments/${encodeURIComponent(providerPaymentId)}/refund`,
      { method: "POST", body: JSON.stringify({ amount: amountHalalas }) },
    );
    return { refundId: `${body.id}:${body.refunded}` };
  }

  private async request(
    path: string,
    init: RequestInit = {},
  ): Promise<Record<string, unknown>> {
    const response = await this.fetcher(`https://api.moyasar.com/v1${path}`, {
      ...init,
      headers: {
        Authorization: `Basic ${btoa(`${this.secretKey}:`)}`,
        "Content-Type": "application/json",
      },
      signal: AbortSignal.timeout(10_000),
    });
    if (!response.ok) {
      await response.body?.cancel();
      fail(response.status === 404 ? "payment_not_found" : "payment_provider_error");
    }
    return await response.json();
  }
}

// Development only. Ids look like `fake_<paid|failed>_<halalas>_<paymentId>`.
export class FakePaymentProvider implements PaymentProvider {
  // No payment page: the return address is the page, and visiting it counts as paid.
  createInvoice(amountHalalas: number, _: string, returnUrl: string, paymentId: string): Promise<Invoice> {
    return Promise.resolve({ id: `fakeinv_${amountHalalas}_${paymentId}`, url: returnUrl });
  }
  invoicePayment(invoiceId: string): Promise<ProviderPayment | null> {
    const [, amount, paymentId] = invoiceId.split("_");
    return this.fetchPayment(`fake_paid_${amount}_${paymentId}`);
  }
  cancelInvoice(): Promise<void> { return Promise.resolve(); }

  fetchPayment(providerPaymentId: string): Promise<ProviderPayment> {
    const match = /^fake_(paid|failed)_(\d+)_([0-9a-f-]{36})$/.exec(
      providerPaymentId,
    );
    if (!match) return Promise.resolve().then(() => fail("payment_not_found"));
    return Promise.resolve({
      id: providerPaymentId,
      status: match[1] as "paid" | "failed",
      amountHalalas: Number(match[2]),
      refundedHalalas: 0,
      currency: "SAR",
      paymentId: match[3],
    });
  }

  refund(
    providerPaymentId: string,
    amountHalalas: number,
  ): Promise<{ refundId: string }> {
    return Promise.resolve({
      refundId: `fake_refund_${providerPaymentId}_${amountHalalas}`,
    });
  }
}

/** Null until a provider is chosen on purpose. */
export function paymentProvider(env: Env): PaymentProvider | null {
  if (env.PAYMENT_PROVIDER === "fake") return new FakePaymentProvider();
  if (env.PAYMENT_PROVIDER === "moyasar" && env.MOYASAR_SECRET_KEY) return new MoyasarProvider(env.MOYASAR_SECRET_KEY);
  return null;
}
