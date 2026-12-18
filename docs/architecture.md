# Arsitektur Singkat (v1)

```mermaid
flowchart LR
    Sim["Simulator Node.js<br/>(scripts/simulate.mjs)"] -->|POST /telemetry tiap 3 detik| BFF["NestJS BFF<br/>(apps/bff)"]
    BFF --> Store["In-Memory Mock Store<br/>(USE_MOCK_DATA=true, cap 200/device)"]
    BFF -->|GET /devices<br/>GET /devices/:id/telemetry| Mobile["Flutter App<br/>(apps/mobile)"]
```

## Pemisahan Tanggung Jawab

1. **Simulator (`scripts/simulate.mjs`)**
   - Menggantikan perangkat IoT fisik saat pengembangan dan demo portofolio.
   - Menggunakan `fetch` bawaan Node.js tanpa dependensi eksternal.
   - Mengirim random-walk suhu dan kelembapan yang realistis serta sesekali status `offline`.

2. **Backend-for-Frontend (`apps/bff`)**
   - Memvalidasi payload telemetri di tepi API memakai `class-validator` + `ValidationPipe`.
   - Menormalisasi timestamp ke ISO-8601 UTC dan menyediakan ringkasan perangkat siap tampil untuk klien mobile.
   - Menyediakan `USE_MOCK_DATA=true` dengan seed awal (`sensor-01`, `sensor-02`, dan `sensor-03` kosong/offline) sehingga demo bisa jalan tanpa PostgreSQL/Redis/broker MQTT.

3. **Mobile App (`apps/mobile`)**
   - Fokus pada 3 screen inti: daftar perangkat, detail telemetri terakhir + grafik tren, dan riwayat lengkap dengan filter status.
   - Base URL diambil dari `--dart-define=API_BASE_URL=...` agar berpindah lingkungan (emulator/web/LAN) tanpa mengubah kode.
   - Menangani state `loading`, `error`, dan `empty/offline` secara eksplisit.

## Evolusi Arsitektur (v2 Roadmap)

- Menambahkan adapter database time-series (PostgreSQL + TimescaleDB) saat `USE_MOCK_DATA=false`.
- Mendukung ingestion via MQTT broker sebelum diteruskan ke BFF.
- Menambahkan autentikasi device key / JWT untuk endpoint ingestion dan pembacaan.
- Mengganti HTTP polling dengan WebSocket / Server-Sent Events (SSE).
