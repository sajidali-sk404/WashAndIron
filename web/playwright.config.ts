import { defineConfig } from "@playwright/test";

// Needs the local backend (`npm start` in the project root) and a production
// build. The tests create orders and change prices, so they run locally only.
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
  webServer: { command: "pnpm start --port 3100", url: `${site}/ar`, env: { GOOGLE_SIGN_IN: "true" }, reuseExistingServer: false, timeout: 60_000 },
});
