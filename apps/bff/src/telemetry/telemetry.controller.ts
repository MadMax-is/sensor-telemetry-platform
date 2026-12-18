import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Post,
  Query,
} from '@nestjs/common';
import { CreateTelemetryDto } from './dto/create-telemetry.dto';
import { TelemetryQueryDto } from './dto/telemetry-query.dto';
import { TelemetryService } from './telemetry.service';
import {
  DeviceSummary,
  DeviceTelemetryResponse,
  TelemetryRecord,
} from './telemetry.types';

@Controller()
export class TelemetryController {
  constructor(private readonly telemetryService: TelemetryService) {}

  @Get('devices')
  listDevices(): DeviceSummary[] {
    return this.telemetryService.listDevices();
  }

  @Get('devices/:id/telemetry')
  getDeviceTelemetry(
    @Param('id') deviceId: string,
    @Query() query: TelemetryQueryDto,
  ): DeviceTelemetryResponse {
    return this.telemetryService.getDeviceTelemetry(deviceId, query.limit ?? 50);
  }

  @Post('telemetry')
  @HttpCode(HttpStatus.CREATED)
  ingestTelemetry(@Body() dto: CreateTelemetryDto): TelemetryRecord {
    return this.telemetryService.ingestTelemetry(dto);
  }
}
