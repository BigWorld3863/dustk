import {initializeApp} from "firebase-admin/app";
import {FieldValue, getFirestore} from "firebase-admin/firestore";
import {setGlobalOptions} from "firebase-functions";
import {onRequest} from "firebase-functions/https";
import * as logger from "firebase-functions/logger";
import {defineSecret} from "firebase-functions/params";
import {onSchedule} from "firebase-functions/scheduler";

setGlobalOptions({maxInstances: 10});

initializeApp();

const db = getFirestore();

const airKoreaServiceKey = defineSecret("AIRKOREA_SERVICE_KEY");
const dustkAdminToken = defineSecret("DUSTK_ADMIN_TOKEN");

const AIR_QUALITY_COLLECTION = "airQualityLatest";
const STATIONS_COLLECTION = "stations";
const FUNCTIONS_REGION = "asia-northeast3";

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
  | "unknown";

export const refreshAirQualityHourly = onSchedule(
  {
    region: FUNCTIONS_REGION,
    schedule: "16 * * * *",
    timeZone: "Asia/Seoul",
    secrets: [airKoreaServiceKey],
  },
  async () => {
    const result = await refreshAirQuality();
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

    const result = await refreshAirQuality();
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

async function refreshAirQuality() {
  const payload = await fetchAirKorea<RealtimeAirItem>(REALTIME_ENDPOINT, {
    sidoName: "전국",
    pageNo: "1",
    numOfRows: "1000",
    returnType: "json",
    ver: "1.4",
  });

  const items = payload.response?.body?.items ?? [];
  const validItems = items.filter((item) => cleanText(item.stationCode));

  await commitInBatches(
    validItems.map((item) => {
      const stationCode = cleanText(item.stationCode) as string;
      const ref = db.collection(AIR_QUALITY_COLLECTION).doc(stationCode);

      return {
        ref,
        data: {
          stationCode,
          stationName: cleanText(item.stationName),
          sidoName: cleanText(item.sidoName),
          mangName: cleanText(item.mangName),
          dataTime: cleanText(item.dataTime),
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
            }),
            pm25: pollutant({
              value: item.pm25Value,
              value24: item.pm25Value24,
              grade: item.pm25Grade,
              grade1h: item.pm25Grade1h,
              flag: item.pm25Flag,
            }),
            so2: pollutant({
              value: item.so2Value,
              grade: item.so2Grade,
              flag: item.so2Flag,
            }),
            co: pollutant({
              value: item.coValue,
              grade: item.coGrade,
              flag: item.coFlag,
            }),
            o3: pollutant({
              value: item.o3Value,
              grade: item.o3Grade,
              flag: item.o3Flag,
            }),
            no2: pollutant({
              value: item.no2Value,
              grade: item.no2Grade,
              flag: item.no2Flag,
            }),
          },
          source: {
            provider: "AirKorea",
            endpoint: "getCtprvnRltmMesureDnsty",
            version: "1.4",
          },
          updatedAt: FieldValue.serverTimestamp(),
        },
      };
    })
  );

  return {
    collection: AIR_QUALITY_COLLECTION,
    totalCount: payload.response?.body?.totalCount ?? null,
    writtenCount: validItems.length,
  };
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
}): PollutantReading {
  const flag = cleanText(input.flag);
  const status = measurementStatus(flag);

  return {
    value: status === "ok" ? parseNumber(input.value) : null,
    value24: parseNumber(input.value24),
    grade: parseGrade(input.grade),
    grade1h: parseGrade(input.grade1h),
    flag,
    status,
  };
}

function measurementStatus(flag: string | null): MeasurementStatus {
  if (!flag) {
    return "ok";
  }

  switch (flag) {
  case "점검및교정":
    return "maintenance";
  case "장비점검":
    return "device_check";
  case "자료이상":
    return "invalid";
  case "통신장애":
    return "network_error";
  default:
    return "unknown";
  }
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
