import 'package:flutter/material.dart';

enum IncidentCategory {
  medical('Medical Emergency', 'Medical', Icons.medical_services_rounded),
  fire('Fire / Smoke', 'Fire/Smoke', Icons.local_fire_department_rounded),
  security('Security / Threat', 'Security/Threat', Icons.shield_rounded),
  accident('Accident', 'Accident', Icons.car_crash_rounded),
  theft('Theft', 'Theft', Icons.report_problem_rounded),
  other('Other Incident', 'Other', Icons.more_horiz_rounded);

  const IncidentCategory(this.displayName, this.shortLabel, this.icon);
  final String displayName;
  final String shortLabel;
  final IconData icon;
}

enum IncidentStatus {
  queuedOffline('Queued Offline'),
  pending('Pending'),
  acknowledged('Acknowledged'),
  responding('Responding'),
  resolved('Resolved'),
  cancelled('Cancelled');

  const IncidentStatus(this.label);
  final String label;

  bool get isActive =>
      this == IncidentStatus.queuedOffline ||
      this == IncidentStatus.pending ||
      this == IncidentStatus.acknowledged ||
      this == IncidentStatus.responding;
}

class IncidentStatusStep {
  const IncidentStatusStep({
    required this.title,
    required this.subtitle,
    required this.isCompleted,
    required this.isCurrent,
    this.timestamp,
  });

  final String title;
  final String subtitle;
  final bool isCompleted;
  final bool isCurrent;
  final DateTime? timestamp;

  IncidentStatusStep copyWith({
    String? title,
    String? subtitle,
    bool? isCompleted,
    bool? isCurrent,
    DateTime? timestamp,
  }) {
    return IncidentStatusStep(
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      isCompleted: isCompleted ?? this.isCompleted,
      isCurrent: isCurrent ?? this.isCurrent,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'subtitle': subtitle,
        'isCompleted': isCompleted,
        'isCurrent': isCurrent,
        'timestamp': timestamp?.toIso8601String(),
      };

  factory IncidentStatusStep.fromJson(Map<String, dynamic> json) {
    return IncidentStatusStep(
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      isCompleted: json['isCompleted'] as bool? ?? false,
      isCurrent: json['isCurrent'] as bool? ?? false,
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'] as String)
          : null,
    );
  }
}

class IncidentReport {
  const IncidentReport({
    required this.id,
    required this.category,
    required this.status,
    required this.locationName,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
    required this.steps,
    this.description,
    this.photoLabels = const [],
    this.hasVoiceNote = false,
    this.voiceNoteDurationSeconds = 0,
    this.responderUnit,
    this.responderName,
    this.responderPhone,
    this.etaMinutes,
    this.isInstantSos = false,
    this.locationAccuracyMeters,
    this.locationTimestamp,
    this.isLocationApproximate = false,
  });

  final String id;
  final IncidentCategory category;
  final IncidentStatus status;
  final String locationName;
  final double latitude;
  final double longitude;
  final DateTime createdAt;
  final List<IncidentStatusStep> steps;
  final String? description;
  final List<String> photoLabels;
  final bool hasVoiceNote;
  final int voiceNoteDurationSeconds;
  final String? responderUnit;
  final String? responderName;
  final String? responderPhone;
  final int? etaMinutes;
  final bool isInstantSos;
  final double? locationAccuracyMeters;
  final DateTime? locationTimestamp;
  final bool isLocationApproximate;

  IncidentReport copyWith({
    String? id,
    IncidentCategory? category,
    IncidentStatus? status,
    String? locationName,
    double? latitude,
    double? longitude,
    DateTime? createdAt,
    List<IncidentStatusStep>? steps,
    String? description,
    List<String>? photoLabels,
    bool? hasVoiceNote,
    int? voiceNoteDurationSeconds,
    String? responderUnit,
    String? responderName,
    String? responderPhone,
    int? etaMinutes,
    bool? isInstantSos,
    double? locationAccuracyMeters,
    DateTime? locationTimestamp,
    bool? isLocationApproximate,
  }) {
    return IncidentReport(
      id: id ?? this.id,
      category: category ?? this.category,
      status: status ?? this.status,
      locationName: locationName ?? this.locationName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      createdAt: createdAt ?? this.createdAt,
      steps: steps ?? this.steps,
      description: description ?? this.description,
      photoLabels: photoLabels ?? this.photoLabels,
      hasVoiceNote: hasVoiceNote ?? this.hasVoiceNote,
      voiceNoteDurationSeconds:
          voiceNoteDurationSeconds ?? this.voiceNoteDurationSeconds,
      responderUnit: responderUnit ?? this.responderUnit,
      responderName: responderName ?? this.responderName,
      responderPhone: responderPhone ?? this.responderPhone,
      etaMinutes: etaMinutes ?? this.etaMinutes,
      isInstantSos: isInstantSos ?? this.isInstantSos,
      locationAccuracyMeters:
          locationAccuracyMeters ?? this.locationAccuracyMeters,
      locationTimestamp: locationTimestamp ?? this.locationTimestamp,
      isLocationApproximate:
          isLocationApproximate ?? this.isLocationApproximate,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category.name,
        'status': status.name,
        'locationName': locationName,
        'latitude': latitude,
        'longitude': longitude,
        'createdAt': createdAt.toIso8601String(),
        'steps': steps.map((s) => s.toJson()).toList(),
        'description': description,
        'photoLabels': photoLabels,
        'hasVoiceNote': hasVoiceNote,
        'voiceNoteDurationSeconds': voiceNoteDurationSeconds,
        'responderUnit': responderUnit,
        'responderName': responderName,
        'responderPhone': responderPhone,
        'etaMinutes': etaMinutes,
        'isInstantSos': isInstantSos,
        'locationAccuracyMeters': locationAccuracyMeters,
        'locationTimestamp': locationTimestamp?.toIso8601String(),
        'isLocationApproximate': isLocationApproximate,
      };

  factory IncidentReport.fromJson(Map<String, dynamic> json) {
    final categoryName = json['category'] as String? ?? 'other';
    final statusName = json['status'] as String? ?? 'queuedOffline';
    return IncidentReport(
      id: json['id'] as String? ?? '',
      category: IncidentCategory.values.firstWhere(
        (c) => c.name == categoryName,
        orElse: () => IncidentCategory.other,
      ),
      status: IncidentStatus.values.firstWhere(
        (s) => s.name == statusName,
        orElse: () => IncidentStatus.queuedOffline,
      ),
      locationName: json['locationName'] as String? ?? 'FUW Campus',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 7.8444,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 9.7764,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      steps: (json['steps'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(IncidentStatusStep.fromJson)
          .toList(),
      description: json['description'] as String?,
      photoLabels: (json['photoLabels'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      hasVoiceNote: json['hasVoiceNote'] as bool? ?? false,
      voiceNoteDurationSeconds:
          (json['voiceNoteDurationSeconds'] as num?)?.toInt() ?? 0,
      responderUnit: json['responderUnit'] as String?,
      responderName: json['responderName'] as String?,
      responderPhone: json['responderPhone'] as String?,
      etaMinutes: (json['etaMinutes'] as num?)?.toInt(),
      isInstantSos: json['isInstantSos'] as bool? ?? false,
      locationAccuracyMeters:
          (json['locationAccuracyMeters'] as num?)?.toDouble(),
      locationTimestamp: json['locationTimestamp'] != null
          ? DateTime.tryParse(json['locationTimestamp'] as String)
          : null,
      isLocationApproximate: json['isLocationApproximate'] as bool? ?? false,
    );
  }
}
