import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/emergency_contact.dart';
import '../models/incident_report.dart';
import 'device_hardware_service.dart';
import 'emergency_service.dart';

/// Realistic in-memory mock implementation of [EmergencyService] for Federal University Wukari.
/// Simulates network latency, FUW campus GPS coordinates, and live dispatch progression,
/// while delegating device sensors/actions to [DeviceHardwareService].
class MockEmergencyService extends EmergencyService {
  MockEmergencyService({DeviceHardwareService? hardware})
      : _hardware = hardware ?? SimulatedDeviceHardwareService() {
    _seedInitialData();
    unawaited(_restoreOutbox());
  }

  final DeviceHardwareService _hardware;

  @override
  DeviceHardwareService get hardware => _hardware;

  static const List<CampusLocation> _fuwLocations = [
    CampusLocation(
      name: 'Faculty of Pure & Applied Sciences, FUW',
      latitude: 7.8446,
      longitude: 9.7768,
    ),
    CampusLocation(
      name: 'FUW Senate & Admin Complex',
      latitude: 7.8452,
      longitude: 9.7751,
    ),
    CampusLocation(
      name: 'University Health Center (FUW Clinic)',
      latitude: 7.8431,
      longitude: 9.7780,
    ),
    CampusLocation(
      name: 'New Male Hostel Block B, FUW',
      latitude: 7.8424,
      longitude: 9.7743,
    ),
    CampusLocation(
      name: 'Prof. Geoffrey Okogbaa Library, FUW',
      latitude: 7.8449,
      longitude: 9.7760,
    ),
    CampusLocation(
      name: 'FUW Main Security Gate',
      latitude: 7.8468,
      longitude: 9.7735,
    ),
  ];

  AppUser? _currentUser;
  PermissionStatusState _permissions = const PermissionStatusState();
  CampusLocation? _liveLocation;
  CampusLocation? _lastKnownLocation;
  int _locationIndex = 0;
  final List<IncidentReport> _incidentHistory = [];
  final List<EmergencyContact> _emergencyContacts = [];
  final List<AppNotification> _notifications = [];
  IncidentReport? _activeIncident;
  bool _isBusy = false;
  bool _isOnline = true;
  Timer? _reconnectTimer;
  StreamSubscription<GpsCoordinates>? _locationSub;
  double? _lastGeocodeLat;
  double? _lastGeocodeLng;
  DateTime? _lastGeocodeAt;
  final Map<String, Timer> _progressionTimers = {};
  final Map<String, Future<IncidentReport>> _inFlightSubmissions = {};
  final Map<String, IncidentReport> _completedSubmissions = {};

  @override
  AppUser? get currentUser => _currentUser;

  @override
  PermissionStatusState get permissions => _permissions;

  @override
  CampusLocation get currentLocation => _liveLocation ?? _fuwLocations[_locationIndex];

  @override
  List<IncidentReport> get incidentHistory =>
      List.unmodifiable(_incidentHistory);

  @override
  List<EmergencyContact> get emergencyContacts =>
      List.unmodifiable(_emergencyContacts);

  @override
  List<AppNotification> get notifications =>
      List.unmodifiable(_notifications);

  @override
  int get unreadNotificationCount =>
      _notifications.where((n) => !n.isRead).length;

  @override
  IncidentReport? get activeIncident => _activeIncident;

  @override
  bool get isBusy => _isBusy;

  @override
  bool get isOnline => _isOnline;

  @override
  int get queuedOfflineCount => _incidentHistory
      .where((r) => r.status == IncidentStatus.queuedOffline)
      .length;

