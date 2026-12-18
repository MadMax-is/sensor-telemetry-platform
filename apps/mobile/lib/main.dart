import 'package:flutter/material.dart';
import 'screens/device_list_screen.dart';
import 'services/telemetry_api_client.dart';

void main() {
  runApp(const SensorTelemetryApp());
}

class SensorTelemetryApp extends StatefulWidget {
  const SensorTelemetryApp({super.key});

  @override
  State<SensorTelemetryApp> createState() => _SensorTelemetryAppState();
}

class _SensorTelemetryAppState extends State<SensorTelemetryApp> {
  late final TelemetryApiClient _apiClient;

  @override
  void initState() {
    super.initState();
    _apiClient = TelemetryApiClient();
  }

  @override
  void dispose() {
    _apiClient.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF14B8A6),
      brightness: Brightness.dark,
    );

    return MaterialApp(
      title: 'Sensor Telemetry Monitor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFF0B1220),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0B1220),
          foregroundColor: Color(0xFFF1F5F9),
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      home: DeviceListScreen(apiClient: _apiClient),
    );
  }
}
