import 'dart:async';
import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../models/telemetry_models.dart';
import '../services/telemetry_api_client.dart';
import '../utils/formatters.dart';
import '../widgets/state_views.dart';
import 'device_detail_screen.dart';

class DeviceListScreen extends StatefulWidget {
  const DeviceListScreen({
    super.key,
    required this.apiClient,
  });

  final TelemetryApiClient apiClient;

  @override
  State<DeviceListScreen> createState() => _DeviceListScreenState();
}

class _DeviceListScreenState extends State<DeviceListScreen> {
  List<DeviceSummary> _devices = const [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _autoRefresh = true;
  Timer? _refreshTimer;
  DateTime? _lastUpdatedAt;

  @override
  void initState() {
    super.initState();
    _loadDevices();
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
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        _loadDevices(silent: true);
      }
    });
  }

  void _toggleAutoRefresh() {
    setState(() {
      _autoRefresh = !_autoRefresh;
    });
    _startTimer();
  }

  Future<void> _loadDevices({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final devices = await widget.apiClient.fetchDevices();
      if (!mounted) return;
      setState(() {
        _devices = devices;
        _isLoading = false;
        _errorMessage = null;
        _lastUpdatedAt = DateTime.now();
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (!silent || _devices.isEmpty) {
          _errorMessage = error.toString();
        }
      });
    }
  }

  void _openDeviceDetail(DeviceSummary device) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DeviceDetailScreen(
          apiClient: widget.apiClient,
          initialDevice: device,
        ),
      ),
    ).then((_) {
      if (mounted) _loadDevices(silent: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final onlineCount =
        _devices.where((d) => d.status == DeviceStatus.online).length;
    final offlineCount = _devices.length - onlineCount;

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sensor Monitor',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 19),
            ),
            Text(
              'Telemetry & Device Health',
              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip:
                _autoRefresh ? 'Pause auto-refresh (5s)' : 'Enable auto-refresh (5s)',
            onPressed: _toggleAutoRefresh,
            icon: Icon(
              _autoRefresh ? Icons.sync_rounded : Icons.sync_disabled_rounded,
              color: _autoRefresh
                  ? const Color(0xFF2DD4BF)
                  : const Color(0xFF64748B),
            ),
          ),
          IconButton(
            tooltip: 'Refresh devices',
            onPressed: () => _loadDevices(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _buildBody(onlineCount, offlineCount),
    );
  }

  Widget _buildBody(int onlineCount, int offlineCount) {
    if (_isLoading) {
      return const LoadingStateView(message: 'Fetching sensor fleet...');
    }

    if (_errorMessage != null && _devices.isEmpty) {
      return ErrorStateView(
        message: _errorMessage!,
        endpointHint: AppConfig.apiBaseUrl,
        onRetry: () => _loadDevices(),
      );
    }

    if (_devices.isEmpty) {
      return EmptyStateView(
        icon: Icons.sensors_off_rounded,
        title: 'No Sensors Registered',
        message:
            'No telemetry devices were returned by the BFF yet. Run scripts/simulate.mjs or POST a reading to /telemetry.',
        actionLabel: 'Refresh',
        onAction: () => _loadDevices(),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadDevices(silent: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _SummaryHeader(
            total: _devices.length,
            online: onlineCount,
            offline: offlineCount,
            lastUpdatedAt: _lastUpdatedAt,
            autoRefresh: _autoRefresh,
          ),
          const SizedBox(height: 16),
          ..._devices.map(
            (device) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _DeviceCard(
                device: device,
                onTap: () => _openDeviceDetail(device),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryHeader extends StatelessWidget {
  const _SummaryHeader({
    required this.total,
    required this.online,
    required this.offline,
    required this.lastUpdatedAt,
    required this.autoRefresh,
  });

  final int total;
  final int online;
  final int offline;
  final DateTime? lastUpdatedAt;
  final bool autoRefresh;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _StatPill(
                label: 'Total',
                value: '$total',
                accent: const Color(0xFF38BDF8),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatPill(
                label: 'Online',
                value: '$online',
                accent: const Color(0xFF4ADE80),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatPill(
                label: 'Offline',
                value: '$offline',
                accent: const Color(0xFFF87171),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                'Target: ${AppConfig.apiBaseUrl}',
                style: const TextStyle(
                  fontSize: 11,
                  fontFamily: 'monospace',
                  color: Color(0xFF64748B),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              lastUpdatedAt == null
                  ? ''
                  : '${autoRefresh ? "Auto" : "Manual"} • ${formatTimestamp(lastUpdatedAt)}',
              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1F2937)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.onTap,
  });

  final DeviceSummary device;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasReading =
        device.latestTemperature != null && device.latestHumidity != null;

    return Material(
      color: const Color(0xFF111827),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF1F2937)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          device.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${device.deviceId}  •  ${device.location}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF94A3B8),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(status: device.status, compact: true),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _MiniMetric(
                    icon: Icons.thermostat_rounded,
                    color: const Color(0xFFFB923C),
                    label: 'Temp',
                    value: hasReading
                        ? '${device.latestTemperature!.toStringAsFixed(1)} °C'
                        : '--',
                  ),
                  const SizedBox(width: 18),
                  _MiniMetric(
                    icon: Icons.water_drop_rounded,
                    color: const Color(0xFF38BDF8),
                    label: 'Humidity',
                    value: hasReading
                        ? '${device.latestHumidity!.toStringAsFixed(1)} %'
                        : '--',
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatRelativeTime(device.lastSeenAt),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFCBD5E1),
                        ),
                      ),
                      Text(
                        '${device.readingCount} readings',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: Color(0xFF64748B)),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
