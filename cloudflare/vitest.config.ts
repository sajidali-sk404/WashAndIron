import { cloudflareTest } from "@cloudflare/vitest-plugin";
import { defineConfig } from "vitest/config";

export default defineConfig({
  plugins: [
    cloudflareTest({
      // The demo setup has no R2, so the tests cover keeping files in the database.
      wrangler: { configPath: "./wrangler.demo.jsonc" },
      miniflare: { bindings: { SMS_PROVIDER: "fake", PAYMENT_PROVIDER: "fake", PLACES_PROVIDER: "fake", TEST_OTP: "123456", TOKEN_SECRET: "test-token-secret" } },
    }),
  ],
});
