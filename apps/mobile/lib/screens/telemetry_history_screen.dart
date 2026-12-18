import 'package:flutter/material.dart';
import '../models/telemetry_models.dart';
import '../utils/formatters.dart';
import '../widgets/state_views.dart';

enum _StatusFilter { all, online, offline }

class TelemetryHistoryScreen extends StatefulWidget {
  const TelemetryHistoryScreen({
    super.key,
    required this.device,
    required this.readings,
  });

  final DeviceSummary device;
  final List<TelemetryRecord> readings;

  @override
  State<TelemetryHistoryScreen> createState() => _TelemetryHistoryScreenState();
}

class _TelemetryHistoryScreenState extends State<TelemetryHistoryScreen> {
  _StatusFilter _filter = _StatusFilter.all;

  @override
  Widget build(BuildContext context) {
    final filtered = widget.readings.where((record) {
      switch (_filter) {
        case _StatusFilter.all:
          return true;
        case _StatusFilter.online:
          return record.status == DeviceStatus.online;
        case _StatusFilter.offline:
          return record.status == DeviceStatus.offline;
      }
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Telemetry History',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
            ),
            Text(
              '${widget.device.name} (${widget.device.deviceId})',
              style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Row(
              children: [
                _FilterChip(
                  label: 'All (${widget.readings.length})',
                  selected: _filter == _StatusFilter.all,
                  onTap: () => setState(() => _filter = _StatusFilter.all),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Online',
                  selected: _filter == _StatusFilter.online,
                  onTap: () => setState(() => _filter = _StatusFilter.online),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Offline',
                  selected: _filter == _StatusFilter.offline,
                  onTap: () => setState(() => _filter = _StatusFilter.offline),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const EmptyStateView(
                    icon: Icons.filter_list_off_rounded,
                    title: 'No Matching Logs',
                    message:
                        'No telemetry records match the selected status filter.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final record = filtered[index];
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF111827),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF1F2937)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    formatDateTime(record.recordedAt),
                                    style: const TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 12,
                                      color: Color(0xFFCBD5E1),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Temp ${record.temperature.toStringAsFixed(1)} °C  •  Humidity ${record.humidity.toStringAsFixed(1)} %',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            StatusBadge(status: record.status, compact: true),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}
