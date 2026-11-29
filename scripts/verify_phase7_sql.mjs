import fs from "node:fs";
import { fileURLToPath } from "node:url";
const { PGlite } = await import(
  process.env.KARIGAR_PGLITE_MODULE ?? "@electric-sql/pglite"
);
process.chdir(fileURLToPath(new URL("../", import.meta.url)));
const db = new PGlite();
await db.exec(`
  create role anon;
  create role authenticated;
  create role service_role bypassrls;
  create schema auth;
  create schema storage;
  grant usage on schema auth, storage to anon, authenticated, service_role;
  create table auth.users(id uuid primary key, email text, raw_user_meta_data jsonb default '{}');
  create function auth.uid() returns uuid language sql stable as
    $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
  create table storage.buckets(id text primary key, name text, public bool, file_size_limit bigint, allowed_mime_types text[]);
  create table storage.objects(id uuid default gen_random_uuid(), bucket_id text, name text);
  alter table storage.objects enable row level security;
  grant select on storage.objects to anon;
  grant select, insert, update, delete on storage.objects to authenticated;
`);
const migrations = fs.readdirSync("supabase/migrations").sort();
const versions = migrations.map((file) => file.split("_")[0]);
if (
  new Set(versions).size !== versions.length ||
  versions.some((v, i) => !/^\d{14}$/.test(v) || (i && versions[i - 1] >= v))
) throw Error("Invalid migration sequence");
for (const name of migrations) {
  try {
    await db.exec(fs.readFileSync("supabase/migrations/" + name, "utf8"));
  } catch (error) {
    throw new Error(name + ": " + error.message);
  }
}
console.log("Applied " + migrations.length + " migrations");
let failed = 0;
for (
  const name of fs.readdirSync("supabase/tests").filter((file) =>
    file.endsWith(".sql")
  ).sort()
) {
  try {
    await db.exec(fs.readFileSync("supabase/tests/" + name, "utf8"));
    console.log("PASS " + name);
  } catch (error) {
    failed++;
    console.error("FAIL " + name + ": " + error.message);
    await db.exec("rollback; reset role");
  }
}
await db.close();
process.exitCode = failed ? 1 : 0;
