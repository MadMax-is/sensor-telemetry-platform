import 'dart:async';
import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../models/telemetry_models.dart';
import '../services/telemetry_api_client.dart';
import '../utils/formatters.dart';
import '../widgets/state_views.dart';
import '../widgets/telemetry_chart.dart';
import 'telemetry_history_screen.dart';

class DeviceDetailScreen extends StatefulWidget {
  const DeviceDetailScreen({
    super.key,
    required this.apiClient,
    required this.initialDevice,
  });

  final TelemetryApiClient apiClient;
  final DeviceSummary initialDevice;

  @override
  State<DeviceDetailScreen> createState() => _DeviceDetailScreenState();
}

class _DeviceDetailScreenState extends State<DeviceDetailScreen> {
  DeviceTelemetryResponse? _telemetry;
  bool _isLoading = true;
  String? _errorMessage;
  bool _autoRefresh = true;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadTelemetry();
    _startTimer();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _refreshTimer?.cancel();
    if (!_autoRefresh) return;
    _refreshTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) {
        _loadTelemetry(silent: true);
      }
    });
  }

  void _toggleAutoRefresh() {
    setState(() {
      _autoRefresh = !_autoRefresh;
    });
    _startTimer();
  }

  Future<void> _loadTelemetry({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final response = await widget.apiClient.fetchDeviceTelemetry(
        widget.initialDevice.deviceId,
        limit: 50,
      );
      if (!mounted) return;
      setState(() {
        _telemetry = response;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (!silent || _telemetry == null) {
          _errorMessage = error.toString();
        }
      });
    }
  }

  void _openHistoryScreen() {
    final telemetry = _telemetry;
    if (telemetry == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TelemetryHistoryScreen(
          device: telemetry.device,
          readings: telemetry.items,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final device = _telemetry?.device ?? widget.initialDevice;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              device.name,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
            ),
            Text(
              device.deviceId,
              style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _autoRefresh ? 'Pause live polling' : 'Resume live polling',
            onPressed: _toggleAutoRefresh,
            icon: Icon(
              _autoRefresh ? Icons.sync_rounded : Icons.sync_disabled_rounded,
              color: _autoRefresh
                  ? const Color(0xFF2DD4BF)
                  : const Color(0xFF64748B),
            ),
          ),
          IconButton(
            tooltip: 'Refresh telemetry',
            onPressed: () => _loadTelemetry(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _buildBody(device),
    );
  }

  Widget _buildBody(DeviceSummary device) {
    if (_isLoading) {
      return const LoadingStateView(message: 'Loading device telemetry...');
    }

    if (_errorMessage != null && _telemetry == null) {
      return ErrorStateView(
        message: _errorMessage!,
        endpointHint: AppConfig.apiBaseUrl,
        onRetry: () => _loadTelemetry(),
      );
    }

    final items = _telemetry?.items ?? const [];
    final latest = items.isNotEmpty ? items.first : null;
    final chronological = items.reversed.toList();

    return RefreshIndicator(
      onRefresh: () => _loadTelemetry(silent: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  device.location,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ),
              StatusBadge(status: device.status),
            ],
          ),
          const SizedBox(height: 12),
          if (device.status == DeviceStatus.offline) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF3E1E22),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF7A343C)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFFF87171),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      latest == null
                          ? 'Device is offline and has not reported telemetry yet.'
                          : 'Device reported offline status at ${formatDateTime(latest.recordedAt)}.',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFFECACA),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: EmptyStateView(
                icon: Icons.timeline_rounded,
                title: 'No Telemetry Data Yet',
                message:
                    'Send a POST /telemetry payload for "${device.deviceId}" or run scripts/simulate.mjs to start streaming readings.',
                actionLabel: 'Check Again',
                onAction: () => _loadTelemetry(),
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    label: 'Temperature',
                    value: '${latest!.temperature.toStringAsFixed(1)} °C',
                    icon: Icons.thermostat_rounded,
                    accent: const Color(0xFFFB923C),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    label: 'Humidity',
                    value: '${latest.humidity.toStringAsFixed(1)} %',
                    icon: Icons.water_drop_rounded,
                    accent: const Color(0xFF38BDF8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Last recorded: ${formatDateTime(latest.recordedAt)} (${formatRelativeTime(latest.recordedAt)})',
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 16),
            TelemetryChart(
              readings: chronological,
              title: 'Temperature Trend',
              unit: '°C',
              lineColor: const Color(0xFFFB923C),
              fillColor: const Color(0x30FB923C),
              valueSelector: (r) => r.temperature,
            ),
            const SizedBox(height: 12),
            TelemetryChart(
              readings: chronological,
              title: 'Humidity Trend',
              unit: '%',
              lineColor: const Color(0xFF38BDF8),
              fillColor: const Color(0x3038BDF8),
              valueSelector: (r) => r.humidity,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Text(
                  'Recent Readings',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _openHistoryScreen,
                  icon: const Icon(Icons.history_rounded, size: 18),
                  label: Text('View All (${items.length})'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...items.take(6).map(
                  (record) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _ReadingRow(record: record),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1F2937)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadingRow extends StatelessWidget {
  const _ReadingRow({required this.record});

  final TelemetryRecord record;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1F2937)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              formatTimestamp(record.recordedAt),
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: Color(0xFFCBD5E1),
              ),
            ),
          ),
          Text(
            '${record.temperature.toStringAsFixed(1)}°C',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFFFB923C),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            '${record.humidity.toStringAsFixed(1)}%',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Color(0xFF38BDF8),
            ),
          ),
          const SizedBox(width: 12),
          StatusBadge(status: record.status, compact: true),
        ],
      ),
    );
  }
}
