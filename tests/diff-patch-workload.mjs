import assert from "node:assert/strict";
import crypto from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import process from "node:process";
import { performance } from "node:perf_hooks";

import * as calcit from "../js-out/calcit.core.mjs";
import {
  TwigChange,
  TwigKey,
  TwigVal,
  diff_twig_val,
  try_patch_twig_val,
  format_patch_frame,
  parse_patch_frame,
} from "../js-out/recollect.edn-diff.mjs";
import {
  apply_domain_op,
  make_workload_input,
  project_state,
  workload_store__GT_twig_val,
} from "../js-out/app.workload.diff-patch.mjs";
import { allocationUnavailable, listValues, stats } from "./workload-shared.mjs";

const args = new Map();
for (let index = 2; index < process.argv.length; index += 2) {
  args.set(process.argv[index], process.argv[index + 1] ?? true);
}

const mode = args.get("--mode") ?? "smoke";
assert.ok(mode === "smoke" || mode === "full", `unknown mode: ${mode}`);
const seed = Number(args.get("--seed") ?? 794);
const repetitions = Number(args.get("--repetitions") ?? (mode === "full" ? 30 : 2));
const warmups = Number(args.get("--warmups") ?? (mode === "full" ? 5 : 1));
const sizes = mode === "full" ? [1_000, 10_000] : [100];
const sha256 = (value) => crypto.createHash("sha256").update(value).digest("hex");
const elapsed = (started) => (performance.now() - started) * 1_000;
const equal = (left, right) => calcit._$n__$e_(left, right);

function field(struct, name) {
  if (struct && typeof struct === "object" && !Array.isArray(struct.fields)) {
    if (name in struct) return struct[name];
  }
  const index = struct.fields.findIndex((item) => item.value === name);
  assert.notEqual(index, -1, `missing struct field: ${name}`);
  return struct.values[index];
}

function enumTag(value) {
  return typeof value?.tag === "string" ? value.tag : value?.tag?.value;
}

function enumField(value, i = 0) {
  return Array.isArray(value?.fields) ? value.fields[i] : value?.extra?.[i];
}

function timeStage(samples, name, action) {
  const started = performance.now();
  const value = action();
  samples[name].push(elapsed(started));
  return value;
}

function assertConverged(actual, expected, context) {
  assert.ok(equal(actual, expected), `${context}: patched and fresh stores diverged`);
}

function runSequence(size, measured, captureEvidence = false) {
  const samples = Object.fromEntries(
    ["updater", "projection", "dataDiff", "encode", "decode", "apply"].map((name) => [
      name,
      [],
    ]),
  );
  const input = make_workload_input(size, seed);
  const operations = listValues(field(input, "ops"));
  let state = field(input, "base");
  let clientTwig = workload_store__GT_twig_val(project_state(state));
  const cases = [];

  for (const operation of operations) {
    const caseName = enumTag(operation);
    const nextState = timeStage(samples, "updater", () => apply_domain_op(state, operation));
    const freshStore = timeStage(samples, "projection", () => project_state(nextState));
    const freshTwig = workload_store__GT_twig_val(freshStore);
    const changes = timeStage(samples, "dataDiff", () => diff_twig_val(clientTwig, freshTwig));
    const encoded = timeStage(samples, "encode", () => format_patch_frame(changes));
    const decoded = timeStage(samples, "decode", () => {
      const parsed = parse_patch_frame(encoded);
      assert.equal(enumTag(parsed), "ok", `${caseName}: patch frame parse failed`);
      return enumField(parsed, 0);
    });
    const patchedTwig = timeStage(samples, "apply", () => {
      const result = try_patch_twig_val(clientTwig, decoded);
      assert.equal(enumTag(result), "ok", `${caseName}: validated patch rejected`);
      return enumField(result, 0);
    });
    assertConverged(patchedTwig, freshTwig, caseName);
    const opCount = listValues(changes).length;
    if (caseName === "noop") {
      assert.equal(opCount, 0, "no-op must emit no data patch");
      assert.strictEqual(patchedTwig, clientTwig, "no-op must preserve the client baseline");
    }
    cases.push({
      name: caseName,
      projectedRows: listValues(field(freshStore, "rows")).length,
      patchOperations: opCount,
      encodedBytes: Buffer.byteLength(encoded),
      snapshotBytes: captureEvidence
        ? Buffer.byteLength(calcit.format_cirru_edn(freshStore))
        : null,
      visitedNodes: opCount,
      emittedOperations: opCount,
    });
    state = nextState;
    clientTwig = patchedTwig;
  }

  if (!measured) return { input, operations, finalStore: clientTwig };
  return { input, operations, finalStore: clientTwig, samples, cases };
}

