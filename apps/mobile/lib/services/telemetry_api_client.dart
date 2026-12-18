import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/telemetry_models.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() =>
      statusCode != null ? 'HTTP $statusCode: $message' : message;
}

class TelemetryApiClient {
  TelemetryApiClient({
    String? baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 8),
  })  : baseUrl = AppConfig.normalizeBaseUrl(baseUrl ?? AppConfig.apiBaseUrl),
        _client = httpClient ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  final Duration timeout;

  Future<List<DeviceSummary>> fetchDevices() async {
    final uri = Uri.parse('$baseUrl/devices');
    final decoded = await _getJson(uri);

    if (decoded is! List) {
      throw const ApiException('Unexpected response format from /devices.');
    }

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(DeviceSummary.fromJson)
        .toList();
  }

  Future<DeviceTelemetryResponse> fetchDeviceTelemetry(
    String deviceId, {
    int limit = 50,
  }) async {
    final encodedId = Uri.encodeComponent(deviceId);
    final uri = Uri.parse('$baseUrl/devices/$encodedId/telemetry?limit=$limit');
    final decoded = await _getJson(uri);

    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(
        'Unexpected response format from /devices/:id/telemetry.',
      );
    }

    return DeviceTelemetryResponse.fromJson(decoded);
  }

  Future<dynamic> _getJson(Uri uri) async {
    try {
      final response = await _client.get(uri).timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        String detail = response.reasonPhrase ?? 'Request failed';
        try {
          final body = jsonDecode(response.body);
          if (body is Map<String, dynamic> && body['message'] != null) {
            final msg = body['message'];
            detail = msg is List ? msg.join(', ') : msg.toString();
          }
        } catch (_) {
          // Keep default reason phrase when error body is not JSON
        }
        throw ApiException(detail, statusCode: response.statusCode);
      }

      return jsonDecode(response.body);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        'Connection timed out while contacting $baseUrl.',
      );
    } on FormatException {
      throw const ApiException('Server returned invalid JSON.');
    } catch (error) {
      throw ApiException(
        'Unable to reach server ($baseUrl). Check that BFF is running and API_BASE_URL is correct.',
      );
    }
  }

  void close() {
    _client.close();
  }
}
