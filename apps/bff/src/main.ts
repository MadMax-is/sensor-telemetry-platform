import 'reflect-metadata';
import { Logger, ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';
import { getAppEnv, loadLocalEnv } from './config/env';

async function bootstrap(): Promise<void> {
  loadLocalEnv();
  const env = getAppEnv();

  const app = await NestFactory.create(AppModule);
  app.enableCors();
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
    }),
  );

  // Bind on 0.0.0.0 so Android emulator (10.0.2.2) and LAN devices can reach the BFF
  await app.listen(env.port, '0.0.0.0');

  const logger = new Logger('Bootstrap');
  logger.log(
    `BFF listening on http://localhost:${env.port} (USE_MOCK_DATA=${env.useMockData})`,
  );
  logger.log(
    'Endpoints: GET /health, GET /devices, GET /devices/:id/telemetry, POST /telemetry',
  );
}

bootstrap().catch((error: unknown) => {
  const logger = new Logger('Bootstrap');
  logger.error(error instanceof Error ? error.message : String(error));
  process.exit(1);
});