  void _seedInitialData() {
    _emergencyContacts.addAll(const [
      EmergencyContact(
        id: 'ec-1',
        title: 'FUW Campus Security Control',
        subtitle: '24/7 Rapid Patrol & Gate Command',
        phoneNumber: '+234 803 451 2201',
        unitTag: 'SECURITY',
        icon: Icons.local_police_rounded,
      ),
      EmergencyContact(
        id: 'ec-2',
        title: 'FUW University Health Clinic',
        subtitle: 'Emergency Triage & Campus Ambulance',
        phoneNumber: '+234 806 912 4480',
        unitTag: 'MEDICAL',
        icon: Icons.local_hospital_rounded,
      ),
      EmergencyContact(
        id: 'ec-3',
        title: 'FUW Fire & Safety Marshal',
        subtitle: 'Fire Response & Lab Hazard Unit',
        phoneNumber: '+234 809 334 7712',
        unitTag: 'FIRE',
        icon: Icons.fire_truck_rounded,
      ),
      EmergencyContact(
        id: 'ec-4',
        title: 'Student Affairs & Admin Desk',
        subtitle: 'Dean of Students / Incident Escalation',
        phoneNumber: '+234 812 778 9034',
        unitTag: 'ADMIN',
        icon: Icons.admin_panel_settings_rounded,
        isAvailable24x7: false,
      ),
    ]);

    final now = DateTime.now();
    _incidentHistory.addAll([
      IncidentReport(
        id: 'FUW-2026-0149',
        category: IncidentCategory.security,
        status: IncidentStatus.pending,
        locationName: 'Hostel C, FUW',
        latitude: 7.8439,
        longitude: 9.7748,
        createdAt: now.subtract(const Duration(minutes: 2)),
        description:
            'Urgent security distress trigger near Hostel C main stairwell; student reported suspicious intruder.',
        photoLabels: const ['Hostel_C_Gate.jpg', 'Stairwell_West.jpg'],
        hasVoiceNote: true,
        voiceNoteDurationSeconds: 18,
        responderUnit: 'Patrol Alpha-1 (Campus Security)',
        responderName: 'Insp. Ibrahim Adamu',
        responderPhone: '+234 803 451 2201',
        etaMinutes: 3,
        isInstantSos: true,
        steps: _buildStepsForStatus(
          IncidentStatus.pending,
          now.subtract(const Duration(minutes: 2)),
        ),
      ),
      IncidentReport(
        id: 'FUW-2026-0142',
        category: IncidentCategory.medical,
        status: IncidentStatus.resolved,
        locationName: 'Prof. Geoffrey Okogbaa Library, FUW',
        latitude: 7.8449,
        longitude: 9.7760,
        createdAt: now.subtract(const Duration(days: 2, hours: 3)),
        description: 'Student fainted on 2nd floor reading hall; clinic ambulance dispatched.',
        responderUnit: 'FUW Medical Rapid Unit',
        responderName: 'Nurse Fatima Bello',
        responderPhone: '+234 806 912 4480',
        steps: _buildStepsForStatus(
          IncidentStatus.resolved,
          now.subtract(const Duration(days: 2, hours: 3)),
        ),
      ),
      IncidentReport(
        id: 'FUW-2026-0138',
        category: IncidentCategory.security,
        status: IncidentStatus.acknowledged,
        locationName: 'New Male Hostel Block B, FUW',
        latitude: 7.8424,
        longitude: 9.7743,
        createdAt: now.subtract(const Duration(hours: 5)),
        description: 'Suspicious movement reported near perimeter fence.',
        responderUnit: 'Patrol Alpha-2',
        responderName: 'Sgt. Musa Danjuma',
        responderPhone: '+234 803 451 2201',
        etaMinutes: 4,
        steps: _buildStepsForStatus(
          IncidentStatus.acknowledged,
          now.subtract(const Duration(hours: 5)),
        ),
      ),
      IncidentReport(
        id: 'FUW-2026-0129',
        category: IncidentCategory.fire,
        status: IncidentStatus.resolved,
        locationName: 'Chemistry Lab Wing, Pure & Applied Sciences',
        latitude: 7.8446,
        longitude: 9.7768,
        createdAt: now.subtract(const Duration(days: 6)),
        description: 'Minor electrical spark in fume hood; power isolated safely.',
        responderUnit: 'FUW Fire Marshal Unit',
        responderName: 'Officer Caleb Yakubu',
        responderPhone: '+234 809 334 7712',
        steps: _buildStepsForStatus(
          IncidentStatus.resolved,
          now.subtract(const Duration(days: 6)),
        ),
      ),
    ]);

    _notifications.addAll([
      AppNotification(
        id: 'notif-1',
        title: 'Security En Route — ETA 3 mins',
        message:
            'Officer Yusuf (FUW Patrol 2) is on the way to Faculty of Science, Block B.',
        category: NotificationCategory.emergency,
        createdAt: now.subtract(const Duration(minutes: 2)),
        isRead: false,
        isLive: true,
        incidentId: 'FUW-2026-0149',
      ),
      AppNotification(
        id: 'notif-2',
        title: 'Weather / Safety Notice',
        message:
            'Heavy rain expected this evening. Use covered walkways near Faculty of Science.',
        category: NotificationCategory.safety,
        createdAt: now.subtract(const Duration(hours: 1)),
        isRead: false,
      ),
      AppNotification(
        id: 'notif-3',
        title: 'Medical Emergency Resolved',
        message:
            'Your report at Prof. Geoffrey Okogbaa Library has been marked RESOLVED.',
        category: NotificationCategory.updates,
        createdAt: now.subtract(const Duration(days: 1, hours: 2)),
        isRead: true,
        isResolvedBadge: true,
        incidentId: 'FUW-2026-0142',
      ),
      AppNotification(
        id: 'notif-4',
        title: 'Campus Security Drill',
        message:
            'Scheduled fire & safety drill at Hostel C tomorrow at 10:00 AM.',
        category: NotificationCategory.safety,
        createdAt: now.subtract(const Duration(days: 2)),
        isRead: true,
      ),
    ]);
  }

  void _setBusy(bool value) {
    _isBusy = value;
    notifyListeners();
  }

