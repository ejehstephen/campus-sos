import 'package:flutter/foundation.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/emergency_contact.dart';
import '../models/incident_report.dart';
import 'device_hardware_service.dart';

class CampusLocation {
  const CampusLocation({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
    this.timestamp,
    this.isLastKnown = false,
  });

  final String name;
  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final DateTime? timestamp;
  final bool isLastKnown;
}

/// Abstract service contract for FUW Emergency Response.
/// Designed so Supabase / backend implementations can replace [MockEmergencyService]
/// without changing any UI code.
abstract class EmergencyService extends ChangeNotifier {
  DeviceHardwareService get hardware;
  AppUser? get currentUser;
  PermissionStatusState get permissions;
  CampusLocation get currentLocation;
  List<IncidentReport> get incidentHistory;
  List<EmergencyContact> get emergencyContacts;
  List<AppNotification> get notifications;
  int get unreadNotificationCount;
  IncidentReport? get activeIncident;
  bool get isBusy;
  bool get isOnline;
  int get queuedOfflineCount;

  Future<AppUser> signIn({
    required String idNumber,
    required String password,
  });

  Future<AppUser> register({
    required String fullName,
    required String idNumber,
    required String department,
    required UserRole role,
    required String password,
  });

  Future<void> signOut();

  Future<CampusLocation> refreshCampusLocation();

  void startLocationTracking();

  void stopLocationTracking();

  Future<bool> checkConnectivity();

  Future<int> syncOfflineQueue();

  Future<bool> sendEmergencySmsFallback({
    IncidentCategory category = IncidentCategory.security,
    IncidentReport? report,
    String? manualLocationLabel,
  });

  Future<IncidentReport> triggerInstantSos({
    IncidentCategory category = IncidentCategory.security,
  });

  Future<IncidentReport> submitIncidentReport({
    required IncidentCategory category,
    String? description,
    List<String> photoLabels = const [],
    bool hasVoiceNote = false,
    int voiceNoteDurationSeconds = 0,
    String? manualLocationLabel,
    String? clientRequestId,
  });

  Future<IncidentReport?> refreshIncidentStatus(String incidentId);

  Future<void> cancelIncident(String incidentId);

  Future<IncidentReport?> acknowledgeIncident(String incidentId);

  Future<IncidentReport?> dispatchPatrol(String incidentId);

  Future<IncidentReport?> advanceResponderStatus(String incidentId);

  void markNotificationRead(String notificationId);

  void markAllNotificationsRead();

  Future<void> updateUserContactInfo({
    required String phoneNumber,
    required String emergencyContactName,
    required String emergencyContactPhone,
  });

  void updatePermissions(PermissionStatusState nextPermissions);

  void setActiveIncident(IncidentReport? incident);
}
