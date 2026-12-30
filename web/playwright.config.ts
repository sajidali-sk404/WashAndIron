import { defineConfig } from "@playwright/test";

// Starts its own backend (cloudflare/) with fresh, invented data, and needs a production
// build of the website. The tests create orders and change prices, so they run locally only.
// E2E_CLOUDFLARE=1 tests the Cloudflare build (`pnpm cf:build`) instead of Next.js.
// Its own port, so a running `pnpm dev` is neither used nor disturbed.
export const site = "http://localhost:3100";

export default defineConfig({
  testDir: "e2e",
  workers: 1,
  timeout: 90_000,
  expect: { timeout: 15_000 },
  reporter: "list",
  use: { baseURL: site, channel: "chrome", screenshot: "only-on-failure", trace: "off", locale: "ar-SA" },
  projects: [
    { name: "setup", testMatch: /setup\.ts/ },
    { name: "site", testMatch: /.*\.spec\.ts/, dependencies: ["setup"] },
  ],
  webServer: [{
    command: "node -e \"require('fs').rmSync('.wrangler/e2e',{recursive:true,force:true})\" && npx wrangler dev --port 8787 --persist-to .wrangler/e2e --var SMS_PROVIDER:fake --var PAYMENT_PROVIDER:fake --var PLACES_PROVIDER:fake --var TEST_OTP:123456 --var TOKEN_SECRET:e2e-only --var WEB_ORIGINS:http://localhost:3100",
    cwd: "../cloudflare", port: 8787, reuseExistingServer: false, timeout: 90_000,
  }, { command: process.env.E2E_CLOUDFLARE ? "pnpm cf:preview --port 3100 --var GOOGLE_SIGN_IN:true" : "pnpm start --port 3100", url: `${site}/ar`, env: { GOOGLE_SIGN_IN: "true" }, reuseExistingServer: false, timeout: 60_000 }],
});