  @override
  Future<AppUser> signIn({
    required String idNumber,
    required String password,
  }) async {
    _setBusy(true);
    await Future<void>.delayed(const Duration(milliseconds: 650));

    final normalized = idNumber.trim().toUpperCase();
    final isSecurity = normalized.startsWith('FUW/SEC') ||
        normalized.contains('SEC') ||
        normalized.contains('RESPONDER');
    final isStaff =
        !isSecurity && (normalized.startsWith('FUW/STF') || normalized.contains('STAFF'));

    _currentUser = AppUser(
      id: 'usr-${normalized.hashCode.abs()}',
      fullName: isSecurity
          ? 'Insp. Ibrahim Adamu'
          : isStaff
              ? 'Dr. Amina Ibrahim'
              : 'Ejeh Stephen',
      idNumber: normalized.isEmpty ? 'FUW/SCI/21/0482' : normalized,
      department: isSecurity
          ? 'FUW Campus Security Control'
          : isStaff
              ? 'Security & Safety Directorate'
              : 'Computer Science',
      role: isSecurity
          ? UserRole.security
          : isStaff
              ? UserRole.staff
              : UserRole.student,
      phoneNumber: isSecurity ? '+234 803 451 2201' : '+234 803 789 4512',
      emergencyContactName: 'Grace Ejeh (Next of Kin)',
      emergencyContactPhone: '+234 805 234 8891',
      isVerified: true,
    );

    _setBusy(false);
    return _currentUser!;
  }

  @override
  Future<AppUser> register({
    required String fullName,
    required String idNumber,
    required String department,
    required UserRole role,
    required String password,
  }) async {
    _setBusy(true);
    await Future<void>.delayed(const Duration(milliseconds: 750));

    _currentUser = AppUser(
      id: 'usr-${DateTime.now().millisecondsSinceEpoch}',
      fullName: fullName.trim(),
      idNumber: idNumber.trim().toUpperCase(),
      department: department.trim(),
      role: role,
      phoneNumber: '+234 800 000 0000',
      emergencyContactName: 'Not set',
      emergencyContactPhone: 'Not set',
      isVerified: true,
    );

    _setBusy(false);
    return _currentUser!;
  }

  @override
  Future<void> signOut() async {
    stopLocationTracking();
    _cancelAllProgressionTimers();
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _currentUser = null;
    _activeIncident = null;
    notifyListeners();
  }

  @override
  Future<bool> checkConnectivity() async {
    final online = await _hardware.hasInternetConnection();
    if (_isOnline != online) {
      _isOnline = online;
      notifyListeners();
    }
    if (online && queuedOfflineCount > 0) {
      await syncOfflineQueue();
    }
    return _isOnline;
  }

  Future<void> _restoreOutbox() async {
    final stored = await _hardware.loadOfflineOutbox();
    if (stored.isEmpty) return;
    var added = false;
    for (final item in stored) {
      final report = IncidentReport.fromJson(item);
      if (report.id.isNotEmpty &&
          !_incidentHistory.any((existing) => existing.id == report.id)) {
        _incidentHistory.insert(0, report);
        _activeIncident ??= report;
        added = true;
      }
    }
    if (added) {
      notifyListeners();
      _startReconnectWatcher();
    }
  }

  Future<void> _persistOutbox() async {
    final queued = _incidentHistory
        .where((r) => r.status == IncidentStatus.queuedOffline)
        .map((r) => r.toJson())
        .toList();
    await _hardware.saveOfflineOutbox(queued);
  }

  void _startReconnectWatcher() {
    if (queuedOfflineCount == 0) return;
    _reconnectTimer ??= Timer.periodic(const Duration(seconds: 8), (timer) async {
      if (queuedOfflineCount == 0) {
        timer.cancel();
        _reconnectTimer = null;
        return;
      }
      final online = await _hardware.hasInternetConnection();
      if (online) {
        await syncOfflineQueue();
      }
    });
  }

  @override
  Future<int> syncOfflineQueue() async {
    final online = await _hardware.hasInternetConnection();
    _isOnline = online;
    if (!online) {
      notifyListeners();
      return 0;
    }

    var syncedCount = 0;
    for (var i = 0; i < _incidentHistory.length; i++) {
      final item = _incidentHistory[i];
      if (item.status != IncidentStatus.queuedOffline) continue;

      final syncedAt = DateTime.now();
      final updated = item.copyWith(
        status: IncidentStatus.pending,
        steps: _buildStepsForStatus(IncidentStatus.pending, syncedAt),
      );
      _incidentHistory[i] = updated;
      if (_activeIncident?.id == updated.id) {
        _activeIncident = updated;
      }
      _notifications.insert(
        0,
        AppNotification(
          id: 'notif-sync-${syncedAt.millisecondsSinceEpoch}-$i',
          title: 'Queued Alert Synced • ${updated.locationName}',
          message:
              'Connection restored. ${updated.id} & GPS sent to FUW Security.',
          category: NotificationCategory.updates,
          createdAt: syncedAt,
          isRead: false,
          isLive: true,
          incidentId: updated.id,
        ),
      );
      _startLiveProgression(updated.id);
      syncedCount++;
    }

    if (syncedCount > 0) {
      await _persistOutbox();
      _reconnectTimer?.cancel();
      _reconnectTimer = null;
    }
    notifyListeners();
    return syncedCount;
  }

