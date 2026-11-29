import {createRequire} from 'node:module';
import {readFile} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
import {resolve} from 'node:path';

const require = createRequire(new URL('../functions/package.json', import.meta.url));
const {initializeApp, deleteApp} = require('firebase-admin/app');
const {getFirestore, Timestamp} = require('firebase-admin/firestore');

export async function seedLocalFirestore() {
  // This helper can only target the loopback emulator and demo project.
  process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080';
  const app = initializeApp({projectId: 'demo-dustk'}, 'dustk-local-seed');
  const db = getFirestore(app);
  try {
    const stations = JSON.parse((await readFile(new URL('../assets/data/stations_seed.json', import.meta.url), 'utf8')).trimStart());
    stations.push({stationCode: 'dev-seoul', stationName: 'DEVELOPMENT STATION', latitude: 37.5665, longitude: 126.978});
    const now = new Date();
    const measurement = new Date(now.getTime() - (now.getUTCMinutes() < 16 ? 3600000 : 0));
    const dataTime = new Intl.DateTimeFormat('sv-SE', {
      timeZone: 'Asia/Seoul', year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', hour12: false,
    }).format(measurement) + ':00';
    let batch = db.batch();
    let pending = 0;
    for (const station of stations) {
      const code = station.stationCode;
      batch.set(db.collection('stations').doc(code), {
        stationCode: code, stationName: station.stationName,
        location: {latitude: station.latitude, longitude: station.longitude},
        isLocalFixture: true,
      });
      batch.set(db.collection('airQualityLatest').doc(code), {
        stationCode: code,
        stationName: code === 'dev-seoul' ? 'LOCAL DEVELOPMENT STATION' : `LOCAL: ${station.stationName}`,
        sidoName: 'LOCAL DEVELOPMENT DATA', dataTime, confirmedAt: Timestamp.fromDate(now),
        pollutants: {
          pm10: {value: 45, grade: 2, grade1h: 2, status: 'ok'},
          pm25: {value: 20, grade: 2, grade1h: 2, status: 'ok'},
        },
        isLocalFixture: true,
      });
      pending += 2;
      if (pending >= 400) {
        await batch.commit();
        batch = db.batch();
        pending = 0;
      }
    }
    if (pending) await batch.commit();
    console.log(`Seeded ${stations.length} local stations and synthetic readings in demo-dustk.`);
  } finally {
    await db.terminate();
    await deleteApp(app);
  }
}

if (process.argv[1] && fileURLToPath(import.meta.url) === resolve(process.argv[1])) {
  await seedLocalFirestore();
}
