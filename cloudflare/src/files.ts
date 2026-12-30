// Where photo and catalogue files live: R2 when the account has it, else the database itself.
import type { Sql } from "./core.ts";
import type { Env } from "./env.ts";

/** A database row holds at most 2 MB. The app's photos are far smaller. */
export const DATABASE_MAX_BYTES = 1_900_000;

export interface StoredFile { body: ReadableStream | Uint8Array }

export const databaseFiles = {
  /** False when the name is taken: a file is never overwritten. */
  put: (db: Sql, key: string, body: Uint8Array) =>
    db.run("insert into files (key, body) values (?, ?) on conflict (key) do nothing", key, body) > 0,
  get: (db: Sql, key: string) => {
    const row = db.one("select body from files where key = ?", key);
    return row && new Uint8Array(row.body);
  },
  has: (db: Sql, key: string) => !!db.one("select 1 from files where key = ?", key),
  delete: (db: Sql, key: string) => { db.run("delete from files where key = ?", key); },
};

export function fileStore(env: Env, database: () => any) {
  const r2 = env.FILES;
  return {
    max: r2 ? Infinity : DATABASE_MAX_BYTES,
    async get(key: string): Promise<StoredFile | null> {
      if (r2) return r2.get(key);
      const body = (await database().readFile(key)) as Uint8Array | null;
      return body && { body };
    },
    async delete(key: string): Promise<void> {
      await (r2 ? r2.delete(key) : database().deleteFile(key));
    },
    async put(key: string, body: Uint8Array, type: string, capturedAt: string): Promise<boolean> {
      if (!r2) return (await database().writeFile(key, body)) as boolean;
      return !!(await r2.put(key, body, {
        onlyIf: { etagDoesNotMatch: "*" }, httpMetadata: { contentType: type }, customMetadata: { captured_at: capturedAt },
      }));
    },
  };
}