  @override
  Future<bool> sendEmergencySmsFallback({
    IncidentCategory category = IncidentCategory.security,
    IncidentReport? report,
    String? manualLocationLabel,
  }) async {
    final user = _currentUser;
    final loc = report != null
        ? CampusLocation(
            name: report.locationName,
            latitude: report.latitude,
            longitude: report.longitude,
          )
        : currentLocation;
    final label = (manualLocationLabel != null &&
            manualLocationLabel.trim().isNotEmpty)
        ? manualLocationLabel.trim()
        : loc.name;
    final timestamp = (report?.createdAt ?? DateTime.now()).toIso8601String();
    final who = user != null ? '${user.fullName} (${user.idNumber})' : 'FUW User';
    final cat = (report?.category ?? category).displayName;
    final mapsLink =
        'https://maps.google.com/?q=${loc.latitude.toStringAsFixed(5)},${loc.longitude.toStringAsFixed(5)}';
    final body =
        'FUW SOS [$cat]\nFrom: $who\nLoc: $label\nGPS: $mapsLink\nTime: $timestamp';
    final phone = report?.responderPhone ?? _responderPhoneFor(category);
    return _hardware.sendSms(phoneNumber: phone, body: body);
  }
  @override
  void startLocationTracking() {
    if (_locationSub != null || !_permissions.locationGranted) return;
    _locationSub = _hardware.watchCoordinates().listen((coords) {
      unawaited(_applyLiveCoordinates(coords));
    });
  }

  @override
  void stopLocationTracking() {
    _locationSub?.cancel();
    _locationSub = null;
  }

  Future<void> _applyLiveCoordinates(GpsCoordinates coords) async {
    final resolvedTime = coords.timestamp ?? DateTime.now();
    final name = await _resolveLocationName(
      coords.latitude,
      coords.longitude,
      isLastKnown: coords.isLastKnown,
    );
    _liveLocation = CampusLocation(
      name: name,
      latitude: coords.latitude,
      longitude: coords.longitude,
      accuracyMeters: coords.accuracyMeters,
      timestamp: resolvedTime,
      isLastKnown: coords.isLastKnown,
    );
    _lastKnownLocation = _liveLocation;
    notifyListeners();
  }

  Future<String> _resolveLocationName(
    double latitude,
    double longitude, {
    required bool isLastKnown,
  }) async {
    final now = DateTime.now();
    final movedFarEnough = _lastGeocodeLat == null ||
        _lastGeocodeLng == null ||
        _distanceMeters(
              _lastGeocodeLat!,
              _lastGeocodeLng!,
              latitude,
              longitude,
            ) >=
            35;
    final cooledDown = _lastGeocodeAt == null ||
        now.difference(_lastGeocodeAt!) >= const Duration(seconds: 15);

    if (_isOnline && movedFarEnough && cooledDown) {
      _lastGeocodeLat = latitude;
      _lastGeocodeLng = longitude;
      _lastGeocodeAt = now;
      final geocoded = await _hardware.reverseGeocode(
        latitude: latitude,
        longitude: longitude,
      );
      if (geocoded != null && geocoded.trim().isNotEmpty) {
        return geocoded.trim();
      }
    } else if (_liveLocation != null &&
        !movedFarEnough &&
        _liveLocation!.name.isNotEmpty) {
      return _liveLocation!.name;
    }

    // Fallback to nearest FUW campus landmark if within ~400m.
    CampusLocation? nearest;
    double nearestDist = double.infinity;
    for (final loc in _fuwLocations) {
      final d = _distanceMeters(latitude, longitude, loc.latitude, loc.longitude);
      if (d < nearestDist) {
        nearestDist = d;
        nearest = loc;
      }
    }
    if (nearest != null && nearestDist <= 400) {
      return 'Near ${nearest.name}';
    }

    return isLastKnown
        ? 'Last-Known GPS Position (FUW Sector)'
        : 'Current GPS Position (FUW Sector)';
  }

