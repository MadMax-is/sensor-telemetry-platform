import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensor_telemetry_mobile/models/telemetry_models.dart';
import 'package:sensor_telemetry_mobile/widgets/state_views.dart';

void main() {
  testWidgets('StatusBadge renders ONLINE and OFFLINE labels', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              StatusBadge(status: DeviceStatus.online),
              StatusBadge(status: DeviceStatus.offline),
            ],
          ),
        ),
      ),
    );

    expect(find.text('ONLINE'), findsOneWidget);
    expect(find.text('OFFLINE'), findsOneWidget);
  });

  testWidgets('ErrorStateView renders endpoint hint and retry callback', (
    tester,
  ) async {
    var retried = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErrorStateView(
            message: 'Connection timed out',
            endpointHint: 'http://10.0.2.2:3000',
            onRetry: () {
              retried = true;
            },
          ),
        ),
      ),
    );

    expect(find.text('Connection Error'), findsOneWidget);
    expect(find.text('API_BASE_URL: http://10.0.2.2:3000'), findsOneWidget);

    await tester.tap(find.text('Try Again'));
    await tester.pump();

    expect(retried, isTrue);
  });

  testWidgets('EmptyStateView renders title and message', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EmptyStateView(
            icon: Icons.timeline_rounded,
            title: 'No Telemetry Data Yet',
            message: 'Send a POST /telemetry payload to begin.',
          ),
        ),
      ),
    );

    expect(find.text('No Telemetry Data Yet'), findsOneWidget);
    expect(
      find.text('Send a POST /telemetry payload to begin.'),
      findsOneWidget,
    );
  });
}
