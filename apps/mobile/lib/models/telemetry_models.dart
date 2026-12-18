enum DeviceStatus {
  online,
  offline;

  static DeviceStatus fromJson(Object? value) {
    if (value is String && value.toLowerCase() == 'online') {
      return DeviceStatus.online;
    }
    return DeviceStatus.offline;
  }

  String toJson() => name;
}

class TelemetryRecord {
  const TelemetryRecord({
    required this.deviceId,
    required this.temperature,
    required this.humidity,
    required this.recordedAt,
    required this.status,
  });

  final String deviceId;
  final double temperature;
  final double humidity;
  final DateTime recordedAt;
  final DeviceStatus status;

  factory TelemetryRecord.fromJson(Map<String, dynamic> json) {
    final rawDate = json['recordedAt'];
    final parsedDate = rawDate is String
        ? DateTime.tryParse(rawDate)?.toLocal()
        : null;

    return TelemetryRecord(
      deviceId: (json['deviceId'] as String?) ?? 'unknown',
      temperature: _toDouble(json['temperature']) ?? 0.0,
      humidity: _toDouble(json['humidity']) ?? 0.0,
      recordedAt: parsedDate ?? DateTime.fromMillisecondsSinceEpoch(0),
      status: DeviceStatus.fromJson(json['status']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'deviceId': deviceId,
      'temperature': temperature,
      'humidity': humidity,
      'recordedAt': recordedAt.toUtc().toIso8601String(),
      'status': status.toJson(),
    };
  }
}

class DeviceSummary {
  const DeviceSummary({
    required this.deviceId,
    required this.name,
    required this.location,
    required this.status,
    required this.lastSeenAt,
    required this.latestTemperature,
    required this.latestHumidity,
    required this.readingCount,
  });

  final String deviceId;
  final String name;
  final String location;
  final DeviceStatus status;
  final DateTime? lastSeenAt;
  final double? latestTemperature;
  final double? latestHumidity;
  final int readingCount;

  factory DeviceSummary.fromJson(Map<String, dynamic> json) {
    final rawLastSeen = json['lastSeenAt'];
    return DeviceSummary(
      deviceId: (json['deviceId'] as String?) ?? 'unknown',
      name: (json['name'] as String?) ?? 'Unnamed Sensor',
      location: (json['location'] as String?) ?? 'Unknown location',
      status: DeviceStatus.fromJson(json['status']),
      lastSeenAt: rawLastSeen is String
          ? DateTime.tryParse(rawLastSeen)?.toLocal()
          : null,
      latestTemperature: _toDouble(json['latestTemperature']),
      latestHumidity: _toDouble(json['latestHumidity']),
      readingCount: (json['readingCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class DeviceTelemetryResponse {
  const DeviceTelemetryResponse({
    required this.device,
    required this.count,
    required this.items,
  });

  final DeviceSummary device;
  final int count;
  /// API returns newest-first (descending by recordedAt).
  final List<TelemetryRecord> items;

  factory DeviceTelemetryResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(TelemetryRecord.fromJson)
            .toList()
        : <TelemetryRecord>[];

    final rawDevice = json['device'];
    final device = rawDevice is Map<String, dynamic>
        ? DeviceSummary.fromJson(rawDevice)
        : const DeviceSummary(
            deviceId: 'unknown',
            name: 'Unnamed Sensor',
            location: 'Unknown location',
            status: DeviceStatus.offline,
            lastSeenAt: null,
            latestTemperature: null,
            latestHumidity: null,
            readingCount: 0,
          );

    return DeviceTelemetryResponse(
      device: device,
      count: (json['count'] as num?)?.toInt() ?? items.length,
      items: items,
    );
  }
}

double? _toDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}
