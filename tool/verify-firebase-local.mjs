import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {createRequire} from 'node:module';
import {seedLocalFirestore} from './seed-firestore.mjs';

const firestoreBase = 'http://127.0.0.1:8080/v1/projects/demo-dustk/databases/(default)/documents';
const functionUrl = 'http://127.0.0.1:5001/demo-dustk/asia-northeast3/refreshAirQualityNow';
await seedLocalFirestore();

const reading = await fetch(`${firestoreBase}/airQualityLatest/dev-seoul`);
assert.equal(reading.status, 200, 'Client must be able to read local air quality data');
assert.equal((await reading.json()).fields.stationName.stringValue, 'LOCAL DEVELOPMENT STATION');
const deniedWrite = await fetch(`${firestoreBase}/airQualityLatest/dev-seoul`, {
  method: 'PATCH', headers: {'content-type': 'application/json'},
  body: JSON.stringify({fields: {stationName: {stringValue: 'unauthorized mutation'}}}),
});
assert.equal(deniedWrite.status, 403, 'Unauthenticated client writes must be denied');
await deniedWrite.arrayBuffer();

let unauthorized;
for (let attempt = 0; attempt < 20; attempt++) {
  unauthorized = await fetch(functionUrl);
  if (unauthorized.status !== 404) break;
  await new Promise(resolve => setTimeout(resolve, 1000));
}
assert.equal(unauthorized.status, 403, 'Manual refresh must reject a missing admin token');
await unauthorized.arrayBuffer();
console.log('PASS: Firestore client read, client write denial, and Functions authorization.');

if (process.argv.includes('--check-pubsub')) {
  process.env.PUBSUB_EMULATOR_HOST = '127.0.0.1:8085';
  const require = createRequire(new URL('../.devtools/npm-global/node_modules/firebase-tools/package.json', import.meta.url));
  const {PubSub} = require('@google-cloud/pubsub');
  const broker = new PubSub({projectId: 'demo-dustk'});
  try {
    const [topics] = await broker.getTopics();
    for (const name of ['refreshAirQualityHourly', 'refreshStationsDaily']) {
      assert.ok(topics.some(topic => topic.name.includes(name)), `Scheduled function ${name} must have a local topic`);
    }
    console.log('PASS: Pub/Sub topics registered for both scheduled functions.');
  } finally {
    await broker.close();
  }
}

if (process.argv.includes('--live-airkorea') || process.argv.includes('--live-stations')) {
  const secrets = await readFile(new URL('../functions/.secret.local', import.meta.url), 'utf8');
  const token = secrets.match(/^DUSTK_ADMIN_TOKEN=(.+)$/m)?.[1].trim();
  assert.ok(token && !token.startsWith('YOUR_'), 'Configure local secrets first');
  const selected = [];
  if (process.argv.includes('--live-airkorea')) selected.push(functionUrl);
  if (process.argv.includes('--live-stations')) selected.push(functionUrl.replace('refreshAirQualityNow', 'refreshStationsNow'));
  for (const url of selected) {
    const response = await fetch(url, {
      headers: {'x-dustk-admin-token': token}, signal: AbortSignal.timeout(90000),
    });
    assert.equal(response.status, 200, `Local AirKorea refresh returned HTTP ${response.status}`);
    const result = await response.json();
    console.log('PASS: AirKorea API refresh via local Functions.', JSON.stringify({
      collection: result.collection, writtenCount: result.writtenCount,
      validItemCount: result.validItemCount, freshRatio: result.freshRatio,
    }));
  }
}
