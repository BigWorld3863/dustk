import {initializeApp} from "firebase-admin/app";
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {setGlobalOptions} from "firebase-functions";
import {onRequest} from "firebase-functions/https";
import * as logger from "firebase-functions/logger";
import {defineSecret} from "firebase-functions/params";
import {onSchedule} from "firebase-functions/scheduler";

setGlobalOptions({maxInstances: 10});

if (process.env.FUNCTIONS_EMULATOR === "true" &&
    !process.env.FIRESTORE_EMULATOR_HOST) {
  throw new Error("Start both Functions and Firestore emulators together.");
}

initializeApp();

const db = getFirestore();

const airKoreaServiceKey = defineSecret("AIRKOREA_SERVICE_KEY");
const dustkAdminToken = defineSecret("DUSTK_ADMIN_TOKEN");

const AIR_QUALITY_COLLECTION = "airQualityLatest";
const STATIONS_COLLECTION = "stations";
const INGEST_STATUS_COLLECTION = "ingestStatus";
const AIR_QUALITY_INGEST_DOC = "airQualityLatest";
const FUNCTIONS_REGION = "asia-northeast3";
const AIR_QUALITY_REFRESH_MINUTE = 16;
const AIR_QUALITY_FRESH_RATIO_THRESHOLD = 0.8;

const REALTIME_ENDPOINT =
  "https://apis.data.go.kr/B552584/ArpltnInforInqireSvc/" +
  "getCtprvnRltmMesureDnsty";
const STATIONS_ENDPOINT =
  "https://apis.data.go.kr/B552584/MsrstnInfoInqireSvc/" +
  "getMsrstnList";

type MaybeString = string | null | undefined;

interface AirKoreaResponse<T> {
  response?: {
    header?: {
      resultCode?: string;
      resultMsg?: string;
    };
    body?: {
      totalCount?: number;
      items?: T[];
    };
  };
}

interface RealtimeAirItem {
  stationCode?: MaybeString;
  stationName?: MaybeString;
  sidoName?: MaybeString;
  mangName?: MaybeString;
  dataTime?: MaybeString;
  khaiValue?: MaybeString;
  khaiGrade?: MaybeString;
  pm10Value?: MaybeString;
  pm10Value24?: MaybeString;
  pm10Grade?: MaybeString;
  pm10Grade1h?: MaybeString;
  pm10Flag?: MaybeString;
  pm25Value?: MaybeString;
  pm25Value24?: MaybeString;
  pm25Grade?: MaybeString;
  pm25Grade1h?: MaybeString;
  pm25Flag?: MaybeString;
  so2Value?: MaybeString;
  so2Grade?: MaybeString;
  so2Flag?: MaybeString;
  coValue?: MaybeString;
  coGrade?: MaybeString;
  coFlag?: MaybeString;
  o3Value?: MaybeString;
  o3Grade?: MaybeString;
  o3Flag?: MaybeString;
  no2Value?: MaybeString;
  no2Grade?: MaybeString;
  no2Flag?: MaybeString;
}

interface StationItem {
  stationCode?: MaybeString;
  stationName?: MaybeString;
  addr?: MaybeString;
  dmX?: MaybeString;
  dmY?: MaybeString;
  mangName?: MaybeString;
  item?: MaybeString;
  year?: MaybeString;
}

interface PollutantReading {
  value: number | null;
  value24: number | null;
  grade: number | null;
  grade1h: number | null;
  flag: string | null;
  status: MeasurementStatus;
}

type MeasurementStatus =
  | "ok"
  | "maintenance"
  | "device_check"
  | "invalid"
  | "network_error"
  | "stale"
  | "missing"
  | "unknown";

interface AirQualityWrite {
  ref: FirebaseFirestore.DocumentReference;
  data: FirebaseFirestore.DocumentData;
}

interface AirQualityRefreshOptions {
  scheduled: boolean;
  now?: Date;
}

export const refreshAirQualityHourly = onSchedule(
  {
    region: FUNCTIONS_REGION,
    schedule: "16,18,20 * * * *",
    timeZone: "Asia/Seoul",
    secrets: [airKoreaServiceKey],
  },
  async () => {
    const result = await refreshAirQuality({scheduled: true});
    logger.info("Air quality refresh completed.", result);
  }
);

