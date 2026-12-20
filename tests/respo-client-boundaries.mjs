import assert from "node:assert/strict";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

const output = resolve(process.argv[2] ?? "js-out");
const load = name => import(pathToFileURL(resolve(output, name)).href);
const listeners = new Map();
const intervals = new Map();
const timeouts = new Map();
let timerId = 0;
globalThis.document = {
  visibilityState: "visible",
  querySelector() { return null; },
  createElement(tag) {
    assert.equal(tag, "canvas");
    return { getContext(kind) { assert.equal(kind, "2d"); return {}; } };
  },
};
Object.defineProperty(globalThis, "navigator", { configurable: true, value: { onLine: true } });
globalThis.window = {
  innerWidth: 1024,
  innerHeight: 768,
  devicePixelRatio: 1,
  document: globalThis.document,
  onbeforeunload() {},
  matchMedia: () => ({ matches: false, addEventListener() {}, removeEventListener() {} }),
  addEventListener(name, callback) {
    if (!listeners.has(name)) listeners.set(name, new Set());
    listeners.get(name).add(callback);
  },
  removeEventListener(name, callback) {
    listeners.get(name)?.delete(callback);
    if (listeners.get(name)?.size === 0) listeners.delete(name);
  },
  postMessage() {},
  open: () => null,
};
globalThis.setInterval = (callback, ms) => { const id = ++timerId; intervals.set(id, { callback, ms }); return id; };
globalThis.clearInterval = id => intervals.delete(id);
globalThis.setTimeout = (callback, ms) => { const id = ++timerId; timeouts.set(id, { callback, ms }); return id; };
globalThis.clearTimeout = id => timeouts.delete(id);

const c = await load("calcit.core.mjs");
const client = await load("app.sync.client.mjs");
const schema = await load("app.schema.mjs");
const ws = await load("ws-edn.client.mjs");
const { comp_container, comp_offline } = await load("app.comp.container.mjs");
const { comp_profile } = await load("app.comp.profile.mjs");
const { twig_container, twig_shared } = await load("app.twig.container.mjs");
const { twig_user } = await load("app.twig.user.mjs");
const { make_string } = await load("respo.render.html.mjs");

const mkEnum = (name, tag, ...fields) => ({ __enum: name, tag, fields });
const enumTag = v => (typeof v?.tag === "string" ? v.tag : v?.tag?.value);
const enumField = (v, i = 0) => (Array.isArray(v?.fields) ? v.fields[i] : v?.get?.(i + 1));

const dispatch = client.dispatch_from_respo_$x_;
assert.equal(dispatch(mkEnum("app.schema/Op", "states", c.arrayToList([c.newTag("field")]), c.parse_cirru_edn("{} (:value |kept)"))), undefined);
assert.deepEqual(c.to_js_data(c.deref(client._$s_states)).states.field.data, { value: "kept" });
assert.equal(dispatch(mkEnum("app.schema/Op", "states", c.arrayToList([c.newTag("mixed"), "id", 7]), c.parse_cirru_edn("{} (:value |kept)"))), undefined);
assert.deepEqual(c.to_js_data(c.deref(client._$s_states)).states.mixed.id["7"].data, { value: "kept" });
const priorStates = c.deref(client._$s_states);
for (const raw of [42, c.parse_cirru_edn("{}"), c.parse_cirru_edn(":: :states 42 $ {}"), c.parse_cirru_edn(":: :states ([] true) $ {}")]) {
  assert.throws(() => client.dispatch_from_respo_$x_(raw), /Invalid-UI-operation/);
  assert.strictEqual(c.deref(client._$s_states), priorStates);
}
assert.throws(() => client.dispatch_from_respo_$x_(c.parse_cirru_edn(":: :unknown")), /Invalid-UI-operation/);

const sent = [];
const socket = { readyState: 1, send(data) { sent.push(data); }, close() {} };
const connection = ws.create_client_with_$x_("ws://test.invalid", c.parse_cirru_edn("{}"), () => socket);
socket.onopen({});
c.reset_$x_(ws._$s_global_client, mkEnum("calcit.core/Option", "some", connection));
assert.equal(dispatch(mkEnum("app.schema/Op", "user/log-out")), undefined);
assert.ok(sent.at(-1).includes("user/log-out"));