  static double _distanceMeters(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadius = 6371000.0;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLon = (lon2 - lon1) * math.pi / 180;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  @override
  Future<CampusLocation> refreshCampusLocation() async {
    final coords = await _hardware.getCurrentCoordinates();
    if (coords == null) {
      _permissions = _permissions.copyWith(locationGranted: false);
      notifyListeners();
      throw StateError(
        'Unable to acquire GPS fix. You can retry or enter a manual campus location.',
      );
    }
    _permissions = _permissions.copyWith(locationGranted: true);

    final resolvedTime = coords.timestamp ?? DateTime.now();
    final isSimulated = coords.latitude == 7.8446 && coords.longitude == 9.7768;
    if (isSimulated) {
      _locationIndex = (_locationIndex + 1) % _fuwLocations.length;
      final preset = _fuwLocations[_locationIndex];
      _liveLocation = CampusLocation(
        name: preset.name,
        latitude: preset.latitude,
        longitude: preset.longitude,
        accuracyMeters: coords.accuracyMeters ?? 8.5,
        timestamp: resolvedTime,
        isLastKnown: coords.isLastKnown,
      );
    } else {
      final placeName = await _resolveLocationName(
        coords.latitude,
        coords.longitude,
        isLastKnown: coords.isLastKnown,
      );
      _liveLocation = CampusLocation(
        name: placeName,
        latitude: coords.latitude,
        longitude: coords.longitude,
        accuracyMeters: coords.accuracyMeters,
        timestamp: resolvedTime,
        isLastKnown: coords.isLastKnown,
      );
    }
    _lastKnownLocation = _liveLocation;
    startLocationTracking();
    notifyListeners();
    return currentLocation;
  }

  @override
  Future<IncidentReport> triggerInstantSos({
    IncidentCategory category = IncidentCategory.security,
  }) async {
    return submitIncidentReport(
      category: category,
      description: 'Instant SOS emergency trigger activated from campus mobile app.',
      isInstantSos: true,
    );
  }

  @override
  Future<IncidentReport> submitIncidentReport({
    required IncidentCategory category,
    String? description,
    List<String> photoLabels = const [],
    bool hasVoiceNote = false,
    int voiceNoteDurationSeconds = 0,
    String? manualLocationLabel,
    String? clientRequestId,
    bool isInstantSos = false,
  }) async {
    if (clientRequestId != null) {
      final completed = _completedSubmissions[clientRequestId];
      if (completed != null) return completed;
      final inFlight = _inFlightSubmissions[clientRequestId];
      if (inFlight != null) return inFlight;
    }

    final future = _performSubmitIncidentReport(
      category: category,
      description: description,
      photoLabels: photoLabels,
      hasVoiceNote: hasVoiceNote,
      voiceNoteDurationSeconds: voiceNoteDurationSeconds,
      manualLocationLabel: manualLocationLabel,
      isInstantSos: isInstantSos,
    );

    if (clientRequestId != null) {
      _inFlightSubmissions[clientRequestId] = future;
    }

    try {
      final report = await future;
      if (clientRequestId != null) {
        _completedSubmissions[clientRequestId] = report;
      }
      return report;
    } finally {
      if (clientRequestId != null) {
        _inFlightSubmissions.remove(clientRequestId);
      }
    }
  }

  Future<IncidentReport> _performSubmitIncidentReport({
    required IncidentCategory category,
    String? description,
    List<String> photoLabels = const [],
    bool hasVoiceNote = false,
    int voiceNoteDurationSeconds = 0,
    String? manualLocationLabel,
    bool isInstantSos = false,
  }) async {
    _setBusy(true);
    try {
      final online = await _hardware.hasInternetConnection();
      _isOnline = online;

      if (online) {
        await Future<void>.delayed(const Duration(milliseconds: 700));
      }

      final now = DateTime.now();
      final id =
          'FUW-2026-${(150 + _incidentHistory.length).toString().padLeft(4, '0')}';

      final hasLiveGps = _permissions.locationGranted && _liveLocation != null;
      final fallbackLoc = _lastKnownLocation ??
          const CampusLocation(
            name: 'FUW Campus (Approximate Zone)',
            latitude: 7.8444,
            longitude: 9.7764,
          );
      final baseLoc = hasLiveGps
          ? currentLocation
          : (_permissions.locationGranted ? currentLocation : fallbackLoc);

      final trimmedManual = manualLocationLabel?.trim();
      final resolvedLocationName =
          (trimmedManual != null && trimmedManual.isNotEmpty)
              ? trimmedManual
              : baseLoc.name;
      final isApprox = !hasLiveGps && !_permissions.locationGranted ||
          baseLoc.isLastKnown;

      final status =
          online ? IncidentStatus.pending : IncidentStatus.queuedOffline;

      final report = IncidentReport(
        id: id,
        category: category,
        status: status,
        locationName: resolvedLocationName,
        latitude: baseLoc.latitude,
        longitude: baseLoc.longitude,
        locationAccuracyMeters: baseLoc.accuracyMeters,
        locationTimestamp: baseLoc.timestamp ?? now,
        isLocationApproximate: isApprox,
        createdAt: now,
        description: (description == null || description.trim().isEmpty)
            ? null
            : description.trim(),
        photoLabels: List<String>.from(photoLabels),
        hasVoiceNote: hasVoiceNote,
        voiceNoteDurationSeconds: voiceNoteDurationSeconds,
        responderUnit: _responderUnitFor(category),
        responderName: _responderNameFor(category),
        responderPhone: _responderPhoneFor(category),
        etaMinutes: 5,
        isInstantSos: isInstantSos,
        steps: _buildStepsForStatus(status, now),
      );

      _incidentHistory.insert(0, report);
      _activeIncident = report;
      _notifications.insert(
        0,
        AppNotification(
          id: 'notif-${now.millisecondsSinceEpoch}',
          title: online
              ? (isInstantSos
                  ? 'SOS Alert Dispatched • $resolvedLocationName'
                  : '${category.displayName} Reported')
              : 'Report Queued Offline • $resolvedLocationName',
          message: online
              ? '${report.responderUnit ?? "FUW Rapid Response"} assigned (${report.id}).'
              : 'No internet — ${report.id} saved locally & will auto-sync on reconnect.',
          category: NotificationCategory.emergency,
          createdAt: now,
          isRead: false,
          isLive: true,
          incidentId: report.id,
        ),
      );

      if (online) {
        _startLiveProgression(report.id);
      } else {
        await _persistOutbox();
        _startReconnectWatcher();
      }
      return report;
    } finally {
      _setBusy(false);
    }
  }

  @override
  Future<IncidentReport?> refreshIncidentStatus(String incidentId) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final idx = _incidentHistory.indexWhere((e) => e.id == incidentId);
    if (idx == -1) return null;
    notifyListeners();
    return _incidentHistory[idx];
  }