export const refreshStationsDaily = onSchedule(
  {
    region: FUNCTIONS_REGION,
    schedule: "0 3 * * *",
    timeZone: "Asia/Seoul",
    secrets: [airKoreaServiceKey],
  },
  async () => {
    const result = await refreshStations();
    logger.info("Station refresh completed.", result);
  }
);

export const refreshAirQualityNow = onRequest(
  {region: FUNCTIONS_REGION, secrets: [airKoreaServiceKey, dustkAdminToken]},
  async (request, response) => {
    if (!isAuthorized(request.get("x-dustk-admin-token"))) {
      response.status(403).send("Forbidden");
      return;
    }

    const result = await refreshAirQuality({scheduled: false});
    response.json(result);
  }
);

export const refreshStationsNow = onRequest(
  {region: FUNCTIONS_REGION, secrets: [airKoreaServiceKey, dustkAdminToken]},
  async (request, response) => {
    if (!isAuthorized(request.get("x-dustk-admin-token"))) {
      response.status(403).send("Forbidden");
      return;
    }

    const result = await refreshStations();
    response.json(result);
  }
);

async function refreshAirQuality(options: AirQualityRefreshOptions) {
  const now = options.now ?? new Date();
  const expectedDataTime = expectedAirQualityDataTime(now);
  const finalAttempt = !options.scheduled || isFinalScheduledAttempt(now);

  if (options.scheduled && await isAirQualitySlotCompleted(expectedDataTime)) {
    return {
      collection: AIR_QUALITY_COLLECTION,
      expectedDataTime,
      skipped: true,
      reason: "slot_already_completed",
    };
  }

  const existingDocs = await readExistingAirQualityDocs();

  try {
    const payload = await fetchAirKorea<RealtimeAirItem>(REALTIME_ENDPOINT, {
      sidoName: "전국",
      pageNo: "1",
      numOfRows: "1000",
      returnType: "json",
      ver: "1.4",
    });

    const items = payload.response?.body?.items ?? [];
    const validItems = items.filter((item) => cleanText(item.stationCode));
    if (validItems.length === 0) {
      throw new Error("AirKorea returned no valid station items.");
    }

    const totalCount = payload.response?.body?.totalCount ?? null;
    const targetCount = Math.max(
      existingDocs.size,
      validItems.length,
      totalCount ?? 0
    );
    const freshLikeCount = validItems.filter((item) =>
      isFreshOrExplicitError(item, expectedDataTime)
    ).length;
    const freshRatio = targetCount === 0 ? 0 : freshLikeCount / targetCount;
    const completed = freshRatio >= AIR_QUALITY_FRESH_RATIO_THRESHOLD;
    const shouldFinalize = finalAttempt || completed;

    const writes = buildAirQualityWrites({
      items: validItems,
      existingDocs,
      expectedDataTime,
      finalAttempt: shouldFinalize,
    });
    await commitInBatches(writes);

    const ingestStatus = completed ?
      "completed" :
      options.scheduled && finalAttempt ?
        "partial_finalized" :
        "retry_pending";

    await writeAirQualityIngestStatus({
      expectedDataTime,
      status: ingestStatus,
      freshRatio,
      totalCount,
      validItemCount: validItems.length,
      writtenCount: writes.length,
      finalAttempt: shouldFinalize,
    });

    return {
      collection: AIR_QUALITY_COLLECTION,
      expectedDataTime,
      totalCount,
      validItemCount: validItems.length,
      freshLikeCount,
      freshRatio,
      completed,
      finalized: shouldFinalize,
      writtenCount: writes.length,
    };
  } catch (error) {
    if (options.scheduled && finalAttempt) {
      const writes = buildOutdatedStatusWrites({
        existingDocs,
        expectedDataTime,
        status: "stale",
        flag: "DATA_STALE",
      });
      await commitInBatches(writes);
      await writeAirQualityIngestStatus({
        expectedDataTime,
        status: "failed_stale_marked",
        freshRatio: 0,
        totalCount: null,
        validItemCount: 0,
        writtenCount: writes.length,
        finalAttempt: true,
        errorMessage: error instanceof Error ? error.message : String(error),
      });

      return {
        collection: AIR_QUALITY_COLLECTION,
        expectedDataTime,
        failed: true,
        finalAttempt: true,
        staleWrittenCount: writes.length,
      };
    }

    await writeAirQualityIngestStatus({
      expectedDataTime,
      status: "retry_pending",
      freshRatio: 0,
      totalCount: null,
      validItemCount: 0,
      writtenCount: 0,
      finalAttempt: false,
      errorMessage: error instanceof Error ? error.message : String(error),
    });
    throw error;
  }
}

