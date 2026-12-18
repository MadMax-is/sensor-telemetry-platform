import {
  IsISO8601,
  IsIn,
  IsNotEmpty,
  IsNumber,
  IsString,
  Matches,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { DeviceStatus } from '../telemetry.types';

export class CreateTelemetryDto {
  @IsString()
  @IsNotEmpty({ message: 'deviceId must not be empty' })
  @MaxLength(64)
  @Matches(/^[a-zA-Z0-9_-]+$/, {
    message: 'deviceId may only contain letters, numbers, hyphens, and underscores',
  })
  deviceId!: string;

  @IsNumber(
    { allowNaN: false, allowInfinity: false },
    { message: 'temperature must be a finite number' },
  )
  @Min(-50, { message: 'temperature must be >= -50' })
  @Max(120, { message: 'temperature must be <= 120' })
  temperature!: number;

  @IsNumber(
    { allowNaN: false, allowInfinity: false },
    { message: 'humidity must be a finite number' },
  )
  @Min(0, { message: 'humidity must be >= 0' })
  @Max(100, { message: 'humidity must be <= 100' })
  humidity!: number;

  @IsISO8601({}, { message: 'recordedAt must be a valid ISO-8601 timestamp' })
  recordedAt!: string;

  @IsIn(['online', 'offline'], {
    message: 'status must be either "online" or "offline"',
  })
  status!: DeviceStatus;
}
