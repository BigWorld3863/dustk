import assert from "node:assert/strict";
import {createRequire} from "node:module";
import {before, beforeEach, mock, test} from "node:test";

const require = createRequire(import.meta.url);
const adminApp = require("firebase-admin/app");
const adminFirestore = require("firebase-admin/firestore");
const logger = require("firebase-functions/logger");

const airQuality = "airQualityLatest";
const ingestStatus = "ingestStatus/airQualityLatest";
const slot = "2026-12-02 10:00";
const previousSlot = "2026-12-02 09:00";
const adminToken = "synthetic-admin-token";

let handlers;
let firestore;

before(async () => {
  process.env.AIRKOREA_SERVICE_KEY = "synthetic-service-key";
  process.env.DUSTK_ADMIN_TOKEN = adminToken;
  mock.method(global, "fetch", async () => {
    throw new Error("Set a synthetic AirKorea response before collecting.");
  });
  mock.method(adminApp, "initializeApp", () => () => undefined, {getter: true});
  mock.method(adminFirestore, "getFirestore", () => ({
    collection: (name) => firestore.client.collection(name),
    batch: () => firestore.client.batch(),
  }));
  handlers = await import("../lib/index.js");
});

beforeEach((t) => {
  firestore = memoryFirestore(t);
  t.mock.timers.enable({apis: ["Date"], now: timeAtMinute(16)});
  t.mock.method(adminFirestore.FieldValue, "serverTimestamp", () => Date.now());
  t.mock.method(logger, "info", () => undefined);
});

function timeAtMinute(minute) {
  return Date.UTC(2026, 11, 2, 1, minute);
}

function item(stationCode, fields = {}) {
  return {
    stationCode,
    dataTime: slot,
    pm10Value: "21",
    pm25Value: "11",
    ...fields,
  };
}

function freshItems(count) {
  return Array.from({length: count}, (_, index) => item(`fresh-${index}`));
}

function airKoreaResponse(t, items, totalCount = items.length) {
  return t.mock.method(global, "fetch", async () => Response.json({
    response: {header: {resultCode: "00"}, body: {items, totalCount}},
  }));
}

function mergeFields(existing, fields) {
  const result = {...existing};
  for (const [key, value] of Object.entries(fields)) {
    result[key] = value !== null && typeof value === "object" &&
      !Array.isArray(value) ? mergeFields(result[key], value) : value;
  }
  return result;
}

function memoryFirestore(t) {
  const documents = new Map();
  const readCollection = t.mock.fn(async (name) => ({
    docs: [...documents].filter(([path]) => path.startsWith(`${name}/`))
      .map(([path, data]) => ({
        id: path.slice(name.length + 1),
        data: () => data,
      })),
  }));
  const readDocument = t.mock.fn(async (path) => ({
    data: () => documents.get(path),
  }));
  const merge = (path, fields, options) => {
    assert.deepEqual(options, {merge: true});
    documents.set(path, mergeFields(documents.get(path), fields));
  };
  const setDocument = t.mock.fn(async (path, data, options) => {
    merge(path, data, options);
  });
  const commit = t.mock.fn(async (writes) => {
    for (const {path, data, options} of writes) merge(path, data, options);
  });

  const client = {
    collection: (name) => ({
      get: () => readCollection(name),
      doc: (id) => {
        const path = `${name}/${id}`;
        return {
          path,
          get: () => readDocument(path),
          set: (data, options) => setDocument(path, data, options),
        };
      },
    }),
    batch: () => {
      const writes = [];
      return {
        set(ref, data, options) {
          writes.push({path: ref.path, data, options});
        },
        commit: () => commit(writes),
      };
    },
  };
  return {client, documents, readCollection, readDocument, setDocument, commit};
}

function reading(stationCode) {
  return firestore.documents.get(`${airQuality}/${stationCode}`);
}

function seedReading(stationCode, dataTime = previousSlot) {
  const data = {
    stationCode, dataTime,
    pollutants: {
      pm10: {value: 17, status: "ok"},
      pm25: {value: 8, status: "ok"},
      co: {value: 0.7, status: "ok"},
    },
  };
  firestore.documents.set(`${airQuality}/${stationCode}`, data);
  return data;
}

function status() {
  return firestore.documents.get(ingestStatus);
}