c.reset_$x_(client._$s_connected_$q_, true);
client.install_activity_lifecycle_$x_();
client.install_activity_lifecycle_$x_();
assert.equal(listeners.size, 4);
assert.ok([...listeners.values()].every(callbacks => callbacks.size === 1));
assert.equal(intervals.size, 1);
const heartbeat = [...intervals.values()][0];
assert.equal(heartbeat.ms, 30000);
assert.equal(heartbeat.callback(), undefined);
document.visibilityState = "hidden";
for (const callback of listeners.get("visibilitychange")) assert.equal(callback({}), undefined);
document.visibilityState = "visible";
// DOM ignores the listener's return; this branch also schedules the library's touch cooldown.
for (const callback of listeners.get("visibilitychange")) callback({});
client.cleanup_activity_lifecycle_$x_();
assert.equal(listeners.size, 0);
assert.equal(intervals.size, 0);
assert.equal(timeouts.size, 0);
ws.client_close_$x_(connection);
c.reset_$x_(ws._$s_global_client, mkEnum("calcit.core/Option", "none"));

for (const text of ["Loading...", "No connection..."]) {
  const html = make_string(comp_offline(text));
  assert.ok(html.includes(text));
  assert.ok(html.includes('data-comp="comp-offline"'));
}
const store = twig_container(schema.database, schema.session, twig_shared(schema.database, 0));
const resourceModule = await load("app.feature.kanban.resource.mjs");
const emptyPartitions = c.parse_cirru_edn("{}");
const html = make_string(comp_container(c.parse_cirru_edn("{} (:cursor ([]))"), store, emptyPartitions, resourceModule.empty_resources));
for (const text of ["Username", "Password", "Sign up", "Log in"]) assert.ok(html.includes(text), text);
assert.ok(html.includes('data-comp="comp-login"'));

const profileUser = twig_user({
  __struct: "app.schema/User",
  id: "u1",
  name: "Ada",
  nickname: mkEnum("calcit.core/Option", "none"),
  avatar: mkEnum("calcit.core/Option", "none"),
  password: "hash",
});
const renderMembers = map => make_string(comp_profile(profileUser, map));
const presentMember = renderMembers(c._$n__$M_(7, mkEnum("calcit.core/Option", "some", "Grace")));
assert.ok(presentMember.includes("Grace"));
assert.ok(!presentMember.includes("Option"));
const absentMember = renderMembers(c._$n__$M_(7, mkEnum("calcit.core/Option", "none")));
assert.ok(absentMember.includes("Members:"));
assert.ok(!absentMember.includes("Option"));
const { comp_board, comp_history, comp_settings } = await load("app.feature.kanban.comp.mjs");
const { view_fixture } = await load("app.feature.kanban.workload.mjs");
const fixture = view_fixture();
const [boardView, missingView, detailResources, userView, emptyResources] = [0, 1, 2, 3, 4].map(index => (Array.isArray(fixture) ? fixture[index] : fixture.get(index)));
const viewStates = c.parse_cirru_edn("{} (:cursor ([]))");
const boardHtml = make_string(comp_board(viewStates, boardView, detailResources, false));
for (const text of ["Roadmap", "Todo", "Doing", "Done", "Ship-partitions", "Cold-text", "cold rev 0 / hot rev 0"]) {
  assert.ok(boardHtml.includes(text), `board view: ${text}`);
}
assert.ok(make_string(comp_board(viewStates, missingView, emptyResources, false)).includes("Board not found."));
// After Save the panel clears its draft to None; it must fall back to the cached cold description.
const clearedDraft = c._$n__$M_(
  c.newTag("cursor"), c.arrayToList([]),
  c.newTag("detail-c1"), c._$n__$M_(c.newTag("cursor"), c.arrayToList([c.newTag("detail-c1")]), c.newTag("data"), mkEnum("calcit.core/Option", "none")),
);
assert.ok(make_string(comp_board(clearedDraft, boardView, detailResources, false)).includes("Cold-text"), "cleared draft shows cached detail");
assert.ok(make_string(comp_history(emptyResources, userView)).includes(">Load<"));
assert.ok(make_string(comp_settings(userView)).includes("Compact cards: off"));
console.log("Respo client: typed :states and Op dispatch, decoder rejection, lifecycle replacement/cleanup, three SSR views, Kanban board/history/settings SSR and member Option rendering passed without a network connection");
