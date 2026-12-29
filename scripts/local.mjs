// Runs the backend on this computer with Docker, without the Supabase CLI.
//   node scripts/local.mjs start [--studio] | stop | status | reset | test | lint | types | e2e | functions | google
// Local only: `reset` erases the local database.
import { execFileSync, spawnSync } from "node:child_process";
import { cpSync, existsSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const local = join(root, "supabase", "local");
const [command, ...flags] = process.argv.slice(2);
const SERVICES = ["db", "api-gw", "auth", "rest", "storage", "imgproxy", "functions", "meta", "realtime"];

const docker = (args, options = {}) =>
  spawnSync("docker", args, { cwd: local, encoding: "utf8", maxBuffer: 1 << 28, ...options });
const compose = (...args) => docker(["compose", "-p", "wash-and-iron", "-f", "docker-compose.yml", "-f", "docker-compose.override.yml", ...args], { stdio: "inherit" });
const psql = (input, ...args) =>
  docker(["exec", "-i", "supabase-db", "psql", "-U", "postgres", "-d", "postgres", "-X", "-q", ...args], { input });
const fail = (message) => {
  console.error(message);
  process.exit(1);
};

function env() {
  const file = join(local, ".env");
  if (!existsSync(file)) fail("supabase/local/.env is missing. See supabase/README.md, Local setup.");
  return Object.fromEntries(
    readFileSync(file, "utf8").split(/\r?\n/).filter((l) => /^[A-Z0-9_]+=/.test(l)).map((l) => {
      const at = l.indexOf("=");
      return [l.slice(0, at), l.slice(at + 1).replace(/^(["'])(.*)\1$/, "$2")];
    }),
  );
}

function syncFunctions() {
  const from = join(root, "supabase", "functions");
  const to = join(local, "volumes", "functions");
  for (const entry of readdirSync(from, { withFileTypes: true })) {
    if (!entry.isDirectory()) continue;
    rmSync(join(to, entry.name), { recursive: true, force: true });
    cpSync(join(from, entry.name), join(to, entry.name), { recursive: true });
  }
}

function up() {
  env();
  syncFunctions();
  const services = flags.includes("--studio") ? [...SERVICES, "studio"] : SERVICES;
  if (compose("up", "-d", "--wait", "--wait-timeout", "240", ...services).status !== 0) {
    fail("The backend did not start. Is Docker Desktop open?");
  }
}

const isEmpty = () =>
  psql("select to_regclass('public.orders') is null", "-t", "-A").stdout.trim() === "t";

function migrate() {
  const dir = join(root, "supabase", "migrations");
  const files = readdirSync(dir).filter((f) => f.endsWith(".sql")).sort().map((f) => join(dir, f));
  for (const file of [...files, join(root, "supabase", "seed.sql")]) {
    const run = psql(readFileSync(file, "utf8"), "-1", "-v", "ON_ERROR_STOP=1");
    if (run.status !== 0) fail(`FAILED ${file}\n${run.stderr}`);
  }
  psql("notify pgrst, 'reload schema'");
  console.log("Database ready: migrations and sample data loaded.");
}

function status() {
  const e = env();
  console.log(`API             ${"http://localhost:54321"}
Database        localhost:54322
Publishable key ${e.SUPABASE_PUBLISHABLE_KEY}
Secret key      in supabase/local/.env (never put it in an app)
Studio          http://localhost:54321 when started with --studio (login in supabase/local/.env)
Test sign-in    +966500000001 (owner), code 123456. Others are in supabase/README.md`);
}

// Waits until the Google client secret is copied (or reads it from a pipe), so it is
// never typed into a file or printed. Anything else on the clipboard is ignored.
function copiedSecret(seconds) {
  console.log("Waiting. In Google Cloud, press the copy icon beside the client secret (it starts with GOCSPX-).");
  const script = `$end = (Get-Date).AddSeconds(${seconds})
    while ((Get-Date) -lt $end) {
      $text = "$(Get-Clipboard -Raw -ErrorAction SilentlyContinue)".Trim()
      if ($text -cmatch '^GOCSPX-[\\w-]{10,100}$') { $text; break }
      Start-Sleep -Milliseconds 700
    }`;
  return spawnSync("powershell", ["-NoProfile", "-Command", script], { encoding: "utf8" }).stdout;
}

function saveGoogleSecret() {
  const file = join(local, ".env");
  env();
  const value = (process.stdin.isTTY || flags[0] ? copiedSecret(Number(flags[0]) || 300) : readFileSync(0, "utf8")).trim();
  if (value.endsWith(".apps.googleusercontent.com")) fail("That is the client ID. Copy the client secret: it starts with GOCSPX-.");
  if (!/^GOCSPX-[\w-]{10,100}$/.test(value)) fail("No Google client secret was copied. Run this again when you are ready.");
  const text = readFileSync(file, "utf8")
    .replace(/^GOOGLE_SECRET=.*$/m, () => `GOOGLE_SECRET=${value}`).replace(/^GOOGLE_ENABLED=.*$/m, "GOOGLE_ENABLED=true");
  if (!text.includes(`GOOGLE_SECRET=${value}`)) fail("Add a GOOGLE_SECRET= line to supabase/local/.env first.");
  writeFileSync(file, text);
  console.log("Google secret saved in supabase/local/.env. Restart the backend with npm start.");
}

switch (command) {
  case "google":
    saveGoogleSecret();
    break;
  case "start":
    up();
    if (isEmpty()) migrate();
    status();
    break;
  case "stop":
    process.exit(compose("stop").status);
    break;
  case "status":
    compose("ps", "--format", "table {{.Name}}\t{{.Status}}");
    status();
    break;
  case "reset":
    compose("down", "--volumes");
    rmSync(join(local, "volumes", "storage"), { recursive: true, force: true });
    up();
    migrate();
    break;
  case "functions":
    syncFunctions();
    compose("restart", "functions");
    break;
  case "test": {
    const dir = join(root, "supabase", "tests");
    let passed = 0, bad = 0;
    for (const name of readdirSync(dir).filter((f) => f.endsWith(".sql")).sort()) {
      const run = psql(readFileSync(join(dir, name), "utf8"), "-t", "-A", "-v", "ON_ERROR_STOP=1");
      const lines = run.stdout.split(/\r?\n/);
      const plan = Number(lines.find((l) => /^1\.\.\d+$/.test(l))?.slice(3) ?? -1);
      const good = lines.filter((l) => l.startsWith("ok ")).length;
      passed += good;
      const fine = run.status === 0 && plan === good && !lines.some((l) => l.startsWith("not ok"));
      console.log(`${fine ? "ok  " : "FAIL"} ${name} ${good}/${plan}`);
      if (!fine) {
        bad++;
        console.log([...lines.filter((l) => l.trim() && !l.startsWith("ok ")), run.stderr].join("\n"));
      }
    }
    console.log(`${passed} assertions passed, ${bad} files with problems`);
    process.exit(bad ? 1 : 0);
    break;
  }
  case "lint": {
    const run = psql(`begin; create extension if not exists plpgsql_check;
      select n.nspname || '.' || p.proname || ' ' || r.level || ': ' || r.message
      from pg_proc p join pg_namespace n on n.oid = p.pronamespace
      join pg_language l on l.oid = p.prolang and l.lanname = 'plpgsql'
      left join pg_trigger t on t.tgfoid = p.oid
      cross join lateral plpgsql_check_function_tb(p.oid, coalesce(t.tgrelid, 0), fatal_errors := false) r
      where n.nspname in ('public', 'private') and r.level like 'error%'; rollback;`,
      "-t", "-A", "-v", "ON_ERROR_STOP=1");
    if (run.status !== 0) fail(run.stderr);
    if (run.stdout.trim()) fail(run.stdout);
    console.log("No database lint errors");
    break;
  }
  case "types": {
    const run = docker(["exec", "supabase-meta", "node", "-e",
      "fetch('http://127.0.0.1:8080/generators/typescript?included_schemas=public').then(async r=>{const t=await r.text();if(!r.ok)throw new Error(t);process.stdout.write(t)}).catch(e=>{console.error(e.message);process.exit(1)})"]);
    // Never replace good types with an empty file.
    if (run.status !== 0 || !run.stdout.includes("export type Database")) fail(`Types not written: ${run.stderr}`);
    writeFileSync(join(root, "web", "lib", "supabase", "database.types.ts"), run.stdout);
    console.log("web/lib/supabase/database.types.ts updated");
    break;
  }
  case "e2e": {
    const e = env();
    try {
      execFileSync("node", [join(root, "scripts", "e2e.mjs")], {
        stdio: "inherit",
        env: {
          ...process.env, SUPABASE_URL: "http://127.0.0.1:54321",
          SUPABASE_PUBLISHABLE_KEY: e.SUPABASE_PUBLISHABLE_KEY, SUPABASE_SECRET_KEY: e.SUPABASE_SECRET_KEY,
          DB_CONTAINER: "supabase-db", WEBHOOK_SECRET: "test-webhook-secret",
        },
      });
    } catch (error) {
      process.exit(error.status ?? 1);
    }
    break;
  }
  default:
    fail("Use: start [--studio] | stop | status | reset | functions | test | lint | types | e2e | google");
}