async function httpRefresh(handler = handlers.refreshAirQualityNow) {
  const result = {};
  const response = {
    status(code) {
      result.status = code;
      return response;
    },
    json(body) {
      result.body = body;
      result.status = 200;
    },
    send(body) {
      result.body = body;
    },
  };
  await handler({
    headers: {"x-dustk-admin-token": adminToken},
    get: (header) => {
      assert.equal(header, "x-dustk-admin-token");
      return adminToken;
    },
  }, response);
  assert.equal(result.status, 200, JSON.stringify(result));
  return result.body;
}

async function scheduledRefresh(t, minute) {
  t.mock.timers.setTime(timeAtMinute(minute));
  await handlers.refreshAirQualityHourly.run();
  return logger.info.mock.calls.at(-1).arguments[1];
}

test("manual collection normalizes and writes a measurement", async (t) => {
  const fetch = airKoreaResponse(t, [
    item(" example ", {stationName: " Test station ", pm10Value: "0",
      pm10Value24: "18", pm10Grade: "1", pm10Grade1h: "2", khaiValue: "38"}),
    item(" "),
  ], 1);

  assert.deepEqual(await httpRefresh(), {
    collection: airQuality, expectedDataTime: slot, totalCount: 1,
    validItemCount: 1, freshLikeCount: 1, freshRatio: 1, completed: true,
    finalized: true, writtenCount: 1,
  });
  const request = fetch.mock.calls[0].arguments[0];
  assert.match(request.pathname, /\/getCtprvnRltmMesureDnsty$/);
  assert.equal(request.searchParams.get("sidoName"), "전국");
  assert.equal(request.searchParams.get("ver"), "1.4");
  assert.equal(fetch.mock.callCount(), 1);

  const written = reading("example");
  assert.equal(written.stationName, "Test station");
  assert.equal(written.dataTime, slot);
  assert.deepEqual(written.khai, {value: 38, grade: null});
  assert.deepEqual(written.pollutants.pm10, {
    value: 0, value24: 18, grade: 1, grade1h: 2, flag: null, status: "ok",
  });
  assert.equal(written.pollutants.pm25.value, 11);
  assert.equal(written.confirmedAt, null);
  assert.equal(written.updatedAt, timeAtMinute(16));
  assert.equal(status().status, "completed");
  assert.equal(status().completedDataTime, slot);
});

test("79% waits at :16 and :18, then finalizes at :20", async (t) => {
  const old = seedReading("late");
  const absent = seedReading("absent");
  airKoreaResponse(t, [
    ...freshItems(79), item("late", {dataTime: previousSlot}),
  ], 100);

  const first = await scheduledRefresh(t, 16);
  assert.equal(first.freshRatio, 0.79);
  assert.equal(first.writtenCount, 79);
  assert.equal(first.finalized, false);
  assert.equal(status().status, "retry_pending");
  assert.equal(status().completedDataTime, null);
  assert.deepEqual(reading("late"), old);
  assert.deepEqual(reading("absent"), absent);

  const retry = await scheduledRefresh(t, 18);
  assert.equal(retry.writtenCount, 0);
  assert.equal(retry.finalized, false);
  assert.equal(status().status, "retry_pending");
  assert.equal(firestore.commit.mock.callCount(), 1);

  const final = await scheduledRefresh(t, 20);
  assert.equal(final.writtenCount, 2);
  assert.equal(final.completed, false);
  assert.equal(final.finalized, true);
  assert.equal(status().status, "partial_finalized");
  assert.equal(status().completedDataTime, null);
  assert.equal(reading("late").pollutants.pm10.status, "stale");
  assert.equal(reading("late").pollutants.pm10.value, null);
  assert.equal(reading("absent").pollutants.pm25.status, "missing");
  assert.equal(reading("absent").pollutants.pm25.flag, "DATA_MISSING");
  assert.deepEqual(reading("absent").pollutants.co, absent.pollutants.co);
  assert.equal(reading("absent").confirmedAt, timeAtMinute(20));

  const replay = await scheduledRefresh(t, 20);
  assert.equal(replay.writtenCount, 0);
  assert.equal(firestore.commit.mock.callCount(), 2);
});

