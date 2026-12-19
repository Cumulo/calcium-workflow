import assert from "node:assert/strict";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

const output = resolve(process.argv[2] ?? "js-out");
const load = name => import(pathToFileURL(resolve(output, name)).href);

const { database, decode_sessions, decode_users } = await load("app.schema.mjs");
const { twig_container, twig_shared } = await load("app.twig.container.mjs");
const { twig_user } = await load("app.twig.user.mjs");
const { parse_cirru_edn: parse, format_cirru_edn: format, to_js_data: js } = await load("calcit.core.mjs");

const enumTag = v => (typeof v?.tag === "string" ? v.tag : v?.tag?.value);
const enumField = (v, i = 0) => (Array.isArray(v?.fields) ? v.fields[i] : v?.get?.(i + 1));
const structField = (s, name) => (s && typeof s.get === "function" ? s.get(name) : s?.[name]);
const mapGet = (m, key) => (m && typeof m.get === "function" ? m.get(key) : m?.[key]);

const decodedValue = (result, label) => {
  if (enumTag(result) !== "ok") throw new Error(`Invalid ${label}`);
  return enumField(result, 0);
};
const decodeDb = data => {
  const sessionsRes = decode_sessions(mapGet(data, Symbol.for(":sessions")) ?? new Map(), ":sessions");
  if (enumTag(sessionsRes) !== "ok") return sessionsRes;
  const usersRes = decode_users(mapGet(data, Symbol.for(":users")) ?? new Map(), ":users");
  if (enumTag(usersRes) !== "ok") return usersRes;
  return {
    __enum: "calcit.core/Result",
    tag: "ok",
    fields: [Object.freeze({ ...database, sessions: enumField(sessionsRes, 0), users: enumField(usersRes, 0) })],
  };
};
const project = source => {
  const db = decodedValue(
    decodeDb(parse(`{} (:sessions ({} (0 $ ${source}))) (:users ({}))`)),
    "session",
  );
  const session = mapGet(structField(db, "sessions"), 0);
  return twig_container(db, session, twig_shared(db, 0));
};
const missing = project("{} (:id 0)");
const explicit = project("{} (:id 0) (:nickname nil) (:user-id nil)");
assert.deepEqual(js(missing), js(explicit));
assert.equal(enumTag(structField(structField(missing, "session"), "id")), "some");
assert.equal(enumField(structField(structField(missing, "session"), "id"), 0), 0);
for (const key of ["nickname", "user-id"]) {
  assert.equal(enumTag(structField(structField(missing, "session"), key)), "none");
}
const present = project("{} (:id 0) (:nickname |) (:user-id nil)");
assert.equal(enumTag(structField(structField(present, "session"), "nickname")), "some");
assert.equal(enumField(structField(structField(present, "session"), "nickname"), 0), "");
for (const value of [missing, present]) {
  assert.ok(format(value).includes("SessionView"));
}
for (const source of ["{} (:id |bad)", "{} (:id 0) (:nickname 42)", "{} (:id 0) (:user-id 42)"]) {
  assert.throws(() => project(source), /Invalid session/);
}
const user = source => {
  const db = decodedValue(
    decodeDb(parse(`{} (:sessions ({})) (:users ({} (|u1 $ ${source})))`)),
    "user",
  );
  return twig_user(mapGet(structField(db, "users"), "u1"));
};
assert.equal(enumTag(structField(user("{} (:id |u1) (:name |demo) (:password |hash)"), "nickname")), "none");
const named = user("{} (:id |u1) (:name |demo) (:nickname |nick) (:avatar |image) (:password |hash)");
assert.equal(enumTag(structField(named, "nickname")), "some");
assert.equal(enumField(structField(named, "nickname"), 0), "nick");
assert.equal(enumTag(structField(named, "avatar")), "some");
assert.equal(enumField(structField(named, "avatar"), 0), "image");

const persistedDb = decodedValue(
  decodeDb(parse("{} (:sessions ({})) (:users ({} (|u1 $ {} (:id |u1) (:name |demo) (:nickname |) (:avatar nil) (:password |hash))))")),
  "persisted database fixture",
);
const restoredUsers = decodedValue(
  decode_users(structField(parse(format(persistedDb)), "users"), ":users"),
  "nominal persisted users",
);
assert.deepEqual(js(restoredUsers), js(structField(persistedDb, "users")));

const invalidNominalOption = "{} (|u1 $ %{} 'User (:id |u1) (:name |demo) (:nickname (%:: 'Option :some 42)) (:avatar (%:: 'Option :none)) (:password |hash))";
assert.equal(enumTag(decode_users(parse(invalidNominalOption), ":users")), "err");
for (const source of ["{} (:id |u1) (:name |demo) (:nickname 42) (:password |hash)", "{} (:id |u1) (:name |demo) (:avatar false) (:password |hash)"]) {
  assert.throws(() => user(source), /Invalid user/);
}
console.log("Session/User Option JS: absent/present, nominal persistence, invalid types and EDN roundtrips passed");