async function refreshStations() {
  const payload = await fetchAirKorea<StationItem>(STATIONS_ENDPOINT, {
    pageNo: "1",
    numOfRows: "1000",
    returnType: "json",
    ver: "1.1",
  });

  const items = payload.response?.body?.items ?? [];
  const validItems = items.filter((item) => cleanText(item.stationCode));

  await commitInBatches(
    validItems.map((item) => {
      const stationCode = cleanText(item.stationCode) as string;
      const ref = db.collection(STATIONS_COLLECTION).doc(stationCode);
      const longitude = parseNumber(item.dmX);
      const latitude = parseNumber(item.dmY);

      return {
        ref,
        data: {
          stationCode,
          stationName: cleanText(item.stationName),
          address: cleanText(item.addr),
          location: {
            latitude,
            longitude,
          },
          mangName: cleanText(item.mangName),
          measuredItems: parseMeasuredItems(item.item),
          installedYear: parseGrade(item.year),
          source: {
            provider: "AirKorea",
            endpoint: "getMsrstnList",
            version: "1.1",
          },
          updatedAt: FieldValue.serverTimestamp(),
        },
      };
    })
  );

  return {
    collection: STATIONS_COLLECTION,
    totalCount: payload.response?.body?.totalCount ?? null,
    writtenCount: validItems.length,
  };
}

async function readExistingAirQualityDocs() {
  const snapshot = await db.collection(AIR_QUALITY_COLLECTION).get();
  const docs = new Map<string, FirebaseFirestore.DocumentData>();

  for (const doc of snapshot.docs) {
    docs.set(doc.id, doc.data());
  }

  return docs;
}

function buildAirQualityWrites(input: {
  items: RealtimeAirItem[];
  existingDocs: Map<string, FirebaseFirestore.DocumentData>;
  expectedDataTime: string;
  finalAttempt: boolean;
}): AirQualityWrite[] {
  const itemsByStationCode = uniqueItemsByStationCode(input.items);
  const seenStationCodes = new Set(itemsByStationCode.keys());
  const writes: AirQualityWrite[] = [];

  for (const [stationCode, item] of itemsByStationCode) {
    if (!input.finalAttempt && shouldDeferUntilFinalAttempt(
      item,
      input.expectedDataTime
    )) {
      continue;
    }

    const data = airQualityDocument({
      item,
      expectedDataTime: input.expectedDataTime,
      finalAttempt: input.finalAttempt,
    });
    const existing = input.existingDocs.get(stationCode) ?? null;
    const shouldConfirm = shouldConfirmPmStatus(data);

    if (shouldWriteAirQuality(existing, data, {
      confirmStatus: shouldConfirm,
      expectedDataTime: input.expectedDataTime,
    })) {
      writes.push({
        ref: db.collection(AIR_QUALITY_COLLECTION).doc(stationCode),
        data: withWriteTimestamps(data, shouldConfirm),
      });
    }
  }

  if (!input.finalAttempt) {
    return writes;
  }

  for (const [stationCode, existing] of input.existingDocs) {
    if (seenStationCodes.has(stationCode)) {
      continue;
    }

    const data = statusPatchFromExisting({
      stationCode,
      existing,
      status: "missing",
      flag: "DATA_MISSING",
    });
    if (shouldWriteAirQuality(existing, data, {
      confirmStatus: true,
      expectedDataTime: input.expectedDataTime,
    })) {
      writes.push({
        ref: db.collection(AIR_QUALITY_COLLECTION).doc(stationCode),
        data: withWriteTimestamps(data, true),
      });
    }
  }

  return writes;
}

