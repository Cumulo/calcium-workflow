import assert from "node:assert/strict";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

const output = resolve(process.argv[2] ?? "js-out");
const load = (name) => import(pathToFileURL(resolve(output, name)).href);
// Only module initialization uses these browser capabilities; no connection is started.
globalThis.document = {
  querySelector() { return null; },
  createElement(tag) {
    assert.equal(tag, "canvas");
    return { getContext(kind) { assert.equal(kind, "2d"); return {}; } };
  },
};
const c = await load("calcit.core.mjs");
const client = await load("app.sync.client.mjs");
const { validate_store_patch } = client;
const ws = await load("ws-edn.client.mjs");
const { TwigChange, TwigKey, TwigVal, TwigEntry, twig_entry_tag } = await load("recollect.edn-diff.mjs");
const { database, session, ServerMessage, store__GT_twig_val, twig_val__GT_store, decode_server_message, decode_client_message } = await load("app.schema.mjs");
const { twig_container, twig_shared } = await load("app.twig.container.mjs");

const enumTag = (v) => (typeof v?.tag === "string" ? v.tag : v?.tag?.value);
const enumField = (v, i = 0) => (Array.isArray(v?.fields) ? v.fields[i] : v?.get?.(i + 1));
const mkEnum = (def, tag, ...fields) => ({ __enum: def.name ?? def, tag, fields });
const tkTag = (name) => mkEnum(TwigKey, "tag", name);
const tvNum = (n) => mkEnum(TwigVal, "number", n);
const tvStr = (s) => mkEnum(TwigVal, "string", s);
const tvNil = () => mkEnum(TwigVal, "nil");
const tvMap = (entries) => mkEnum(TwigVal, "map", entries);
const chAssoc = (key, val) => mkEnum(TwigChange, "assoc", key, val);
const chUpdate = (key, inner) => mkEnum(TwigChange, "update", key, inner);
const chReplace = (val) => mkEnum(TwigChange, "replace", val);
const list = (...items) => c.arrayToList(items);

for (const envelope of [42, mkEnum(ServerMessage, "patch", 1, 2, list(42))]) {
  assert.equal(enumTag(decode_server_message(envelope)), "err");
}
const validPatch = mkEnum(ServerMessage, "patch", 1, 2, list(chReplace(tvNum(3))));
const validEnvelope = decode_server_message(validPatch);
assert.equal(enumTag(validEnvelope), "ok");
assert.equal(enumTag(enumField(validEnvelope, 0)), "patch");

for (const value of [42, c.parse_cirru_edn("{}")]) {
  assert.equal(enumTag(decode_client_message(value)), "err");
}

const base = twig_container(database, session, twig_shared(database, 0));
const updated = validate_store_patch(base, 9, 9, list(chAssoc(tkTag("count"), tvNum(2))));
assert.equal(enumTag(updated), "ok");
assert.equal(enumField(updated, 0).count, 2);

const invalid = validate_store_patch(base, 9, 9, list(
  chAssoc(tkTag("count"), tvNum(2)),
  chUpdate(tkTag("missing"), chReplace(tvNum(3))),
));
assert.equal(enumTag(invalid), "err");
assert.equal(enumTag(enumField(invalid, 0)), "invalid-patch");
assert.notEqual(base.count, 2);

const mismatch = validate_store_patch(base, 9, 10, list());
assert.equal(enumTag(mismatch), "err");
assert.equal(enumTag(enumField(mismatch, 0)), "revision-mismatch");

const store = twig_container(database, session, twig_shared(database, 0));
const unchanged = validate_store_patch(store, 9, 9, list());
assert.equal(enumTag(unchanged), "ok");
assert.ok(c._$n__$e_(store, enumField(unchanged, 0)));
assert.equal(enumTag(twig_val__GT_store(store__GT_twig_val(store))), "ok");