function makeEnvelopes(size) {
  const input = make_workload_input(size, seed);
  const operations = listValues(field(input, "ops"));
  let state = field(input, "base");
  let twig = workload_store__GT_twig_val(project_state(state));
  let revision = 0;
  const envelopes = [];
  for (const operation of operations) {
    const nextState = apply_domain_op(state, operation);
    const nextTwig = workload_store__GT_twig_val(project_state(nextState));
    envelopes.push({
      baseRevision: revision,
      revision: revision + 1,
      changes: diff_twig_val(twig, nextTwig),
      expected: nextTwig,
    });
    state = nextState;
    twig = nextTwig;
    revision += 1;
  }
  return { initialStore: workload_store__GT_twig_val(project_state(field(input, "base"))), envelopes, finalStore: twig };
}

function applyEnvelope(client, envelope) {
  const oldStore = client.store;
  if (
    envelope === null ||
    typeof envelope !== "object" ||
    envelope.baseRevision !== client.revision ||
    envelope.revision !== client.revision + 1 ||
    envelope.changes == null
  ) {
    return { accepted: false, client };
  }
  const result = try_patch_twig_val(client.store, envelope.changes);
  if (enumTag(result) !== "ok") return { accepted: false, client };
  const next = { revision: envelope.revision, store: enumField(result, 0) };
  assert.strictEqual(client.store, oldStore, "patch attempt mutated the old baseline");
  return { accepted: true, client: next };
}

function acknowledge(server, revision) {
  if (server.pending === null || revision !== server.pending.revision) {
    return { accepted: false, server };
  }
  return {
    accepted: true,
    server: {
      acknowledgedRevision: revision,
      baseline: server.pending.expected,
      pending: null,
    },
  };
}

function verifyProtocolFailures(size) {
  const { initialStore, envelopes, finalStore } = makeEnvelopes(size);
  let client = { revision: 0, store: initialStore };

  const future = applyEnvelope(client, envelopes[1]);
  assert.equal(future.accepted, false, "out-of-order patch must be rejected");
  assert.strictEqual(future.client, client, "out-of-order rejection must preserve baseline");

  const wrongRevision = applyEnvelope(client, { ...envelopes[0], baseRevision: 99 });
  assert.equal(wrongRevision.accepted, false, "wrong revision must be rejected");
  assert.strictEqual(wrongRevision.client, client, "wrong revision must preserve baseline");

  const invalidChanges = calcit.arrayToList([
    { __enum: TwigChange.name, tag: "update", fields: [{ __enum: TwigKey.name, tag: "tag", fields: ["missing"] }, { __enum: TwigChange.name, tag: "replace", fields: [{ __enum: TwigVal.name, tag: "number", fields: [3] }] }] },
  ]);
  const invalid = applyEnvelope(client, { ...envelopes[0], changes: invalidChanges });
  assert.equal(invalid.accepted, false, "invalid payload must be rejected");
  assert.strictEqual(invalid.client, client, "invalid payload must preserve baseline");
  assert.strictEqual(invalid.client.store, initialStore, "invalid patch must preserve client store");

  for (const envelope of envelopes) client = applyEnvelope(client, envelope).client;
  assertConverged(client.store, finalStore, "slow-client recovery");

  const duplicatePatch = applyEnvelope(client, envelopes.at(-1));
  assert.equal(duplicatePatch.accepted, false, "duplicate patch must be rejected");
  assert.strictEqual(duplicatePatch.client, client, "duplicate patch must preserve baseline");

  const pendingServer = {
    acknowledgedRevision: 0,
    baseline: initialStore,
    pending: envelopes[0],
  };
  const outOfOrderAck = acknowledge(pendingServer, envelopes[1].revision);
  assert.equal(outOfOrderAck.accepted, false, "out-of-order acknowledgement must be rejected");
  assert.strictEqual(outOfOrderAck.server, pendingServer, "rejected ack must preserve baseline");
  const acceptedAck = acknowledge(pendingServer, envelopes[0].revision);
  assert.equal(acceptedAck.accepted, true, "matching acknowledgement must advance baseline");
  assert.strictEqual(acceptedAck.server.baseline, envelopes[0].expected);
  const duplicateAck = acknowledge(acceptedAck.server, envelopes[0].revision);
  assert.equal(duplicateAck.accepted, false, "duplicate acknowledgement must be rejected");
  assert.strictEqual(duplicateAck.server, acceptedAck.server, "duplicate ack must preserve baseline");

  const foreign = make_workload_input(size, seed + 99);
  const foreignStore = workload_store__GT_twig_val(project_state(field(foreign, "base")));
  const corruptResult = try_patch_twig_val(foreignStore, envelopes[1].changes);
  assert.equal(enumTag(corruptResult), "ok", "corrupt baseline probe should produce a comparable store");
  const corruptCandidate = enumField(corruptResult, 0);
  assert.throws(
    () => assertConverged(corruptCandidate, envelopes[1].expected, "corrupt patch oracle"),
    /diverged/,
    "the convergence oracle must fail for a corrupt baseline",
  );

  return {
    slowClientQueuedPatches: envelopes.length,
    outOfOrderPatchRejected: true,
    duplicatePatchRejected: true,
    outOfOrderAckRejected: true,
    duplicateAckRejected: true,
    wrongRevisionRejected: true,
    invalidPayloadRejected: true,
    recoveryConverged: true,
    corruptPatchOracleFailed: true,
  };
}