function uniqueItemsByStationCode(items: RealtimeAirItem[]) {
  const itemsByStationCode = new Map<string, RealtimeAirItem>();

  for (const item of items) {
    const stationCode = cleanText(item.stationCode);
    if (!stationCode) {
      continue;
    }

    itemsByStationCode.set(stationCode, item);
  }

  return itemsByStationCode;
}

function buildExistingStatusWrites(input: {
  existingDocs: Map<string, FirebaseFirestore.DocumentData>;
  expectedDataTime: string;
  status: MeasurementStatus;
  flag: string;
}): AirQualityWrite[] {
  const writes: AirQualityWrite[] = [];

  for (const [stationCode, existing] of input.existingDocs) {
    const data = statusPatchFromExisting({
      stationCode,
      existing,
      status: input.status,
      flag: input.flag,
    });

    if (shouldWriteAirQuality(existing, data, {
      confirmStatus: true,
      expectedDataTime: input.expectedDataTime,
    })) {
      writes.push({
        ref: db.collection(AIR_QUALITY_COLLECTION).doc(stationCode),
        data: withWriteTimestamps(data, true),
      });
    }
  }

  return writes;
}

function buildOutdatedStatusWrites(input: {
  existingDocs: Map<string, FirebaseFirestore.DocumentData>;
  expectedDataTime: string;
  status: MeasurementStatus;
  flag: string;
}): AirQualityWrite[] {
  const outdatedDocs = new Map<string, FirebaseFirestore.DocumentData>();

  for (const [stationCode, existing] of input.existingDocs) {
    if (isFreshDataTime(cleanText(existing.dataTime), input.expectedDataTime)) {
      continue;
    }

    outdatedDocs.set(stationCode, existing);
  }

  return buildExistingStatusWrites({
    existingDocs: outdatedDocs,
    expectedDataTime: input.expectedDataTime,
    status: input.status,
    flag: input.flag,
  });
}

function shouldDeferUntilFinalAttempt(
  item: RealtimeAirItem,
  expectedDataTime: string
): boolean {
  return !hasExplicitPmFlag(item) &&
    !isFreshDataTime(cleanText(item.dataTime), expectedDataTime);
}

function airQualityDocument(input: {
  item: RealtimeAirItem;
  expectedDataTime: string;
  finalAttempt: boolean;
}): FirebaseFirestore.DocumentData {
  const item = input.item;
  const dataTime = cleanText(item.dataTime);
  const stale = input.finalAttempt &&
    !isFreshDataTime(dataTime, input.expectedDataTime);
  const missingDataTime = !dataTime;
  const stationCode = cleanText(item.stationCode) as string;

  return {
    stationCode,
    stationName: cleanText(item.stationName),
    sidoName: cleanText(item.sidoName),
    mangName: cleanText(item.mangName),
    dataTime,
    khai: {
      value: parseNumber(item.khaiValue),
      grade: parseGrade(item.khaiGrade),
    },
    pollutants: {
      pm10: pollutant({
        value: item.pm10Value,
        value24: item.pm10Value24,
        grade: item.pm10Grade,
        grade1h: item.pm10Grade1h,
        flag: item.pm10Flag,
        stale,
        missingDataTime,
      }),
      pm25: pollutant({
        value: item.pm25Value,
        value24: item.pm25Value24,
        grade: item.pm25Grade,
        grade1h: item.pm25Grade1h,
        flag: item.pm25Flag,
        stale,
        missingDataTime,
      }),
      so2: pollutant({
        value: item.so2Value,
        grade: item.so2Grade,
        flag: item.so2Flag,
        stale,
        missingDataTime,
      }),
      co: pollutant({
        value: item.coValue,
        grade: item.coGrade,
        flag: item.coFlag,
        stale,
        missingDataTime,
      }),
      o3: pollutant({
        value: item.o3Value,
        grade: item.o3Grade,
        flag: item.o3Flag,
        stale,
        missingDataTime,
      }),
      no2: pollutant({
        value: item.no2Value,
        grade: item.no2Grade,
        flag: item.no2Flag,
        stale,
        missingDataTime,
      }),
    },
    source: {
      provider: "AirKorea",
      endpoint: "getCtprvnRltmMesureDnsty",
      version: "1.4",
    },
  };
}