// Exercise actual state publication and wire acknowledgement, with no network.
const sent = [];
const socket = { readyState: 1, send(data) { sent.push(data); }, close() {} };
const connection = ws.create_client_with_$x_("ws://test.invalid", c.parse_cirru_edn("{}"), () => socket);
socket.onopen({});
c.reset_$x_(ws._$s_global_client, mkEnum({ name: "calcit.core/Option" }, "some", connection));
const consoleError = console.error;
const consoleWarn = console.warn;
console.error = () => {};
console.warn = () => {};
try {
  const ready = mkEnum(client.ClientState, "ready", store);
  c.reset_$x_(client._$s_store, ready);
  c.reset_$x_(client._$s_sync_revision, 9);
  for (const changes of [
    list(chReplace(tvStr("different-type"))),
    list(chReplace(tvMap(list()))),
    list(chAssoc(tkTag("count"), tvNum(2)), chAssoc(tkTag("color"), tvNum(42))),
    list(chUpdate(tkTag("session"), chAssoc(tkTag("id"), tvStr("bad-id")))),
  ]) {
    sent.length = 0;
    assert.equal(client.apply_server_patch_$x_(9, 10, changes), undefined);
    assert.strictEqual(c.deref(client._$s_store), ready);
    assert.equal(c.deref(client._$s_sync_revision), 9);
    assert.equal(sent.length, 1);
    assert.ok(sent[0].includes("sync/resume"));
  }

  sent.length = 0;
  client.apply_server_patch_$x_(9, 10, list(chAssoc(tkTag("count"), tvNum(2))));
  assert.equal(enumField(c.deref(client._$s_store), 0).count, 2);
  assert.equal(c.deref(client._$s_sync_revision), 10);
  assert.equal(sent.length, 1);
  assert.ok(sent[0].includes("sync/ack") && sent[0].includes("10"));

  // Login patch updating nested UserView via TwigVal
  const userMap = tvMap(list(
    twig_entry_tag("id", tvStr("test-id")),
    twig_entry_tag("name", tvStr("test-user")),
    twig_entry_tag("avatar", tvNil()),
    twig_entry_tag("nickname", tvStr("test-user")),
  ));
  sent.length = 0;
  client.apply_server_patch_$x_(10, 11, list(chAssoc(tkTag("user"), userMap)));
  assert.equal(c.deref(client._$s_sync_revision), 11, "wire login patch must be applied and acknowledged");
  assert.equal(enumTag(enumField(c.deref(client._$s_store), 0).user), "some");
  assert.equal(sent.length, 1);
  assert.ok(sent[0].includes("sync/ack") && sent[0].includes("11"));

  const beforeInvalidWire = c.deref(client._$s_store);
  const badUserMap = tvMap(list(
    twig_entry_tag("id", tvNum(42)),
    twig_entry_tag("name", tvStr("test-user")),
    twig_entry_tag("avatar", tvNil()),
    twig_entry_tag("nickname", tvStr("test-user")),
  ));
  sent.length = 0;
  client.apply_server_patch_$x_(11, 12, list(chAssoc(tkTag("user"), badUserMap)));
  assert.strictEqual(c.deref(client._$s_store), beforeInvalidWire);
  assert.equal(c.deref(client._$s_sync_revision), 11);
  assert.equal(sent.length, 1);
  assert.ok(sent[0].includes("sync/resume"));

  const published = c.deref(client._$s_store);
  sent.length = 0;
  client.apply_server_patch_$x_(9, 12, list(chAssoc(tkTag("count"), tvNum(3))));
  assert.strictEqual(c.deref(client._$s_store), published);
  assert.equal(c.deref(client._$s_sync_revision), 11);
  assert.equal(sent.length, 1);
  assert.ok(sent[0].includes("sync/resume"));
} finally {
  console.error = consoleError;
  console.warn = consoleWarn;
  ws.client_close_$x_(connection);
  c.reset_$x_(ws._$s_global_client, mkEnum({ name: "calcit.core/Option" }, "none"));
}
console.log("Client patch JS: typed envelope validation, atomic rollback, resync and acknowledgement passed");
