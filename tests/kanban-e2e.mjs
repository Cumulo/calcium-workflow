// End-to-end smoke against a running native server:
//   port=5099 calcit calcit.cirru --entry server
//   yarn node tests/kanban-e2e.mjs ws://127.0.0.1:5099
// Two clients sign up, open the same board and exchange hot partition
// patches, cold card details and personal history over the real protocol.
import assert from "node:assert/strict";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

const url = process.argv[2] ?? "ws://127.0.0.1:5099";
const c = await import(pathToFileURL(resolve("js-out", "calcit.core.mjs")).href);
const tag = (value) => (typeof value?.tag === "string" ? value.tag : value?.tag?.value);
const field = (value, i) => (Array.isArray(value?.fields) ? value.fields[i] : value?.get?.(i + 1));
const listItem = (xs, i) => (Array.isArray(xs) ? xs[i] : xs.get(i));
const listLen = (xs) => (Array.isArray(xs) ? xs.length : xs.len());
const structField = (s, name) => (s && typeof s.get === "function" ? s.get(c.init_tags([name])[name]) : s?.[name]);
const suffix = Date.now().toString(36);

function client(name) {
  const socket = new WebSocket(url);
  const inbox = [];
  const waiters = [];
  const state = { name, socket, inbox, partitions: new Map(), replies: new Map() };
  socket.onmessage = ({ data }) => {
    const message = c.parse_cirru_edn(data);
    const kind = tag(message);
    if (kind === "snapshot" || kind === "patch") {
      const revision = kind === "snapshot" ? field(message, 0) : field(message, 1);
      send(state, `%:: 'ClientMessage :sync/ack ${revision}`);
    } else if (kind === "part/snapshot" || kind === "part/patch") {
      const key = c.format_cirru_edn(field(message, 0)).trim();
      const epoch = field(message, 1);
      let revision;
      if (kind === "part/snapshot") {
        revision = field(message, 2);
      } else {
        const deltas = field(message, 2);
        revision = structField(listItem(deltas, listLen(deltas) - 1), "revision");
        const known = state.partitions.get(key);
        assert.ok(known, `${name}: patch before snapshot for ${key}`);
        assert.equal(known.epoch, epoch, `${name}: epoch changed without snapshot`);
        assert.equal(structField(listItem(deltas, 0), "base"), known.revision, `${name}: base mismatch`);
      }
      state.partitions.set(key, { epoch, revision, last: data });
      const wireKey = key.replace(/^:: /, "%:: 'PartitionKey ").replace(/'([a-zA-Z0-9/_-]+)/g, ":$1");
      send(state, `%:: 'ClientMessage :part/ack (${wireKey}) ${epoch} ${revision}`);
    } else if (kind === "part/drop") {
      state.partitions.delete(c.format_cirru_edn(field(message, 0)).trim());
    } else if (kind === "query/reply") {
      state.replies.set(field(message, 0), data);
    }
    inbox.push({ kind, data });
    for (const waiter of waiters.splice(0)) waiter();
  };
  state.opened = new Promise((done) => (socket.onopen = done));
  state.waitFor = (predicate, label, timeout = 3000) =>
    new Promise((done, fail) => {
      const started = Date.now();
      const check = () => {
        const found = predicate(state);
        if (found) return done(found);
        if (Date.now() - started > timeout) return fail(new Error(`${name}: timed out waiting for ${label}`));
        waiters.push(check);
        setTimeout(check, 50);
      };
      check();
    });
  return state;
}

function send(state, text) {
  state.socket.send(text);
}

const dispatch = (state, op) => send(state, `%:: 'ClientMessage :dispatch ${op}`);
const kanban = (state, op) => dispatch(state, `$ %:: 'Op :kanban $ %:: 'KanbanOp ${op}`);
const route = (state, name, target) =>
  dispatch(state, `$ %:: 'Op :router/change $ %{} 'Router (:name :${name}) (:target $ %:: 'Option ${target ? `:some |${target}` : ":none"})`);
const partition = (state, key) => state.partitions.get(key);
const lastData = (state, key) => partition(state, key)?.last ?? "";

const ann = client("ann");
const bob = client("bob");
await Promise.all([ann.opened, bob.opened]);
for (const [state, user] of [[ann, `ann-${suffix}`], [bob, `bob-${suffix}`]]) {
  send(state, "%:: 'ClientMessage :sync/active 0");
  dispatch(state, `$ %:: 'Op :user/sign-up |${user} |pw`);
}
const lobbyKey = "%:: 'PartitionKey 'lobby";
await ann.waitFor((s) => partition(s, lobbyKey), "lobby snapshot");
await ann.waitFor((s) => [...s.partitions.keys()].some((k) => k.includes("'user")), "user snapshot");

kanban(ann, `:board/create |Plan-${suffix}`);
const boardId = await ann.waitFor((s) => {
  const data = lastData(s, lobbyKey);
  const m1 = data.match(new RegExp(`\\(:id \\|([^ )]+)\\) \\(:title \\|Plan-${suffix}\\)`));
  if (m1) return m1[1];
  const m2 = data.match(new RegExp(`\\|id\\)\\s*\\(:val\\s*\\(%:: 'TwigVal [:']string \\|([^ )]+)\\)\\).*\\|Plan-${suffix}`, "s"));
  if (m2) return m2[1];
  const m3 = data.match(new RegExp(`'TwigKey [:']string \\|([^ )]+)\\).*\\|Plan-${suffix}`, "s"));
  return m3?.[1];
}, `board id in lobby`);
const boardKey = `%:: 'PartitionKey 'board |${boardId}`;
route(ann, "board", boardId);
route(bob, "board", boardId);
await ann.waitFor((s) => partition(s, boardKey), "ann board snapshot");
await bob.waitFor((s) => partition(s, boardKey), "bob board snapshot");

const bobBefore = bob.inbox.length;
kanban(ann, `:card/add |${boardId} |${boardId}-todo |Ship`);
await ann.waitFor((s) => partition(s, boardKey)?.revision === 2, "ann board rev 2");
await bob.waitFor((s) => partition(s, boardKey)?.revision === 2, "bob board rev 2");
assert.equal(lastData(ann, boardKey), lastData(bob, boardKey), "subscribers share one encoded board patch");
assert.ok(lastData(bob, boardKey).includes("part/patch"), "board update arrives as a patch, not a snapshot");
assert.ok(!bob.inbox.slice(bobBefore).some((m) => m.kind === "part/snapshot"), "no resnapshot for an ordinary update");
const cardId = lastData(ann, boardKey).match(/'TwigKey [:']string \|([^ )]+)\).*?\|Ship/s)?.[1]
  ?? lastData(ann, boardKey).match(/\|id\)\s*\(:val\s*\(%:: 'TwigVal [:']string \|([^ )]+)/)?.[1]
  ?? lastData(ann, boardKey).match(/\(:id \|([^ )]+)\) \(:rank/)?.[1];