const results = [];
const workByStage = (cases, measuredRepetitions) => {
  const perSequence = {
    updater: { unit: "domain-operations", count: cases.length },
    projection: {
      unit: "projected-rows",
      count: cases.reduce((sum, item) => sum + item.projectedRows, 0),
    },
    dataDiff: {
      unit: "visited-nodes",
      count: cases.reduce((sum, item) => sum + item.visitedNodes, 0),
      emittedOperationConstructions: cases.reduce(
        (sum, item) => sum + item.emittedOperations,
        0,
      ),
    },
    encode: {
      unit: "encoded-bytes",
      count: cases.reduce((sum, item) => sum + item.encodedBytes, 0),
    },
    decode: {
      unit: "decoded-change-operations",
      count: cases.reduce((sum, item) => sum + item.patchOperations, 0),
    },
    apply: {
      unit: "applied-change-operations",
      count: cases.reduce((sum, item) => sum + item.patchOperations, 0),
    },
  };
  return Object.fromEntries(
    Object.entries(perSequence).map(([name, work]) => [
      name,
      { ...work, measuredTotal: work.count * measuredRepetitions },
    ]),
  );
};

for (const size of sizes) {
  for (let index = 0; index < warmups; index += 1) runSequence(size, false);
  const accumulated = Object.fromEntries(
    ["updater", "projection", "dataDiff", "encode", "decode", "apply"].map((name) => [
      name,
      [],
    ]),
  );
  let last;
  for (let index = 0; index < repetitions; index += 1) {
    last = runSequence(size, true, index === repetitions - 1);
    for (const name of Object.keys(accumulated)) accumulated[name].push(...last.samples[name]);
  }
  const stageWork = workByStage(last.cases, repetitions);
  results.push({
    entityCount: size,
    seed,
    operationCount: last.operations.length,
    inputHash: sha256(last.input.toString()),
    cases: last.cases,
    stages: Object.fromEntries(
      Object.entries(accumulated).map(([name, samples]) => [
        name,
        {
          ...stats(samples),
          work: stageWork[name],
          throughputPerSecond:
            stageWork[name].measuredTotal /
            (samples.reduce((sum, value) => sum + value, 0) / 1_000_000),
          allocation: allocationUnavailable,
        },
      ]),
    ),
    allocations: allocationUnavailable,
    protocol: verifyProtocolFailures(size),
  });
}

const dependencyFiles = ["calcit.cirru", "deps.cirru", "package.json"];
const report = {
  schemaVersion: 2,
  mode,
  environment: {
    platform: process.platform,
    release: os.release(),
    architecture: process.arch,
    node: process.version,
    calcitRuntime: calcit.calcit_version,
    cpu: os.cpus()[0]?.model ?? "unknown",
    dependencyArtifactHash: sha256(
      dependencyFiles.map((path) => fs.readFileSync(path)).reduce((all, part) => Buffer.concat([all, part])),
    ),
  },
  command: `yarn workload:${mode === "full" ? "benchmark" : "smoke"}`,
  warmups,
  repetitions,
  diffBudget: { maxVisited: 50_000, maxEmitted: 80_000 },
  memory: process.memoryUsage(),
  results,
  rawHashScope: "full report excluding rawHash; includes environment and timing",
};
report.rawHash = sha256(JSON.stringify(report));
const output = `${JSON.stringify(report, null, 2)}\n`;
if (args.has("--out")) fs.writeFileSync(args.get("--out"), output);
process.stdout.write(output);
