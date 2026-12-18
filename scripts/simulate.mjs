#!/usr/bin/env node
/**
 * Local telemetry simulator using native Node.js fetch (Node 18+).
 *
 * Environment variables:
 *   BFF_URL      Target endpoint (default: http://localhost:3000/telemetry)
 *   INTERVAL_MS  Interval between sends in ms (default: 3000)
 *   DEVICE_IDS   Comma-separated device IDs (default: sensor-01,sensor-02)
 *
 * Flags:
 *   --once       Send a single batch and exit
 */

const BFF_URL = process.env.BFF_URL ?? 'http://localhost:3000/telemetry';
const RAW_INTERVAL = Number.parseInt(process.env.INTERVAL_MS ?? '3000', 10);
const INTERVAL_MS =
  Number.isFinite(RAW_INTERVAL) && RAW_INTERVAL >= 250 ? RAW_INTERVAL : 3000;
const DEVICE_IDS = (process.env.DEVICE_IDS ?? 'sensor-01,sensor-02')
  .split(',')
  .map((id) => id.trim())
  .filter(Boolean);
const ONCE = process.argv.includes('--once');

if (DEVICE_IDS.length === 0) {
  console.error('[simulator] DEVICE_IDS must contain at least one device ID.');
  process.exit(1);
}

const deviceState = new Map(
  DEVICE_IDS.map((deviceId, index) => [
    deviceId,
    {
      temperature: 24 + index * 2.5,
      humidity: 50 + index * 5,
    },
  ]),
);

function clamp(value, min, max) {
  return Math.min(max, Math.max(min, value));
}

function round1(value) {
  return Math.round(value * 10) / 10;
}

function nextPayload(deviceId) {
  const state = deviceState.get(deviceId);
  state.temperature = clamp(
    state.temperature + (Math.random() - 0.48) * 1.2,
    18,
    38,
  );
  state.humidity = clamp(
    state.humidity + (Math.random() - 0.5) * 3.0,
    30,
    85,
  );

  // Small chance to emit an offline heartbeat to exercise offline UI states
  const status = Math.random() < 0.08 ? 'offline' : 'online';

  return {
    deviceId,
    temperature: round1(state.temperature),
    humidity: round1(state.humidity),
    recordedAt: new Date().toISOString(),
    status,
  };
}

let inFlight = false;
let timer = null;
let stopped = false;

async function sendReading(payload) {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 5000);

  try {
    const response = await fetch(BFF_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload),
      signal: controller.signal,
    });

    if (!response.ok) {
      const body = await response.text().catch(() => '');
      console.error(
        `[simulator] ${payload.deviceId} -> HTTP ${response.status}: ${body || response.statusText}`,
      );
      return false;
    }

    console.log(
      `[simulator] ${payload.recordedAt} | ${payload.deviceId} | ${payload.temperature.toFixed(1)}°C | ${payload.humidity.toFixed(1)}% | ${payload.status}`,
    );
    return true;
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    console.warn(`[simulator] Failed to POST ${payload.deviceId}: ${message}`);
    return false;
  } finally {
    clearTimeout(timeout);
  }
}

async function tick() {
  if (inFlight || stopped) return;
  inFlight = true;

  let allOk = true;
  try {
    for (const deviceId of DEVICE_IDS) {
      if (stopped) break;
      const ok = await sendReading(nextPayload(deviceId));
      if (!ok) allOk = false;
    }
  } finally {
    inFlight = false;
  }

  return allOk;
}

function shutdown(signal) {
  if (stopped) return;
  stopped = true;
  if (timer) clearInterval(timer);
  console.log(`\n[simulator] Received ${signal}, stopping.`);
  process.exit(0);
}

process.on('SIGINT', () => shutdown('SIGINT'));
process.on('SIGTERM', () => shutdown('SIGTERM'));

console.log(
  `[simulator] Target: ${BFF_URL} | Devices: ${DEVICE_IDS.join(', ')} | Interval: ${INTERVAL_MS}ms${ONCE ? ' (once)' : ''}`,
);

if (ONCE) {
  const ok = await tick();
  process.exit(ok ? 0 : 1);
} else {
  await tick();
  timer = setInterval(() => {
    void tick();
  }, INTERVAL_MS);
}
