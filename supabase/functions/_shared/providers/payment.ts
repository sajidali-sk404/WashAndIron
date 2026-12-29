import { AppError } from "../errors.ts";
import { requireEnv } from "../secrets.ts";

export interface ProviderPayment {
  id: string;
  status: "paid" | "failed" | "pending";
  amountHalalas: number;
  refundedHalalas: number;
  currency: string;
  // The id of our payment row, set by the client in the provider metadata.
  paymentId: string | null;
}

export interface PaymentProvider {
  fetchPayment(providerPaymentId: string): Promise<ProviderPayment>;
  refund(
    providerPaymentId: string,
    amountHalalas: number,
  ): Promise<{ refundId: string }>;
}

export class MoyasarProvider implements PaymentProvider {
  constructor(
    private readonly secretKey: string,
    private readonly fetcher: typeof fetch = fetch,
  ) {}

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
      throw new AppError(
        response.status === 404
          ? "payment_not_found"
          : "payment_provider_error",
        response.status === 404 ? 404 : 502,
      );
    }
    return await response.json();
  }
}

// Development only. Ids look like `fake_<paid|failed>_<halalas>_<paymentId>`.
export class FakePaymentProvider implements PaymentProvider {
  fetchPayment(providerPaymentId: string): Promise<ProviderPayment> {
    const match = /^fake_(paid|failed)_(\d+)_([0-9a-f-]{36})$/.exec(
      providerPaymentId,
    );
    if (!match) return Promise.reject(new AppError("payment_not_found", 404));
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

// No default: a fake provider must be chosen on purpose.
export function paymentProvider(): PaymentProvider {
  const name = requireEnv("PAYMENT_PROVIDER");
  if (name === "fake") return new FakePaymentProvider();
  if (name === "moyasar") {
    return new MoyasarProvider(requireEnv("MOYASAR_SECRET_KEY"));
  }
  throw new Error("Unknown PAYMENT_PROVIDER");
}