  @override
  Future<void> cancelIncident(String incidentId) async {
    _progressionTimers[incidentId]?.cancel();
    _progressionTimers.remove(incidentId);

    final idx = _incidentHistory.indexWhere((e) => e.id == incidentId);
    if (idx != -1) {
      final existing = _incidentHistory[idx];
      final updated = existing.copyWith(
        status: IncidentStatus.cancelled,
        etaMinutes: 0,
        steps: [
          ...existing.steps.where((s) => s.isCompleted),
          IncidentStatusStep(
            title: 'Alert Cancelled',
            subtitle: 'Marked as accidental or resolved by reporter',
            isCompleted: true,
            isCurrent: true,
            timestamp: DateTime.now(),
          ),
        ],
      );
      _incidentHistory[idx] = updated;
      if (_activeIncident?.id == incidentId) {
        _activeIncident = updated;
      }
      notifyListeners();
    }
  }

  @override
  Future<IncidentReport?> acknowledgeIncident(String incidentId) async {
    _progressionTimers[incidentId]?.cancel();
    _progressionTimers.remove(incidentId);

    final idx = _incidentHistory.indexWhere((e) => e.id == incidentId);
    if (idx == -1) return null;

    final existing = _incidentHistory[idx];
    if (existing.status == IncidentStatus.cancelled ||
        existing.status == IncidentStatus.resolved) {
      return existing;
    }

    final updated = existing.copyWith(
      status: IncidentStatus.acknowledged,
      etaMinutes: existing.etaMinutes ?? 4,
      steps: _buildStepsForStatus(
        IncidentStatus.acknowledged,
        existing.createdAt,
      ),
    );
    _incidentHistory[idx] = updated;
    if (_activeIncident?.id == incidentId) {
      _activeIncident = updated;
    }

    _notifications.insert(
      0,
      AppNotification(
        id: 'notif-${DateTime.now().millisecondsSinceEpoch}-ack',
        title: 'Incident Acknowledged • ${updated.id}',
        message:
            '${updated.responderUnit ?? "FUW Security"} acknowledged alert at ${updated.locationName}.',
        category: NotificationCategory.updates,
        createdAt: DateTime.now(),
        isRead: false,
        incidentId: updated.id,
      ),
    );

    notifyListeners();
    return updated;
  }

  @override
  Future<IncidentReport?> dispatchPatrol(String incidentId) async {
    _progressionTimers[incidentId]?.cancel();
    _progressionTimers.remove(incidentId);

    final idx = _incidentHistory.indexWhere((e) => e.id == incidentId);
    if (idx == -1) return null;

    final existing = _incidentHistory[idx];
    if (existing.status == IncidentStatus.cancelled ||
        existing.status == IncidentStatus.resolved) {
      return existing;
    }

    final updated = existing.copyWith(
      status: IncidentStatus.responding,
      etaMinutes: 3,
      steps: _buildStepsForStatus(
        IncidentStatus.responding,
        existing.createdAt,
        enRoute: true,
      ),
    );
    _incidentHistory[idx] = updated;
    if (_activeIncident?.id == incidentId) {
      _activeIncident = updated;
    }

    _notifications.insert(
      0,
      AppNotification(
        id: 'notif-${DateTime.now().millisecondsSinceEpoch}-disp',
        title: 'Patrol Dispatched — ETA 3 mins',
        message:
            '${updated.responderUnit ?? "FUW Patrol"} is navigating to ${updated.locationName}.',
        category: NotificationCategory.emergency,
        createdAt: DateTime.now(),
        isRead: false,
        isLive: true,
        incidentId: updated.id,
      ),
    );

    notifyListeners();
    return updated;
  }

