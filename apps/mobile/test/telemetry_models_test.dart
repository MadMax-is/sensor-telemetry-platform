import 'package:flutter_test/flutter_test.dart';
import 'package:sensor_telemetry_mobile/config/app_config.dart';
import 'package:sensor_telemetry_mobile/models/telemetry_models.dart';

void main() {
  group('AppConfig', () {
    test('normalizes trailing slashes on API_BASE_URL', () {
      expect(
        AppConfig.normalizeBaseUrl('http://10.0.2.2:3000///'),
        'http://10.0.2.2:3000',
      );
      expect(
        AppConfig.normalizeBaseUrl('   '),
        'http://localhost:3000',
      );
    });
  });

  group('Telemetry models', () {
    test('parses TelemetryRecord from valid payload', () {
      final record = TelemetryRecord.fromJson({
        'deviceId': 'sensor-01',
        'temperature': 26.8,
        'humidity': 55,
        'recordedAt': '2026-12-18T16:20:00.000Z',
        'status': 'online',
      });

      expect(record.deviceId, 'sensor-01');
      expect(record.temperature, 26.8);
      expect(record.humidity, 55.0);
      expect(record.status, DeviceStatus.online);
      expect(record.toJson()['status'], 'online');
    });

    test('parses DeviceTelemetryResponse with empty items', () {
      final response = DeviceTelemetryResponse.fromJson({
        'device': {
          'deviceId': 'sensor-03',
          'name': 'Cold Storage Reserve',
          'location': 'Building 2 - Bay C',
          'status': 'offline',
          'lastSeenAt': null,
          'latestTemperature': null,
          'latestHumidity': null,
          'readingCount': 0,
        },
        'count': 0,
        'items': [],
      });

      expect(response.device.deviceId, 'sensor-03');
      expect(response.device.status, DeviceStatus.offline);
      expect(response.device.latestTemperature, isNull);
      expect(response.items, isEmpty);
    });
  });
}
