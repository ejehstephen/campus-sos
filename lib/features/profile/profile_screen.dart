import 'package:flutter/material.dart';
import '../../core/services/emergency_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/shared_widgets.dart';
import '../../core/theme/status_badge.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.service,
    required this.onLoggedOut,
    this.themeMode = ThemeMode.system,
    this.onThemeModeChanged,
  });

  final EmergencyService service;
  final VoidCallback onLoggedOut;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _phoneController = TextEditingController();
  final _nokNameController = TextEditingController();
  final _nokPhoneController = TextEditingController();
  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _syncControllers();
  }

  void _syncControllers() {
    final user = widget.service.currentUser;
    if (user != null) {
      _phoneController.text = user.phoneNumber;
      _nokNameController.text = user.emergencyContactName;
      _nokPhoneController.text = user.emergencyContactPhone;
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _nokNameController.dispose();
    _nokPhoneController.dispose();
    super.dispose();
  }

  Future<void> _saveContactChanges() async {
    setState(() => _isSaving = true);
    await widget.service.updateUserContactInfo(
      phoneNumber: _phoneController.text,
      emergencyContactName: _nokNameController.text,
      emergencyContactPhone: _nokPhoneController.text,
    );
    if (mounted) {
      setState(() {
        _isSaving = false;
        _isEditing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Emergency contact details updated.')),
      );
    }
  }

  Future<void> _handleLogOut() async {
    await widget.service.signOut();
    if (mounted) widget.onLoggedOut();
  }

  Future<void> _togglePermission({
    required bool requestedValue,
    required Future<bool> Function() requestFn,
    required void Function(bool granted) applyState,
    required String label,
  }) async {
    if (!requestedValue) {
      applyState(false);
      return;
    }

    final granted = await requestFn();
    if (!mounted) return;
    applyState(granted);

    if (!granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$label permission denied. Enable it in system settings.'),
          action: SnackBarAction(
            label: 'Settings',
            onPressed: () => widget.service.hardware.openSystemSettings(),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final user = widget.service.currentUser;
    final perms = widget.service.permissions;

    if (user == null) {
      return Scaffold(
        backgroundColor: palette.canvas,
        body: const Center(child: Text('Not signed in.')),
      );
    }

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        title: const Text('Profile & Safety'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // User Identity Card
            FuwCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.navy,
                        child: Text(
                          user.fullName.isNotEmpty
                              ? user.fullName[0].toUpperCase()
                              : 'F',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.fullName, style: AppTypography.headlineSm),
                            const SizedBox(height: 2),
                            Text(user.idNumber, style: AppTypography.bodySm),
                          ],
                        ),
                      ),
                      if (user.isVerified)
                        const StatusBadge(
                          label: 'Verified',
                          foregroundColor: AppColors.emerald,
                          backgroundColor: AppColors.emeraldSoft,
                          icon: Icons.verified_rounded,
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 12),
                  _InfoRow(label: 'Department', value: user.department),
                  const SizedBox(height: 8),
                  _InfoRow(label: 'Campus Role', value: user.role.label),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Editable Phone & Emergency Contact
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Contact & Next of Kin', style: AppTypography.titleLg),
                TextButton(
                  onPressed: () {
                    if (_isEditing) _syncControllers();
                    setState(() => _isEditing = !_isEditing);
                  },
                  child: Text(_isEditing ? 'Cancel' : 'Edit'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FuwCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!_isEditing) ...[
                    _InfoRow(label: 'Phone Number', value: user.phoneNumber),
                    const SizedBox(height: 10),
                    _InfoRow(
                      label: 'Emergency Contact',
                      value: user.emergencyContactName,
                    ),
                    const SizedBox(height: 10),
                    _InfoRow(
                      label: 'Contact Phone',
                      value: user.emergencyContactPhone,
                    ),
                  ] else ...[
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Your Phone Number',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _nokNameController,
                      decoration: const InputDecoration(
                        labelText: 'Emergency Contact Name',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _nokPhoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Emergency Contact Phone',
                        prefixIcon: Icon(Icons.contact_phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _saveContactChanges,
                      child: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save Changes'),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Device Permissions
            const Text('Device Permissions', style: AppTypography.titleLg),
            const SizedBox(height: 8),
            FuwCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _PermissionTile(
                    icon: Icons.location_on_outlined,
                    title: 'Campus GPS Location',
                    subtitle: 'Auto-shares your coordinates during SOS',
                    granted: perms.locationGranted,
                    onChanged: (val) => _togglePermission(
                      requestedValue: val,
                      requestFn: widget.service.hardware.requestLocationPermission,
                      applyState: (g) => widget.service.updatePermissions(
                        perms.copyWith(locationGranted: g),
                      ),
                      label: 'Location',
                    ),
                  ),
                  const Divider(indent: 56),
                  _PermissionTile(
                    icon: Icons.mic_none_rounded,
                    title: 'Microphone Access',
                    subtitle: 'Required for voice-note incident evidence',
                    granted: perms.microphoneGranted,
                    onChanged: (val) => _togglePermission(
                      requestedValue: val,
                      requestFn: widget.service.hardware.requestMicrophonePermission,
                      applyState: (g) => widget.service.updatePermissions(
                        perms.copyWith(microphoneGranted: g),
                      ),
                      label: 'Microphone',
                    ),
                  ),
                  const Divider(indent: 56),
                  _PermissionTile(
                    icon: Icons.camera_alt_outlined,
                    title: 'Camera Access',
                    subtitle: 'Required to attach live scene photos',
                    granted: perms.cameraGranted,
                    onChanged: (val) => _togglePermission(
                      requestedValue: val,
                      requestFn: widget.service.hardware.requestCameraPermission,
                      applyState: (g) => widget.service.updatePermissions(
                        perms.copyWith(cameraGranted: g),
                      ),
                      label: 'Camera',
                    ),
                  ),
                ],
              ),
            ),

            if (widget.onThemeModeChanged != null) ...[
              const SizedBox(height: 18),
              const Text('Appearance', style: AppTypography.titleLg),
              const SizedBox(height: 8),
              FuwCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Switch between Light Mode and Low-Light Dark Mode',
                      style: AppTypography.bodySm,
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_rounded, size: 17),
                          label: Text('Light'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_rounded, size: 17),
                          label: Text('Dark'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto_rounded, size: 17),
                          label: Text('Auto'),
                        ),
                      ],
                      selected: {widget.themeMode},
                      onSelectionChanged: (selection) {
                        widget.onThemeModeChanged?.call(selection.first);
                      },
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            OutlinedButton.icon(
              onPressed: _handleLogOut,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.crimson,
                side: const BorderSide(color: AppColors.crimson),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Log Out'),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTypography.bodySm),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTypography.titleMd,
          ),
        ),
      ],
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      value: granted,
      onChanged: onChanged,
      activeTrackColor: AppColors.emerald,
      secondary: Icon(icon, color: AppColors.navy),
      title: Text(title, style: AppTypography.titleMd),
      subtitle: Text(subtitle, style: AppTypography.bodySm),
    );
  }
}