test("80% completes early, counting an old observation with a PM flag",
  async (t) => {
    const fetch = airKoreaResponse(t, [
      ...freshItems(79),
      item("flagged", {dataTime: previousSlot, pm10Flag: "점검및교정"}),
    ], 100);

    const result = await scheduledRefresh(t, 16);
    assert.equal(result.freshRatio, 0.8);
    assert.equal(result.completed, true);
    assert.equal(result.finalized, true);
    assert.equal(status().status, "completed");
    assert.equal(status().completedDataTime, slot);
    assert.equal(reading("flagged").pollutants.pm10.status, "maintenance");
    assert.equal(reading("flagged").pollutants.pm10.value, null);
    assert.equal(reading("flagged").pollutants.pm25.status, "stale");
    assert.equal(reading("flagged").confirmedAt, timeAtMinute(16));

    for (const minute of [18, 20]) {
      assert.deepEqual(await scheduledRefresh(t, minute), {
        collection: airQuality, expectedDataTime: slot, skipped: true,
        reason: "slot_already_completed",
      });
    }
    assert.equal(fetch.mock.callCount(), 1);
    assert.equal(firestore.readCollection.mock.callCount(), 1);
    assert.equal(firestore.setDocument.mock.callCount(), 1);
  });

test("duplicate station rows contribute to the ratio and the last row wins",
  async (t) => {
    airKoreaResponse(t, [
      item("duplicate", {pm10Value: "10"}),
      item(" duplicate ", {pm10Value: "42"}),
      ...freshItems(2),
      item("late", {dataTime: previousSlot}),
    ], 4);

    const result = await scheduledRefresh(t, 16);
    assert.equal(result.validItemCount, 5);
    assert.equal(result.freshLikeCount, 4);
    assert.equal(result.freshRatio, 0.8);
    assert.equal(result.writtenCount, 4);
    assert.equal(reading("duplicate").pollutants.pm10.value, 42);
    assert.equal(status().status, "completed");
  });

test("existing documents set the target when they outnumber the API count",
  async (t) => {
    for (let i = 0; i < 5; i++) seedReading(`existing-${i}`);
    airKoreaResponse(t, [item("new")]);

    const result = await scheduledRefresh(t, 16);
    assert.equal(result.freshRatio, 0.2);
    assert.equal(result.writtenCount, 1);
    assert.equal(status().status, "retry_pending");
  });

test("a sub-threshold manual run clears completion and the schedule retries",
  async (t) => {
    const fetch = airKoreaResponse(t, freshItems(4), 5);
    await scheduledRefresh(t, 16);
    assert.equal(status().completedDataTime, slot);
    fetch.mock.mockImplementation(async () => Response.json({
      response: {body: {items: [item("fresh-0")], totalCount: 5}},
    }));
    t.mock.timers.setTime(timeAtMinute(18));

    const manual = await httpRefresh();
    assert.equal(manual.completed, false);
    assert.equal(manual.finalized, true);
    assert.equal(status().status, "retry_pending");
    assert.equal(status().finalAttempt, true);
    assert.equal(status().completedDataTime, null);
    assert.equal(reading("fresh-1").pollutants.pm10.status, "missing");

    const scheduled = await scheduledRefresh(t, 20);
    assert.equal(scheduled.finalized, true);
    assert.equal(status().status, "partial_finalized");
    assert.equal(fetch.mock.callCount(), 3);
  });

test("a completed prior slot does not skip the next slot", async (t) => {
  firestore.documents.set(ingestStatus, {
    status: "completed", completedDataTime: previousSlot,
  });
  const fetch = airKoreaResponse(t, [item("new")]);

  const beforeRefresh = await scheduledRefresh(t, 15);
  assert.equal(beforeRefresh.expectedDataTime, previousSlot);
  assert.equal(beforeRefresh.skipped, true);
  const next = await scheduledRefresh(t, 16);
  assert.equal(next.expectedDataTime, slot);
  assert.equal(next.completed, true);
  assert.equal(fetch.mock.callCount(), 1);
});

for (const operation of ["readDocument", "readCollection"]) {
  test(`a ${operation} failure propagates without recording an ingest result`,
    async (t) => {
      const failure = new Error("Firestore read failed");
      firestore[operation].mock.mockImplementation(async () => {
        throw failure;
      });
      const fetch = airKoreaResponse(t, [item("unused")]);

      await assert.rejects(
        scheduledRefresh(t, 20), (error) => error === failure
      );
      assert.equal(fetch.mock.callCount(), 0);
      assert.equal(firestore.setDocument.mock.callCount(), 0);
      assert.equal(firestore.commit.mock.callCount(), 0);
    });
}