  @override
  Future<IncidentReport?> advanceResponderStatus(String incidentId) async {
    _progressionTimers[incidentId]?.cancel();
    _progressionTimers.remove(incidentId);

    final idx = _incidentHistory.indexWhere((e) => e.id == incidentId);
    if (idx == -1) return null;

    final existing = _incidentHistory[idx];
    if (existing.status == IncidentStatus.cancelled ||
        existing.status == IncidentStatus.resolved) {
      return existing;
    }

    final onSceneAlready =
        existing.status == IncidentStatus.responding && (existing.etaMinutes ?? 1) == 0;

    late final IncidentReport updated;
    if (existing.status == IncidentStatus.pending) {
      return acknowledgeIncident(incidentId);
    } else if (existing.status == IncidentStatus.acknowledged) {
      return dispatchPatrol(incidentId);
    } else if (!onSceneAlready) {
      updated = existing.copyWith(
        status: IncidentStatus.responding,
        etaMinutes: 0,
        steps: _buildStepsForStatus(
          IncidentStatus.responding,
          existing.createdAt,
          enRoute: false,
        ),
      );
    } else {
      updated = existing.copyWith(
        status: IncidentStatus.resolved,
        etaMinutes: 0,
        steps: _buildStepsForStatus(
          IncidentStatus.resolved,
          existing.createdAt,
        ),
      );
      _notifications.insert(
        0,
        AppNotification(
          id: 'notif-${DateTime.now().millisecondsSinceEpoch}-res',
          title: '${existing.category.displayName} Resolved',
          message:
              'Incident ${existing.id} at ${existing.locationName} has been marked RESOLVED.',
          category: NotificationCategory.updates,
          createdAt: DateTime.now(),
          isRead: false,
          isResolvedBadge: true,
          incidentId: existing.id,
        ),
      );
    }

    _incidentHistory[idx] = updated;
    if (_activeIncident?.id == incidentId) {
      _activeIncident = updated;
    }
    notifyListeners();
    return updated;
  }

