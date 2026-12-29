// SMS, push and ZATCA have no real provider yet. Add one by implementing the
// interface and selecting it in the matching factory below.
import { requireEnv } from "../secrets.ts";

export interface SmsProvider {
  send(phone: string, message: string): Promise<void>;
}

export interface PushMessage {
  title_ar: string;
  title_en: string;
  data: Record<string, string>;
}

export interface PushProvider {
  send(tokens: string[], message: PushMessage): Promise<void>;
}

export interface InvoiceRequest {
  invoiceId: string;
  kind: "invoice" | "credit_note";
  amountHalalas: number;
  vatHalalas: number;
}

export interface InvoiceProvider {
  issue(request: InvoiceRequest): Promise<{ reference: string }>;
}

function requireFake(variable: string): void {
  if (requireEnv(variable) !== "fake") throw new Error(`Unknown ${variable}`);
}

// The fakes send nothing and log nothing that identifies a person.
export function smsProvider(): SmsProvider {
  requireFake("SMS_PROVIDER");
  return {
    send: () => {
      console.info("fake_sms_sent");
      return Promise.resolve();
    },
  };
}

export function pushProvider(): PushProvider {
  requireFake("PUSH_PROVIDER");
  return {
    send: (tokens) => {
      console.info("fake_push_sent", tokens.length);
      return Promise.resolve();
    },
  };
}

export function invoiceProvider(): InvoiceProvider {
  requireFake("INVOICE_PROVIDER");
  return {
    issue: (request) =>
      Promise.resolve({ reference: `fake-${request.invoiceId}` }),
  };
}
