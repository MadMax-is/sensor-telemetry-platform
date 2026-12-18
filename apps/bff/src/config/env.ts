import { existsSync, readFileSync } from 'fs';
import { resolve } from 'path';

export interface AppEnv {
  port: number;
  useMockData: boolean;
}

/**
 * Lightweight zero-dependency .env loader so the BFF can read `.env` either
 * from `apps/bff/.env` or the monorepo root `../../.env` without overriding
 * variables already set in the process environment.
 */
export function loadLocalEnv(): void {
  const candidates = [
    resolve(process.cwd(), '.env'),
    resolve(process.cwd(), '..', '..', '.env'),
  ];

  for (const filePath of candidates) {
    if (!existsSync(filePath)) continue;

    const lines = readFileSync(filePath, 'utf8').split(/\r?\n/);
    for (const rawLine of lines) {
      const line = rawLine.trim();
      if (!line || line.startsWith('#')) continue;

      const eqIndex = line.indexOf('=');
      if (eqIndex <= 0) continue;

      const key = line.slice(0, eqIndex).trim();
      let value = line.slice(eqIndex + 1).trim();

      if (
        (value.startsWith('"') && value.endsWith('"')) ||
        (value.startsWith("'") && value.endsWith("'"))
      ) {
        value = value.slice(1, -1);
      }

      if (process.env[key] === undefined) {
        process.env[key] = value;
      }
    }
  }
}

export function getAppEnv(): AppEnv {
  const rawPort = process.env.PORT ?? '3000';
  const parsedPort = Number.parseInt(rawPort, 10);

  if (Number.isNaN(parsedPort) || parsedPort < 1 || parsedPort > 65535) {
    throw new Error(`Invalid PORT value "${rawPort}". Expected integer 1-65535.`);
  }

  const rawMock = (process.env.USE_MOCK_DATA ?? 'true').trim().toLowerCase();
  const useMockData = rawMock === 'true' || rawMock === '1';

  return {
    port: parsedPort,
    useMockData,
  };
}
