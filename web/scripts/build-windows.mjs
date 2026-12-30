// The Cloudflare build on Windows without Developer Mode. Elsewhere use `pnpm cf:build`.
// NEXT_PUBLIC_API_URL must be set to the address of the deployed backend.
import { execSync } from "node:child_process";
import { rmSync } from "node:fs";
import { resolve } from "node:path";

for (const dir of [".next", ".open-next"]) rmSync(dir, { recursive: true, force: true });
const env = { ...process.env, NODE_OPTIONS: `--require "${resolve("scripts/junctions.cjs").replaceAll("\\", "/")}"` };
const run = (command, extra = {}) => execSync(command, { stdio: "inherit", env: { ...env, ...extra } });

run("pnpm build", { NEXT_PRIVATE_STANDALONE: "true", NEXT_PRIVATE_OUTPUT_TRACE_ROOT: resolve(".") });
run("node scripts/fill-standalone.cjs");
run("pnpm exec opennextjs-cloudflare build --skipNextBuild");
