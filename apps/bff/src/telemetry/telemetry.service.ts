import {
  Injectable,
  Logger,
  NotFoundException,
  OnModuleInit,
} from '@nestjs/common';
import { getAppEnv } from '../config/env';
import { CreateTelemetryDto } from './dto/create-telemetry.dto';
import { buildSeedDevices, buildSeedReadings } from './telemetry.seed';
import {
  DeviceMeta,
  DeviceSummary,
  DeviceTelemetryResponse,
  TelemetryRecord,
} from './telemetry.types';

const MAX_READINGS_PER_DEVICE = 200;

@Injectable()
export class TelemetryService implements OnModuleInit {
  private readonly logger = new Logger(TelemetryService.name);
  private readonly devices = new Map<string, DeviceMeta>();
  private readonly readings = new Map<string, TelemetryRecord[]>();

  onModuleInit(): void {
    const { useMockData } = getAppEnv();

    if (!useMockData) {
      throw new Error(
        'USE_MOCK_DATA=false is not supported yet in v1 because no external database adapter is configured. Set USE_MOCK_DATA=true in .env.',
      );
    }

    this.seedMockData();
    this.logger.log(
      `Mock mode active: seeded ${this.devices.size} devices (${Array.from(this.devices.keys()).join(', ')})`,
    );
  }

  private seedMockData(): void {
    for (const device of buildSeedDevices()) {
      this.devices.set(device.deviceId, device);
      this.readings.set(device.deviceId, []);
    }

    for (const record of buildSeedReadings()) {
      this.appendRecord(record);
    }
  }

  private appendRecord(record: TelemetryRecord): void {
    const list = this.readings.get(record.deviceId) ?? [];
    list.push(record);

    // Keep records chronologically ordered and bounded to prevent unbounded memory growth
    list.sort(
      (a, b) =>
        new Date(a.recordedAt).getTime() - new Date(b.recordedAt).getTime(),
    );

    if (list.length > MAX_READINGS_PER_DEVICE) {
      list.splice(0, list.length - MAX_READINGS_PER_DEVICE);
    }

    this.readings.set(record.deviceId, list);
  }

  private buildSummary(meta: DeviceMeta): DeviceSummary {
    const list = this.readings.get(meta.deviceId) ?? [];
    const latest = list.length > 0 ? list[list.length - 1] : null;

    return {
      deviceId: meta.deviceId,
      name: meta.name,
      location: meta.location,
      status: latest?.status ?? 'offline',
      lastSeenAt: latest?.recordedAt ?? null,
      latestTemperature: latest?.temperature ?? null,
      latestHumidity: latest?.humidity ?? null,
      readingCount: list.length,
    };
  }

  getDeviceCount(): number {
    return this.devices.size;
  }

  listDevices(): DeviceSummary[] {
    return Array.from(this.devices.values())
      .map((meta) => this.buildSummary(meta))
      .sort((a, b) => a.deviceId.localeCompare(b.deviceId));
  }

  getDeviceTelemetry(
    deviceId: string,
    limit = 50,
  ): DeviceTelemetryResponse {
    const meta = this.devices.get(deviceId);
    if (!meta) {
      throw new NotFoundException(`Device "${deviceId}" not found`);
    }

    const list = this.readings.get(deviceId) ?? [];
    // Return newest-first so lists display the latest reading on top
    const items = list.slice(-limit).reverse();

    return {
      device: this.buildSummary(meta),
      count: items.length,
      items,
    };
  }

  ingestTelemetry(dto: CreateTelemetryDto): TelemetryRecord {
    if (!this.devices.has(dto.deviceId)) {
      this.devices.set(dto.deviceId, {
        deviceId: dto.deviceId,
        name: `Sensor ${dto.deviceId}`,
        location: 'Unassigned',
      });
      this.readings.set(dto.deviceId, []);
    }

    const record: TelemetryRecord = {
      deviceId: dto.deviceId,
      temperature: Math.round(dto.temperature * 100) / 100,
      humidity: Math.round(dto.humidity * 100) / 100,
      recordedAt: new Date(dto.recordedAt).toISOString(),
      status: dto.status,
    };

    this.appendRecord(record);
    return record;
  }
}