test("an AirKorea error retries early and marks only outdated data at :20",
  async (t) => {
    const old = seedReading("old");
    const current = seedReading("current", slot);
    t.mock.method(global, "fetch", async () =>
      new Response(null, {status: 503}));

    await assert.rejects(scheduledRefresh(t, 18), {
      message: "AirKorea request failed: 503",
    });
    assert.equal(status().status, "retry_pending");
    assert.equal(status().finalAttempt, false);
    assert.deepEqual(reading("old"), old);

    const final = await scheduledRefresh(t, 20);
    assert.equal(final.failed, true);
    assert.equal(final.staleWrittenCount, 1);
    assert.equal(status().status, "failed_stale_marked");
    assert.equal(status().errorMessage, "AirKorea request failed: 503");
    assert.equal(reading("old").pollutants.pm10.status, "stale");
    assert.equal(reading("old").pollutants.pm10.flag, "DATA_STALE");
    assert.deepEqual(reading("old").pollutants.co, old.pollutants.co);
    assert.deepEqual(reading("current"), current);
  });

test("a failed second batch leaves the first committed for the next retry",
  async (t) => {
    airKoreaResponse(t, freshItems(451));
    const failure = new Error("second batch failed");
    const {commit} = firestore;
    commit.mock.mockImplementationOnce(async () => {
      throw failure;
    }, 1);

    await assert.rejects(scheduledRefresh(t, 16), (error) => error === failure);
    assert.deepEqual(
      commit.mock.calls.map(({arguments: [writes]}) => writes.length),
      [450, 1]
    );
    assert.equal(reading("fresh-449").pollutants.pm10.value, 21);
    assert.equal(reading("fresh-450"), undefined);
    assert.equal(status().status, "retry_pending");

    const retry = await scheduledRefresh(t, 18);
    assert.equal(retry.writtenCount, 1);
    assert.equal(reading("fresh-450").pollutants.pm10.value, 21);
    assert.equal(status().status, "completed");
  });

test("a status write failure preserves already committed observations",
  async (t) => {
    airKoreaResponse(t, [item("new")]);
    const failure = new Error("status write failed");
    firestore.setDocument.mock.mockImplementationOnce(async () => {
      throw failure;
    });

    await assert.rejects(scheduledRefresh(t, 16), (error) => error === failure);
    assert.equal(reading("new").pollutants.pm10.value, 21);
    assert.equal(status().status, "retry_pending");
    assert.equal(status().errorMessage, failure.message);
  });

test("final status write failure uses the original read snapshot",
  async (t) => {
    seedReading("old");
    airKoreaResponse(t, [item("old", {coValue: "0.5"}), item("new")]);
    firestore.setDocument.mock.mockImplementationOnce(async () => {
      throw new Error("status write failed");
    });

    const result = await scheduledRefresh(t, 20);
    assert.equal(result.failed, true);
    assert.equal(result.staleWrittenCount, 1);
    assert.equal(status().status, "failed_stale_marked");
    assert.equal(reading("old").dataTime, previousSlot);
    assert.equal(reading("old").pollutants.pm10.status, "stale");
    assert.equal(reading("old").pollutants.co.value, 0.5);
    assert.equal(reading("new").dataTime, slot);
    assert.equal(reading("new").pollutants.pm10.status, "ok");
  });

test("a failure while saving the error status is propagated", async (t) => {
  airKoreaResponse(t, []);
  const failure = new Error("error status write failed");
  firestore.setDocument.mock.mockImplementationOnce(async () => {
    throw failure;
  });

  await assert.rejects(scheduledRefresh(t, 16), (error) => error === failure);
  assert.equal(status(), undefined);
});

test("manual station collection updates the returned station", async (t) => {
  const old = {stationName: "Unlisted station"};
  firestore.documents.set("stations/unlisted", old);
  const fetch = airKoreaResponse(t, [
    {stationCode: " station ", stationName: " Test station ",
      dmX: "127.2", dmY: "37.5", item: "PM10, PM2.5", year: "2020"},
    {stationCode: " "},
  ]);

  assert.deepEqual(await httpRefresh(handlers.refreshStationsNow), {
    collection: "stations", totalCount: 2, writtenCount: 1,
  });
  const request = fetch.mock.calls[0].arguments[0];
  assert.match(request.pathname, /\/getMsrstnList$/);
  assert.deepEqual(firestore.documents.get("stations/station").location, {
    latitude: 37.5, longitude: 127.2,
  });
  assert.deepEqual(firestore.documents.get("stations/station").measuredItems,
    ["PM10", "PM2.5"]);
  assert.deepEqual(firestore.documents.get("stations/unlisted"), old);
});
