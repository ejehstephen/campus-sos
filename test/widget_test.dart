import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emergency_app/core/models/incident_report.dart';
import 'package:emergency_app/core/services/device_hardware_service.dart';
import 'package:emergency_app/core/services/mock_emergency_service.dart';
import 'package:emergency_app/main.dart';

void main() {
  testWidgets('FUW Welcome screen renders and enters main app shell', (
    WidgetTester tester,
  ) async {
    final service = MockEmergencyService();
    await tester.pumpWidget(FuwEmergencyApp(service: service));

    // Verify FUW Welcome branding & CTA
    expect(find.text('FEDERAL UNIVERSITY WUKARI'), findsOneWidget);
    expect(find.text('TAP TO REPORT EMERGENCY'), findsOneWidget);
    expect(find.text('Login with Matric No. / Staff ID'), findsOneWidget);

    // Tap primary CTA to enter authenticated emergency session
    await tester.tap(find.text('TAP TO REPORT EMERGENCY'));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();

    // Verify Home / Instant SOS screen is displayed
    expect(find.text('Home / Instant SOS'), findsOneWidget);
    expect(find.text('SOS'), findsOneWidget);
    expect(find.text('Live FUW Campus Location'), findsOneWidget);

    // Navigate to Directory tab
    await tester.tap(find.text('Directory'));
    await tester.pump();
    expect(find.text('Incident Logs & Directory'), findsOneWidget);
    expect(find.text('FUW Campus Security Control'), findsOneWidget);

    // Navigate to Profile tab
    await tester.tap(find.text('Profile'));
    await tester.pump();
    expect(find.text('Profile & Safety'), findsOneWidget);
    expect(find.text('Log Out'), findsOneWidget);
  });

  testWidgets('Report & Evidence screen submits alert and opens Live Tracking', (
    WidgetTester tester,
  ) async {
    final service = MockEmergencyService();
    await tester.runAsync(
      () => service.signIn(idNumber: 'FUW/SCI/21/0482', password: 'password'),
    );

    await tester.pumpWidget(FuwEmergencyApp(service: service));
    await tester.pump();

    // Navigate to Report tab
    await tester.tap(find.text('Report'));
    await tester.pump();
    expect(find.text('Report & Evidence'), findsOneWidget);
    expect(find.text('SUBMIT EMERGENCY ALERT'), findsOneWidget);

    // Scroll to and tap submit button
    await tester.ensureVisible(find.text('SUBMIT EMERGENCY ALERT'));
    await tester.tap(find.text('SUBMIT EMERGENCY ALERT'));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 400));

    // Should navigate to Live Tracking screen
    expect(find.text('Real-Time Dispatch Tracking'), findsOneWidget);
    expect(find.text('Dispatch Timeline'), findsOneWidget);
    expect(find.text('Report Sent'), findsOneWidget);

    // Clean up timers from MockEmergencyService
    service.dispose();
  });

  test('MockEmergencyService deduplicates rapid submissions with same clientRequestId', () async {
    final service = MockEmergencyService();
    await service.signIn(idNumber: 'FUW/SCI/21/0482', password: 'password');
    service.updatePermissions(
      service.permissions.copyWith(locationGranted: false),
    );
    final initialCount = service.incidentHistory.length;

    final results = await Future.wait([
      service.submitIncidentReport(
        category: IncidentCategory.security,
        manualLocationLabel: 'Science Block B, Room 204',
        clientRequestId: 'req-dedup-1',
      ),
      service.submitIncidentReport(
        category: IncidentCategory.security,
        manualLocationLabel: 'Science Block B, Room 204',
        clientRequestId: 'req-dedup-1',
      ),
    ]);

    expect(results[0].id, results[1].id);
    expect(service.incidentHistory.length, initialCount + 1);
    expect(results[0].locationName, 'Science Block B, Room 204');
    expect(results[0].isLocationApproximate, isTrue);

    service.dispose();
  });

  testWidgets('Report screen prevents double-submit on rapid taps', (
    WidgetTester tester,
  ) async {
    final service = MockEmergencyService();
    await tester.runAsync(
      () => service.signIn(idNumber: 'FUW/SCI/21/0482', password: 'password'),
    );
    final initialCount = service.incidentHistory.length;

    await tester.pumpWidget(FuwEmergencyApp(service: service));
    await tester.pump();

    await tester.tap(find.text('Report'));
    await tester.pump();

    // Enter manual landmark fallback
    await tester.enterText(
      find.byType(TextField).first,
      'Prof. Okogbaa Library 2nd Floor',
    );
    await tester.ensureVisible(find.text('SUBMIT EMERGENCY ALERT'));

    // First tap enters loading state and disables button
    await tester.tap(find.text('SUBMIT EMERGENCY ALERT'));
    await tester.pump();
    expect(find.text('DISPATCHING ALERT...'), findsOneWidget);

    // Second rapid tap while sending must not create a duplicate report
    await tester.tap(find.text('DISPATCHING ALERT...'));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 400));

    expect(service.incidentHistory.length, initialCount + 1);
    expect(
      service.incidentHistory.first.locationName,
      'Prof. Okogbaa Library 2nd Floor',
    );

    service.dispose();
  });

  test('Offline submission queues locally, persists outbox, and syncs on reconnect', () async {
    final hardware = SimulatedDeviceHardwareService(simulatedOnline: false);
    final service = MockEmergencyService(hardware: hardware);
    await service.signIn(idNumber: 'FUW/SCI/21/0482', password: 'password');

    final report = await service.submitIncidentReport(
      category: IncidentCategory.medical,
      manualLocationLabel: 'Hostel B Room 12',
      photoLabels: const ['photo1.jpg'],
      hasVoiceNote: true,
      voiceNoteDurationSeconds: 15,
    );

    expect(report.status, IncidentStatus.queuedOffline);
    expect(service.isOnline, isFalse);
    expect(service.queuedOfflineCount, 1);

    final outbox = await hardware.loadOfflineOutbox();
    expect(outbox.length, 1);

    final smsSent = await service.sendEmergencySmsFallback(report: report);
    expect(smsSent, isTrue);

    // Simulate connection returning and verify sync
    hardware.simulatedOnline = true;
    final syncedCount = await service.syncOfflineQueue();
    expect(syncedCount, 1);
    expect(service.queuedOfflineCount, 0);
    expect(service.incidentHistory.first.status, IncidentStatus.pending);

    final outboxAfter = await hardware.loadOfflineOutbox();
    expect(outboxAfter, isEmpty);

    service.dispose();
  });

  testWidgets('Offline banner shows fallback Call & SMS options on Home SOS', (
    WidgetTester tester,
  ) async {
    final hardware = SimulatedDeviceHardwareService(simulatedOnline: false);
    final service = MockEmergencyService(hardware: hardware);
    await tester.runAsync(
      () => service.signIn(idNumber: 'FUW/SCI/21/0482', password: 'password'),
    );

    await tester.pumpWidget(FuwEmergencyApp(service: service));
    await tester.pump();
    await tester.pump();

    expect(
      find.text('No internet connection — report queued & quick fallback options ready'),
      findsOneWidget,
    );
    expect(find.text('Call Security'), findsOneWidget);
    expect(find.text('Call Clinic'), findsOneWidget);
    expect(find.text('Call Fire'), findsOneWidget);
    expect(find.text('Send via SMS'), findsOneWidget);

    service.dispose();
  });

  test('Live GPS stream updates street/place name and coordinates', () async {
    final controller = StreamController<GpsCoordinates>();
    final hardware = SimulatedDeviceHardwareService(
      positionStream: controller.stream,
      onReverseGeocode: (lat, lng) async => 'Wukari-Takum Rd, FUW Main Gate',
    );
    final service = MockEmergencyService(hardware: hardware);
    service.startLocationTracking();

    controller.add(
      GpsCoordinates(
        latitude: 7.8469,
        longitude: 9.7736,
        accuracyMeters: 6.0,
        timestamp: DateTime.now(),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(service.currentLocation.name, 'Wukari-Takum Rd, FUW Main Gate');
    expect(service.currentLocation.latitude, 7.8469);
    expect(service.currentLocation.longitude, 9.7736);

    service.dispose();
    await controller.close();
  });
}
