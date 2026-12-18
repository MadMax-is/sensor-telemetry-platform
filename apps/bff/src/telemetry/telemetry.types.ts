export type DeviceStatus = 'online' | 'offline';

export interface TelemetryRecord {
  deviceId: string;
  temperature: number;
  humidity: number;
  recordedAt: string;
  status: DeviceStatus;
}

export interface DeviceMeta {
  deviceId: string;
  name: string;
  location: string;
}

export interface DeviceSummary {
  deviceId: string;
  name: string;
  location: string;
  status: DeviceStatus;
  lastSeenAt: string | null;
  latestTemperature: number | null;
  latestHumidity: number | null;
  readingCount: number;
}

export interface DeviceTelemetryResponse {
  device: DeviceSummary;
  count: number;
  /** Returned newest-first (descending by recordedAt). */
  items: TelemetryRecord[];
}
