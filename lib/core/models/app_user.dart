enum UserRole {
  student('Student'),
  staff('Staff'),
  security('Security Responder');

  const UserRole(this.label);
  final String label;
}

class PermissionStatusState {
  const PermissionStatusState({
    this.locationGranted = true,
    this.microphoneGranted = true,
    this.cameraGranted = true,
  });

  final bool locationGranted;
  final bool microphoneGranted;
  final bool cameraGranted;

  PermissionStatusState copyWith({
    bool? locationGranted,
    bool? microphoneGranted,
    bool? cameraGranted,
  }) {
    return PermissionStatusState(
      locationGranted: locationGranted ?? this.locationGranted,
      microphoneGranted: microphoneGranted ?? this.microphoneGranted,
      cameraGranted: cameraGranted ?? this.cameraGranted,
    );
  }
}

class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.idNumber,
    required this.department,
    required this.role,
    required this.phoneNumber,
    required this.emergencyContactName,
    required this.emergencyContactPhone,
    this.isVerified = true,
  });

  final String id;
  final String fullName;
  final String idNumber;
  final String department;
  final UserRole role;
  final String phoneNumber;
  final String emergencyContactName;
  final String emergencyContactPhone;
  final bool isVerified;

  AppUser copyWith({
    String? id,
    String? fullName,
    String? idNumber,
    String? department,
    UserRole? role,
    String? phoneNumber,
    String? emergencyContactName,
    String? emergencyContactPhone,
    bool? isVerified,
  }) {
    return AppUser(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      idNumber: idNumber ?? this.idNumber,
      department: department ?? this.department,
      role: role ?? this.role,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactPhone: emergencyContactPhone ?? this.emergencyContactPhone,
      isVerified: isVerified ?? this.isVerified,
    );
  }
}
