import { DeviceMeta, TelemetryRecord } from './telemetry.types';

function round1(value: number): number {
  return Math.round(value * 10) / 10;
}

export function buildSeedDevices(): DeviceMeta[] {
  return [
    {
      deviceId: 'sensor-01',
      name: 'Warehouse Zone A',
      location: 'Building 1 - North Rack',
    },
    {
      deviceId: 'sensor-02',
      name: 'Server Closet',
      location: 'Building 1 - Floor 2',
    },
    {
      deviceId: 'sensor-03',
      name: 'Cold Storage Reserve',
      location: 'Building 2 - Bay C',
    },
  ];
}

export function buildSeedReadings(nowMs = Date.now()): TelemetryRecord[] {
  const records: TelemetryRecord[] = [];
  const stepMs = 60_000;

  // sensor-01: 12 recent online readings so charts render immediately on first load
  for (let i = 11; i >= 0; i--) {
    const wave = Math.sin((11 - i) * 0.55);
    records.push({
      deviceId: 'sensor-01',
      temperature: round1(26.4 + wave * 1.4),
      humidity: round1(56.0 - wave * 3.8),
      recordedAt: new Date(nowMs - i * stepMs).toISOString(),
      status: 'online',
    });
  }

  // sensor-02: 8 recent readings with one brief offline hiccup for status demo
  for (let i = 7; i >= 0; i--) {
    const wave = Math.cos((7 - i) * 0.6);
    records.push({
      deviceId: 'sensor-02',
      temperature: round1(23.1 + wave * 1.1),
      humidity: round1(48.5 + wave * 2.5),
      recordedAt: new Date(nowMs - i * stepMs).toISOString(),
      status: i === 4 ? 'offline' : 'online',
    });
  }

  // sensor-03 intentionally starts with 0 readings to demonstrate the empty/offline state

  return records;
}