assert.ok(cardId, `card id in board patch: ${lastData(ann, boardKey)}`);

kanban(ann, `:card/edit-detail |${boardId} |${cardId} "|Write it down"`);
await bob.waitFor((s) => partition(s, boardKey)?.revision === 3, "detail-rev bump on board");
assert.ok(!lastData(bob, boardKey).includes("Write it down"), "cold description never enters the hot board patch");
send(bob, `%:: 'ClientMessage :query |d1 $ %:: 'Query :card-detail |${boardId} |${cardId}`);
const detail = await bob.waitFor((s) => s.replies.get("d1"), "card detail reply");
assert.ok(detail.includes("Write it down") && detail.includes("(:rev 1)"), "versioned cold detail");

send(ann, "%:: 'ClientMessage :query |h1 $ %:: 'Query :history (%:: 'Option :none) 2");
const history = await ann.waitFor((s) => s.replies.get("h1"), "history reply");
assert.ok(history.includes("edited description") && history.includes("(:history-rev 3)"), "history page newest first");
assert.ok(history.includes(":next-cursor $ %:: 'Option 'some 1") || history.includes(":next-cursor (%:: 'Option 'some 1)"), "older history has a cursor");
send(bob, "%:: 'ClientMessage :query |h2 $ %:: 'Query :history (%:: 'Option :none) 5");
const bobHistory = await bob.waitFor((s) => s.replies.get("h2"), "bob history reply");
assert.ok(bobHistory.includes("(:history-rev 0)"), "history is private to the session user");

dispatch(bob, "$ %:: 'Op :user/log-out");
await bob.waitFor((s) => s.partitions.size === 0, "logout drops every partition");
send(bob, "%:: 'ClientMessage :query |h3 $ %:: 'Query :history (%:: 'Option :none) 5");
assert.ok((await bob.waitFor((s) => s.replies.get("h3"), "denied reply")).includes("denied"), "anonymous cold reads are denied");

ann.socket.close();
bob.socket.close();
console.log("kanban e2e: shared board patch, cold detail/history callbacks, private history and logout drop passed");
