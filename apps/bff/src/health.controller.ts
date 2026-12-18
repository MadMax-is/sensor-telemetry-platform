import { Controller, Get } from '@nestjs/common';
import { getAppEnv } from './config/env';
import { TelemetryService } from './telemetry/telemetry.service';

@Controller('health')
export class HealthController {
  constructor(private readonly telemetryService: TelemetryService) {}

  @Get()
  getHealth() {
    const { useMockData } = getAppEnv();
    return {
      status: 'ok',
      mode: useMockData ? 'mock' : 'external',
      uptimeSeconds: Math.round(process.uptime()),
      deviceCount: this.telemetryService.getDeviceCount(),
    };
  }
}