function statusPatchFromExisting(input: {
  stationCode: string;
  existing: FirebaseFirestore.DocumentData;
  status: MeasurementStatus;
  flag: string;
}): FirebaseFirestore.DocumentData {
  return {
    stationCode: input.stationCode,
    stationName: cleanText(input.existing.stationName),
    sidoName: cleanText(input.existing.sidoName),
    mangName: cleanText(input.existing.mangName),
    dataTime: cleanText(input.existing.dataTime),
    pollutants: {
      pm10: statusOnlyPollutant(input.status, input.flag),
      pm25: statusOnlyPollutant(input.status, input.flag),
    },
    source: {
      provider: "AirKorea",
      endpoint: "getCtprvnRltmMesureDnsty",
      version: "1.4",
    },
  };
}

function statusOnlyPollutant(
  status: MeasurementStatus,
  flag: string
): PollutantReading {
  return {
    value: null,
    value24: null,
    grade: null,
    grade1h: null,
    flag,
    status,
  };
}

function shouldWriteAirQuality(
  existing: FirebaseFirestore.DocumentData | null,
  next: FirebaseFirestore.DocumentData,
  options: {
    confirmStatus?: boolean;
    expectedDataTime?: string;
  } = {}
): boolean {
  if (!existing) {
    return true;
  }

  const keys = [
    "stationName",
    "sidoName",
    "mangName",
    "dataTime",
    "khai",
    "pollutants",
  ];

  const payloadChanged = keys.some((key) => {
    if (!Object.prototype.hasOwnProperty.call(next, key)) {
      return false;
    }

    return !isPartialDeepEqual(existing[key], next[key]);
  });

  if (payloadChanged) {
    return true;
  }

  if (!options.confirmStatus) {
    return false;
  }

  if (!options.expectedDataTime) {
    return true;
  }

  return !isConfirmedForExpectedSlot(existing, options.expectedDataTime);
}

function shouldConfirmPmStatus(data: FirebaseFirestore.DocumentData): boolean {
  const pollutants = asRecord(data.pollutants);
  const pm10 = asRecord(pollutants.pm10);
  const pm25 = asRecord(pollutants.pm25);

  return statusOf(pm10) !== "ok" || statusOf(pm25) !== "ok";
}

function withWriteTimestamps(
  data: FirebaseFirestore.DocumentData,
  confirmed: boolean
): FirebaseFirestore.DocumentData {
  return {
    ...data,
    updatedAt: FieldValue.serverTimestamp(),
    confirmedAt: confirmed ? FieldValue.serverTimestamp() : null,
  };
}

function isConfirmedForExpectedSlot(
  existing: FirebaseFirestore.DocumentData,
  expectedDataTime: string
): boolean {
  const confirmedAt = timestampMillis(existing.confirmedAt);
  const expected = parseAirKoreaDataTime(expectedDataTime);

  if (confirmedAt === null || expected === null) {
    return false;
  }

  const expectedRefreshSlot =
    expected + AIR_QUALITY_REFRESH_MINUTE * 60 * 1000;
  return confirmedAt >= expectedRefreshSlot;
}

function timestampMillis(value: unknown): number | null {
  if (typeof value === "number" && Number.isFinite(value)) {
    return value;
  }

  if (value instanceof Date) {
    return value.getTime();
  }

  if (typeof value === "string") {
    const parsed = Date.parse(value);
    return Number.isFinite(parsed) ? parsed : null;
  }

  if (value !== null && typeof value === "object" && "toMillis" in value) {
    const toMillis = (value as {toMillis?: unknown}).toMillis;
    if (typeof toMillis === "function") {
      const parsed = toMillis.call(value);
      return typeof parsed === "number" && Number.isFinite(parsed) ?
        parsed :
        null;
    }
  }

  return null;
}

async function isAirQualitySlotCompleted(expectedDataTime: string) {
  const snapshot = await db
    .collection(INGEST_STATUS_COLLECTION)
    .doc(AIR_QUALITY_INGEST_DOC)
    .get();
  const data = snapshot.data();

  return data?.status === "completed" &&
    data?.completedDataTime === expectedDataTime;
}

