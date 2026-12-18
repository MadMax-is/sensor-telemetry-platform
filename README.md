# Sensor Telemetry & Monitoring Platform

Monorepo portofolio untuk memantau suhu, kelembapan, dan status perangkat sensor secara *near real-time* **tanpa membutuhkan hardware fisik**. Dilengkapi simulator telemetri Node.js, NestJS Backend-for-Frontend (BFF) dengan mode mock, dan aplikasi Flutter Material 3.

## Ringkasan Masalah

Pada sistem pemantauan IoT, tim mobile dan backend sering terhambat karena:
- Perangkat fisik belum tersedia atau sulit direproduksi saat demo/pengembangan lokal.
- Kontrak data antara pengirim sensor, API, dan UI mudah tidak sinkron.
- UI tidak menguji skenario `loading`, `error`, `empty`, dan perangkat `offline` sejak awal.

Repo ini menyelesaikan masalah tersebut dengan satu kontrak JSON ketat, mode `USE_MOCK_DATA=true`, dan simulator lokal yang langsung menghidupkan grafik telemetri.

## Arsitektur Singkat

```mermaid
flowchart LR
    Sim["Simulator Node.js<br/>(scripts/simulate.mjs)"] -->|POST /telemetry tiap 3s| BFF["NestJS BFF<br/>(apps/bff)"]
    BFF --> Store["In-Memory Mock Store<br/>(seed: sensor-01..03)"]
    BFF -->|GET /devices<br/>GET /devices/:id/telemetry| Mobile["Flutter Mobile<br/>(apps/mobile)"]
```

Detail lengkap ada di [docs/architecture.md](docs/architecture.md) dan [docs/telemetry-contract.md](docs/telemetry-contract.md).

## Struktur Monorepo

```text
sensor-telemetry-platform/
├── apps/
│   ├── bff/          # NestJS Backend-for-Frontend (TypeScript)
│   └── mobile/       # Flutter monitoring client (Dart)
├── docs/             # Arsitektur, kontrak payload JSON, & slot screenshot
├── scripts/          # Simulator POST telemetri berkala (Node.js native fetch)
├── .env.example
├── .gitignore
└── README.md
```

## Menjalankan Lokal (< 5 Menit, Tanpa Hardware)

### Prasyarat
- Node.js 18+ (disarankan Node.js 20/22/24 untuk native `fetch`)
- Flutter SDK 3.19+ (opsional jika hanya ingin menguji BFF + simulator)

### 1. Siapkan file environment
```bash
cp .env.example .env
```
*(PowerShell: `Copy-Item .env.example .env`)*

Pastikan `USE_MOCK_DATA=true` tetap aktif agar BFF tidak memerlukan database eksternal.

### 2. Jalankan NestJS BFF
```bash
cd apps/bff
npm install
npm run start:dev
```
BFF akan aktif di `http://localhost:3000` dengan seed awal:
- `sensor-01` (online, 12 data awal)
- `sensor-02` (online, 8 data awal dengan 1 log offline)
- `sensor-03` (offline, 0 data untuk menguji state `empty/offline`)

### 3. Smoke Test dengan `curl`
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

### 4. Jalankan Simulator Telemetri
Dari root monorepo (terminal baru):
```bash
node scripts/simulate.mjs
```
Opsi environment:
- `BFF_URL` (default: `http://localhost:3000/telemetry`)
- `INTERVAL_MS` (default: `3000`)
- `DEVICE_IDS` (default: `sensor-01,sensor-02`)
- Flag `--once` untuk mengirim satu batch lalu keluar.

### 5. Jalankan Aplikasi Flutter
```bash
cd apps/mobile
flutter pub get

# Android Emulator
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000

# iOS Simulator / Chrome / Desktop
flutter run --dart-define=API_BASE_URL=http://localhost:3000
```

> Catatan: pada proyek Flutter yang belum memiliki folder platform (`android/`, `ios/`, `web/`), jalankan `flutter create . --platforms=android,ios,web` sekali di dalam `apps/mobile` agar file runner platform dihasilkan tanpa menimpa folder `lib/`.

## Contoh Payload Telemetri

```json
{
  "deviceId": "sensor-01",
  "temperature": 26.8,
  "humidity": 55.2,
  "recordedAt": "2026-12-18T16:20:00.000Z",
  "status": "online"
}
```

## Endpoint BFF

| Method | Path | Deskripsi |
| --- | --- | --- |
| `GET` | `/health` | Cek status server & mode penyimpanan |
| `GET` | `/devices` | Daftar perangkat + pembacaan terakhir |
| `GET` | `/devices/:id/telemetry?limit=50` | Ringkasan perangkat + riwayat terbaru ke terlama |
| `POST` | `/telemetry` | Simpan 1 payload telemetri tervalidasi |

## Batasan v1

- Penyimpanan bersifat **in-memory** (`USE_MOCK_DATA=true`); data akan kembali ke seed awal saat BFF di-restart. Mode `USE_MOCK_DATA=false` sengaja ditolak sampai adapter database ditambahkan.
- Riwayat per perangkat dibatasi maksimal `200` pembacaan terbaru.
- Belum ada autentikasi/API key, rate limiting, maupun MQTT/WebSocket.
- Aplikasi mobile menggunakan HTTP polling (5 detik di daftar perangkat, 3 detik di halaman detail) yang bisa dijeda dari AppBar.

## Checklist Bukti Visual Portofolio

Sebelum `git push`, simpan 2–3 tangkapan layar atau rekaman singkat di `docs/screenshots/`:
1. Daftar perangkat menampilkan `sensor-01`, `sensor-02` (`ONLINE`), dan `sensor-03` (`OFFLINE`).
2. Halaman detail `sensor-01` saat grafik tren bergerak menerima data simulator.
3. State `empty/offline` (`sensor-03`) atau state `error` saat BFF dimatikan.