  @override
  void markNotificationRead(String notificationId) {
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx != -1 && !_notifications[idx].isRead) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
      notifyListeners();
    }
  }

  @override
  void markAllNotificationsRead() {
    bool changed = false;
    for (int i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) {
      notifyListeners();
    }
  }

  @override
  Future<void> updateUserContactInfo({
    required String phoneNumber,
    required String emergencyContactName,
    required String emergencyContactPhone,
  }) async {
    if (_currentUser == null) return;
    _setBusy(true);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _currentUser = _currentUser!.copyWith(
      phoneNumber: phoneNumber.trim(),
      emergencyContactName: emergencyContactName.trim(),
      emergencyContactPhone: emergencyContactPhone.trim(),
    );
    _setBusy(false);
  }

  @override
  void updatePermissions(PermissionStatusState nextPermissions) {
    _permissions = nextPermissions;
    notifyListeners();
  }

  @override
  void setActiveIncident(IncidentReport? incident) {
    _activeIncident = incident;
    notifyListeners();
  }

  void _startLiveProgression(String incidentId) {
    _progressionTimers[incidentId]?.cancel();
    int tick = 0;

    _progressionTimers[incidentId] = Timer.periodic(
      const Duration(seconds: 4),
      (timer) {
        tick++;
        final idx = _incidentHistory.indexWhere((e) => e.id == incidentId);
        if (idx == -1) {
          timer.cancel();
          return;
        }
        final current = _incidentHistory[idx];
        if (current.status == IncidentStatus.cancelled ||
            current.status == IncidentStatus.resolved) {
          timer.cancel();
          return;
        }

        IncidentReport updated;
        if (tick == 1) {
          updated = current.copyWith(
            status: IncidentStatus.acknowledged,
            etaMinutes: 4,
            steps: _buildStepsForStatus(
              IncidentStatus.acknowledged,
              current.createdAt,
            ),
          );
        } else if (tick == 2) {
          updated = current.copyWith(
            status: IncidentStatus.responding,
            etaMinutes: 2,
            steps: _buildStepsForStatus(
              IncidentStatus.responding,
              current.createdAt,
              enRoute: true,
            ),
          );
        } else if (tick == 3) {
          updated = current.copyWith(
            status: IncidentStatus.responding,
            etaMinutes: 0,
            steps: _buildStepsForStatus(
              IncidentStatus.responding,
              current.createdAt,
              enRoute: false,
            ),
          );
        } else {
          updated = current.copyWith(
            status: IncidentStatus.resolved,
            etaMinutes: 0,
            steps: _buildStepsForStatus(
              IncidentStatus.resolved,
              current.createdAt,
            ),
          );
          timer.cancel();
        }

        _incidentHistory[idx] = updated;
        if (_activeIncident?.id == incidentId) {
          _activeIncident = updated;
        }
        notifyListeners();
      },
    );
  }

  void _cancelAllProgressionTimers() {
    for (final timer in _progressionTimers.values) {
      timer.cancel();
    }
    _progressionTimers.clear();
  }

  @override
  void dispose() {
    stopLocationTracking();
    _cancelAllProgressionTimers();
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _hardware.dispose();
    super.dispose();
  }

  static String _responderUnitFor(IncidentCategory category) {
    switch (category) {
      case IncidentCategory.medical:
        return 'FUW Medical Rapid Unit';
      case IncidentCategory.fire:
        return 'FUW Fire Marshal Unit';
      case IncidentCategory.security:
      case IncidentCategory.theft:
        return 'Patrol Alpha-1 (Campus Security)';
      case IncidentCategory.accident:
      case IncidentCategory.other:
        return 'FUW Rapid Response Team';
    }
  }

  static String _responderNameFor(IncidentCategory category) {
    switch (category) {
      case IncidentCategory.medical:
        return 'Dr. Samuel Tukur / Nurse Grace';
      case IncidentCategory.fire:
        return 'Officer Caleb Yakubu';
      case IncidentCategory.security:
      case IncidentCategory.theft:
        return 'Insp. Ibrahim Adamu';
      case IncidentCategory.accident:
      case IncidentCategory.other:
        return 'Sgt. Musa Danjuma';
    }
  }

  static String _responderPhoneFor(IncidentCategory category) {
    switch (category) {
      case IncidentCategory.medical:
        return '+234 806 912 4480';
      case IncidentCategory.fire:
        return '+234 809 334 7712';
      default:
        return '+234 803 451 2201';
    }
  }

  static List<IncidentStatusStep> _buildStepsForStatus(
    IncidentStatus status,
    DateTime baseTime, {
    bool enRoute = true,
  }) {
    if (status == IncidentStatus.queuedOffline) {
      return [
        IncidentStatusStep(
          title: 'Saved Offline',
          subtitle: 'GPS, details & media locked locally; will auto-sync on reconnect',
          isCompleted: true,
          isCurrent: true,
          timestamp: baseTime,
        ),
        const IncidentStatusStep(
          title: 'Report Sent',
          subtitle: 'Waiting for mobile data or Wi-Fi to transmit core alert',
          isCompleted: false,
          isCurrent: false,
        ),
        const IncidentStatusStep(
          title: 'Acknowledged',
          subtitle: 'Control room verifies location & assigns unit',
          isCompleted: false,
          isCurrent: false,
        ),
        const IncidentStatusStep(
          title: 'En Route',
          subtitle: 'Assigned responder unit moving to your coordinates',
          isCompleted: false,
          isCurrent: false,
        ),
        const IncidentStatusStep(
          title: 'Resolved',
          subtitle: 'Situation stabilized and incident closed',
          isCompleted: false,
          isCurrent: false,
        ),
      ];
    }

    final ackDone = status == IncidentStatus.acknowledged ||
        status == IncidentStatus.responding ||
        status == IncidentStatus.resolved;
    final enRouteDone =
        status == IncidentStatus.responding || status == IncidentStatus.resolved;
    final onSceneDone =
        (status == IncidentStatus.responding && !enRoute) ||
            status == IncidentStatus.resolved;
    final resolvedDone = status == IncidentStatus.resolved;

    return [
      IncidentStatusStep(
        title: 'Report Sent',
        subtitle: 'Alert encrypted & received by FUW Dispatch',
        isCompleted: true,
        isCurrent: status == IncidentStatus.pending,
        timestamp: baseTime,
      ),
      IncidentStatusStep(
        title: 'Acknowledged',
        subtitle: 'Control room verified location & assigned unit',
        isCompleted: ackDone,
        isCurrent: status == IncidentStatus.acknowledged,
        timestamp: ackDone ? baseTime.add(const Duration(seconds: 25)) : null,
      ),
      IncidentStatusStep(
        title: 'En Route',
        subtitle: 'Assigned responder unit moving to your coordinates',
        isCompleted: enRouteDone,
        isCurrent: status == IncidentStatus.responding && enRoute,
        timestamp: enRouteDone ? baseTime.add(const Duration(minutes: 1)) : null,
      ),
      IncidentStatusStep(
        title: 'On Scene',
        subtitle: 'Responder arrived at incident location',
        isCompleted: onSceneDone,
        isCurrent: status == IncidentStatus.responding && !enRoute,
        timestamp: onSceneDone ? baseTime.add(const Duration(minutes: 3)) : null,
      ),
      IncidentStatusStep(
        title: 'Resolved',
        subtitle: 'Situation stabilized and incident closed',
        isCompleted: resolvedDone,
        isCurrent: resolvedDone,
        timestamp: resolvedDone ? baseTime.add(const Duration(minutes: 12)) : null,
      ),
    ];
  }
}