async function writeAirQualityIngestStatus(input: {
  expectedDataTime: string;
  status: string;
  freshRatio: number;
  totalCount: number | null;
  validItemCount: number;
  writtenCount: number;
  finalAttempt: boolean;
  errorMessage?: string;
}) {
  const completedDataTime =
    input.status === "completed" ? input.expectedDataTime : null;

  await db
    .collection(INGEST_STATUS_COLLECTION)
    .doc(AIR_QUALITY_INGEST_DOC)
    .set(
      {
        expectedDataTime: input.expectedDataTime,
        completedDataTime,
        status: input.status,
        freshRatio: input.freshRatio,
        totalCount: input.totalCount,
        validItemCount: input.validItemCount,
        writtenCount: input.writtenCount,
        finalAttempt: input.finalAttempt,
        errorMessage: input.errorMessage ?? null,
        updatedAt: FieldValue.serverTimestamp(),
      },
      {merge: true}
    );
}

async function fetchAirKorea<T>(
  endpoint: string,
  params: Record<string, string>
): Promise<AirKoreaResponse<T>> {
  const url = new URL(endpoint);
  const serviceKey = airKoreaServiceKey.value();

  for (const [key, value] of Object.entries(params)) {
    url.searchParams.set(key, value);
  }

  url.searchParams.set("serviceKey", serviceKey);

  const response = await fetch(url);
  if (!response.ok) {
    throw new Error(`AirKorea request failed: ${response.status}`);
  }

  const json = await response.json() as AirKoreaResponse<T>;
  const header = json.response?.header;
  if (header?.resultCode && header.resultCode !== "00") {
    throw new Error(
      `AirKorea error ${header.resultCode}: ${header.resultMsg ?? ""}`
    );
  }

  return json;
}

async function commitInBatches(
  writes: {
    ref: FirebaseFirestore.DocumentReference;
    data: FirebaseFirestore.DocumentData;
  }[]
) {
  const batchSize = 450;

  for (let index = 0; index < writes.length; index += batchSize) {
    const batch = db.batch();
    const chunk = writes.slice(index, index + batchSize);

    for (const write of chunk) {
      batch.set(write.ref, write.data, {merge: true});
    }

    await batch.commit();
  }
}

function pollutant(input: {
  value: MaybeString;
  value24?: MaybeString;
  grade?: MaybeString;
  grade1h?: MaybeString;
  flag?: MaybeString;
  stale: boolean;
  missingDataTime: boolean;
}): PollutantReading {
  const flag = cleanText(input.flag);
  const value = parseNumber(input.value);
  const status = measurementStatus({
    flag,
    value,
    stale: input.stale,
    missingDataTime: input.missingDataTime,
  });

  return {
    value: status === "ok" ? value : null,
    value24: parseNumber(input.value24),
    grade: parseGrade(input.grade),
    grade1h: parseGrade(input.grade1h),
    flag,
    status,
  };
}

function measurementStatus(input: {
  flag: string | null;
  value: number | null;
  stale: boolean;
  missingDataTime: boolean;
}): MeasurementStatus {
  const flag = input.flag;
  switch (flag) {
  case "점검및교정":
    return "maintenance";
  case "장비점검":
    return "device_check";
  case "자료이상":
    return "invalid";
  case "통신장애":
    return "network_error";
  case null:
    break;
  default:
    return "unknown";
  }

  if (input.missingDataTime) {
    return "unknown";
  }
  if (input.stale) {
    return "stale";
  }
  if (input.value === null) {
    return "invalid";
  }

  return "ok";
}

function isFreshOrExplicitError(
  item: RealtimeAirItem,
  expectedDataTime: string
): boolean {
  return hasExplicitPmFlag(item) ||
    isFreshDataTime(cleanText(item.dataTime), expectedDataTime);
}

function hasExplicitPmFlag(item: RealtimeAirItem): boolean {
  return Boolean(cleanText(item.pm10Flag) || cleanText(item.pm25Flag));
}

