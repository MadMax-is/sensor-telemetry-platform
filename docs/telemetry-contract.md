# Kontrak Data Telemetri (v1)

Dokumen ini mengunci kontrak JSON antara simulator (`scripts/simulate.mjs`), Backend-for-Frontend (`apps/bff`), dan aplikasi Flutter (`apps/mobile`).

## Skema Payload Telemetri

Digunakan pada `POST /telemetry` dan setiap elemen `items[]` pada `GET /devices/:id/telemetry`.

```json
{
  "deviceId": "sensor-01",
  "temperature": 26.8,
  "humidity": 55.2,
  "recordedAt": "2026-12-18T16:20:00.000Z",
  "status": "online"
}
```

### Aturan Validasi Field

| Field | Tipe | Wajib | Validasi | Catatan |
| --- | --- | --- | --- | --- |
| `deviceId` | `string` | Ya | Tidak kosong, maks 64 karakter, regex `^[a-zA-Z0-9_-]+$` | Perangkat baru akan didaftarkan otomatis di mock store |
| `temperature` | `number` | Ya | Angka finite, `-50` s.d. `120` | Satuan Celsius (°C), disimpan 2 desimal |
| `humidity` | `number` | Ya | Angka finite, `0` s.d. `100` | Satuan persen (%), disimpan 2 desimal |
| `recordedAt` | `string` | Ya | Timestamp ISO-8601 valid | Dinormalisasi ke UTC ISO-8601 (`toISOString()`) |
| `status` | `string` | Ya | `'online' \| 'offline'` | Selain kedua nilai ini ditolak (`400`) |

> Property tambahan di luar kontrak akan ditolak (`forbidNonWhitelisted: true` pada `ValidationPipe`).

## Daftar Endpoint

### 1. `GET /health`
Mengecek kesiapan server dan mode penyimpanan aktif.

```json
{
  "status": "ok",
  "mode": "mock",
  "uptimeSeconds": 14,
  "deviceCount": 3
}
```

### 2. `GET /devices`
Mengembalikan daftar perangkat beserta ringkasan telemetri terakhir, diurutkan ascending berdasarkan `deviceId`.

```json
[
  {
    "deviceId": "sensor-01",
    "name": "Warehouse Zone A",
    "location": "Building 1 - North Rack",
    "status": "online",
    "lastSeenAt": "2026-12-18T16:20:00.000Z",
    "latestTemperature": 26.8,
    "latestHumidity": 55.2,
    "readingCount": 12
  },
  {
    "deviceId": "sensor-03",
    "name": "Cold Storage Reserve",
    "location": "Building 2 - Bay C",
    "status": "offline",
    "lastSeenAt": null,
    "latestTemperature": null,
    "latestHumidity": null,
    "readingCount": 0
  }
]
```

### 3. `GET /devices/:id/telemetry?limit=50`
Mengembalikan ringkasan perangkat dan riwayat telemetri **terbaru ke terlama** (descending berdasarkan `recordedAt`).

- Query parameter `limit` opsional: integer `1..200`, default `50`.
- Mengembalikan `404 Not Found` jika `deviceId` belum terdaftar.
- Maksimal 200 pembacaan terbaru disimpan per perangkat pada mock store v1.

```json
{
  "device": {
    "deviceId": "sensor-01",
    "name": "Warehouse Zone A",
    "location": "Building 1 - North Rack",
    "status": "online",
    "lastSeenAt": "2026-12-18T16:20:00.000Z",
    "latestTemperature": 26.8,
    "latestHumidity": 55.2,
    "readingCount": 12
  },
  "count": 2,
  "items": [
    {
      "deviceId": "sensor-01",
      "temperature": 26.8,
      "humidity": 55.2,
      "recordedAt": "2026-12-18T16:20:00.000Z",
      "status": "online"
    },
    {
      "deviceId": "sensor-01",
      "temperature": 26.4,
      "humidity": 56.0,
      "recordedAt": "2026-12-18T16:19:00.000Z",
      "status": "online"
    }
  ]
}
```

### 4. `POST /telemetry`
Menerima 1 data telemetri dan menyimpannya ke mock store.

- Status sukses: `201 Created`, mengembalikan record yang telah dinormalisasi.
- Status error validasi: `400 Bad Request` dengan daftar pesan error dari `class-validator`.

## Smoke Test `curl`

### Bash / macOS / Linux
```bash
curl -i -X POST http://localhost:3000/telemetry \
  -H "Content-Type: application/json" \
  -d '{
    "deviceId": "sensor-01",
    "temperature": 27.4,
    "humidity": 54.1,
    "recordedAt": "2026-12-18T16:25:00.000Z",
    "status": "online"
  }'
```

### PowerShell (Windows)
```powershell
curl.exe -i -X POST http://localhost:3000/telemetry -H "Content-Type: application/json" -d '{\"deviceId\":\"sensor-01\",\"temperature\":27.4,\"humidity\":54.1,\"recordedAt\":\"2026-12-18T16:25:00.000Z\",\"status\":\"online\"}'
```

### Cek hasil pembacaan
```bash
curl http://localhost:3000/devices
curl http://localhost:3000/devices/sensor-01/telemetry?limit=5
```
