// Sets up the hosted DEVELOPMENT project: the missing migrations, then the invented
// sample data if it is empty. Never for production. It connects directly, so
// it needs neither Docker nor the Supabase CLI.
//   npm run hosted:setup
import { readdirSync, readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import pg from "pg";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const ref = /project_ref=([a-z0-9]+)/.exec(readFileSync(join(root, ".mcp.json"), "utf8"))[1];
const host = process.env.HOSTED_DB_HOST ?? "aws-1-eu-west-1.pooler.supabase.com";
const fail = (message) => {
  console.error(message);
  process.exit(1);
};

/** Typed characters are not shown, and the password is never written anywhere. */
function askPassword() {
  if (!process.stdin.isTTY) return Promise.resolve(readFileSync(0, "utf8").trim());
  process.stdout.write("Database password (typing stays hidden, then press Enter): ");
  process.stdin.setRawMode(true);
  process.stdin.setEncoding("utf8");
  return new Promise((done) => {
    let text = "";
    process.stdin.on("data", (chunk) => {
      for (const key of chunk) {
        if (key === "\r" || key === "\n") {
          process.stdin.setRawMode(false);
          process.stdin.pause();
          process.stdout.write("\n");
          return done(text);
        }
        if (key === "\u0003") process.exit(1);
        text = key === "\b" || key === "\u007f" ? text.slice(0, -1) : text + key;
      }
    });
  });
}

const password = await askPassword();
if (!password) fail("No password was typed. Nothing was changed.");

// Encrypted like psql's sslmode=require: Supabase signs its database certificates itself.
const db = new pg.Client({ host, port: Number(process.env.HOSTED_DB_PORT ?? 5432), database: "postgres",
  user: `postgres.${ref}`, password, ssl: { rejectUnauthorized: false }, connectionTimeoutMillis: 20_000 });
try {
  await db.connect();
} catch (error) {
  fail(/password authentication failed/.test(error.message) ? "That password was refused. Nothing was changed."
    : `Could not connect. Nothing was changed. ${error.message}`);
}

/** Runs a whole file as one transaction, so a failure leaves nothing half done. */
async function apply(sql) {
  try {
    await db.query("begin");
    await db.query(sql);
    await db.query("commit");
  } catch (error) {
    await db.query("rollback").catch(() => {});
    fail(`Stopped, and this step was rolled back: ${error.message}`);
  }
}
const rows = async (sql) => (await db.query(sql)).rows;
const count = async (table) => Number((await rows(`select count(*) from ${table}`))[0].count);

await apply(`set local client_min_messages = warning;
  create schema if not exists supabase_migrations;
  create table if not exists supabase_migrations.schema_migrations (version text primary key);
  alter table supabase_migrations.schema_migrations add column if not exists statements text[], add column if not exists name text;`);
const done = new Set((await rows("select version from supabase_migrations.schema_migrations")).map((r) => r.version));

const dir = join(root, "supabase", "migrations");
for (const file of readdirSync(dir).filter((f) => f.endsWith(".sql")).sort()) {
  const [, version, name] = /^(\d+)_(.+)\.sql$/.exec(file);
  if (done.has(version)) continue;
  console.log(`Applying ${file}`);
  await apply(`${readFileSync(join(dir, file), "utf8")}\n;insert into supabase_migrations.schema_migrations (version, name) values ('${version}', '${name}');`);
}

if ((await count("public.branches")) === 0) {
  console.log("Adding invented sample data");
  await apply(readFileSync(join(root, "supabase", "seed.sql"), "utf8"));
}
await db.query("notify pgrst, 'reload schema'");
console.log(`\nDone. Branches: ${await count("public.branches")}, test accounts: ${await count("auth.users")}.`);
await db.end();