function isFreshDataTime(
  dataTime: string | null,
  expectedDataTime: string
): boolean {
  const parsed = parseAirKoreaDataTime(dataTime);
  const expected = parseAirKoreaDataTime(expectedDataTime);

  return parsed !== null && expected !== null && parsed >= expected;
}

function parseAirKoreaDataTime(value: string | null): number | null {
  if (!value) {
    return null;
  }

  const match = value.match(/^(\d{4})-(\d{2})-(\d{2}) (\d{2}):(\d{2})$/);
  if (!match) {
    return null;
  }

  const year = Number.parseInt(match[1], 10);
  const month = Number.parseInt(match[2], 10);
  const day = Number.parseInt(match[3], 10);
  const hour = Number.parseInt(match[4], 10);
  const minute = Number.parseInt(match[5], 10);

  if (![year, month, day, hour, minute].every(Number.isFinite)) {
    return null;
  }

  return Date.UTC(year, month - 1, day, hour - 9, minute, 0);
}

function expectedAirQualityDataTime(now: Date): string {
  const parts = kstParts(now);
  const measurement = new Date(
    Date.UTC(parts.year, parts.month - 1, parts.day, parts.hour - 9, 0, 0)
  );

  if (parts.minute < AIR_QUALITY_REFRESH_MINUTE) {
    measurement.setUTCHours(measurement.getUTCHours() - 1);
  }

  return formatKstDataTime(measurement);
}

function isFinalScheduledAttempt(now: Date): boolean {
  return kstParts(now).minute >= 20;
}

function kstParts(date: Date) {
  const parts = new Intl.DateTimeFormat("en-CA", {
    timeZone: "Asia/Seoul",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hourCycle: "h23",
  }).formatToParts(date);

  const map = Object.fromEntries(parts.map((part) => [part.type, part.value]));

  return {
    year: Number.parseInt(map.year, 10),
    month: Number.parseInt(map.month, 10),
    day: Number.parseInt(map.day, 10),
    hour: Number.parseInt(map.hour, 10),
    minute: Number.parseInt(map.minute, 10),
  };
}

function formatKstDataTime(date: Date): string {
  const parts = new Intl.DateTimeFormat("en-CA", {
    timeZone: "Asia/Seoul",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hourCycle: "h23",
  }).formatToParts(date);

  const map = Object.fromEntries(parts.map((part) => [part.type, part.value]));
  return `${map.year}-${map.month}-${map.day} ${map.hour}:${map.minute}`;
}

function isPartialDeepEqual(existing: unknown, next: unknown): boolean {
  if (isPlainObject(next) && isPlainObject(existing)) {
    return Object.entries(next).every(([key, value]) =>
      isPartialDeepEqual(existing[key], value)
    );
  }

  return JSON.stringify(existing ?? null) === JSON.stringify(next ?? null);
}

function isPlainObject(value: unknown): value is Record<string, unknown> {
  return value !== null && typeof value === "object" && !Array.isArray(value);
}

function asRecord(value: unknown): Record<string, unknown> {
  return isPlainObject(value) ? value : {};
}

function statusOf(value: Record<string, unknown>): string {
  const status = value.status;
  return typeof status === "string" && status.trim() ?
    status.trim().toLowerCase() :
    "ok";
}

function parseMeasuredItems(value: MaybeString): string[] {
  return cleanText(value)?.split(",").map((item) => item.trim()) ?? [];
}

function parseGrade(value: MaybeString): number | null {
  const cleaned = cleanText(value);
  if (!cleaned) {
    return null;
  }

  const parsed = Number.parseInt(cleaned, 10);
  return Number.isFinite(parsed) ? parsed : null;
}

function parseNumber(value: MaybeString): number | null {
  const cleaned = cleanText(value);
  if (!cleaned) {
    return null;
  }

  const parsed = Number.parseFloat(cleaned);
  return Number.isFinite(parsed) ? parsed : null;
}

function cleanText(value: MaybeString): string | null {
  if (value === null || value === undefined) {
    return null;
  }

  const trimmed = value.trim();
  return trimmed && trimmed !== "-" ? trimmed : null;
}

function isAuthorized(token: string | undefined): boolean {
  const expected = dustkAdminToken.value();
  return Boolean(expected) && token === expected;
}
