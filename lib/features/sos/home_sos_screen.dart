import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/models/incident_report.dart';
import '../../core/services/emergency_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/shared_widgets.dart';
import '../../core/theme/status_badge.dart';

class HomeSosScreen extends StatefulWidget {
  const HomeSosScreen({
    super.key,
    required this.service,
    required this.onCategorySelected,
    required this.onSosDispatched,
    required this.onOpenActiveTracking,
  });

  final EmergencyService service;
  final ValueChanged<IncidentCategory> onCategorySelected;
  final ValueChanged<IncidentReport> onSosDispatched;
  final VoidCallback onOpenActiveTracking;

  @override
  State<HomeSosScreen> createState() => _HomeSosScreenState();
}

class _HomeSosScreenState extends State<HomeSosScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  Timer? _holdTimer;
  int _countdownSeconds = 3;
  bool _isHolding = false;
  bool _isDispatching = false;
  bool _isRefreshingGps = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    unawaited(widget.service.checkConnectivity());
    widget.service.startLocationTracking();
  }

  @override
  void dispose() {
    widget.service.stopLocationTracking();
    _holdTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _startSosHold() {
    if (_isDispatching || _isHolding) return;
    setState(() {
      _isHolding = true;
      _countdownSeconds = 3;
    });

    _holdTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdownSeconds <= 1) {
        timer.cancel();
        _dispatchSos();
      } else {
        setState(() => _countdownSeconds--);
      }
    });
  }

  void _cancelSosHold() {
    if (!_isHolding) return;
    _holdTimer?.cancel();
    setState(() {
      _isHolding = false;
      _countdownSeconds = 3;
    });
  }

  Future<void> _dispatchSos() async {
    if (_isDispatching || widget.service.isBusy) return;
    setState(() {
      _isHolding = false;
      _isDispatching = true;
    });

    try {
      final report = await widget.service
          .triggerInstantSos()
          .timeout(const Duration(seconds: 15));
      if (mounted) {
        if (report.status == IncidentStatus.queuedOffline) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'No internet — SOS ${report.id} saved offline. Call Security or Send via SMS.',
              ),
              backgroundColor: AppColors.amber,
              duration: const Duration(seconds: 4),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('SOS ${report.id} dispatched to FUW Security!'),
              backgroundColor: AppColors.emerald,
              duration: const Duration(seconds: 2),
            ),
          );
        }
        widget.onSosDispatched(report);
      }
    } on TimeoutException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('SOS timed out. Tap Retry or call Security directly.'),
            action: SnackBarAction(label: 'Retry', onPressed: _dispatchSos),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Could not dispatch SOS. Tap Retry or call Security.'),
            action: SnackBarAction(label: 'Retry', onPressed: _dispatchSos),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDispatching = false;
          _countdownSeconds = 3;
        });
      }
    }
  }

  Future<void> _refreshGps() async {
    if (_isRefreshingGps) return;
    setState(() => _isRefreshingGps = true);
    try {
      await widget.service
          .refreshCampusLocation()
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('GPS fix timed out. Using fallback campus zone.'),
            action: SnackBarAction(label: 'Retry', onPressed: _refreshGps),
          ),
        );
      }
    } on StateError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            action: SnackBarAction(label: 'Retry', onPressed: _refreshGps),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isRefreshingGps = false);
    }
  }

  Future<void> _retryOfflineSync() async {
    final synced = await widget.service.syncOfflineQueue();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          synced > 0
              ? 'Synced $synced queued alert(s) to FUW Security.'
              : 'Still offline — queued alerts remain safe locally.',
        ),
      ),
    );
  }

  void _showNotificationsSheet() {
    final active = widget.service.activeIncident;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Campus Safety Alerts', style: AppTypography.headlineSm),
            const SizedBox(height: 12),
            if (active != null && active.status.isActive)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: AppColors.crimsonSoft,
                  child: Icon(Icons.emergency_share_rounded, color: AppColors.crimson),
                ),
                title: Text(
                  'Active Alert: ${active.category.displayName}',
                  style: AppTypography.titleMd,
                ),
                subtitle: Text(
                  '${active.status.label} • ${active.locationName}',
                  style: AppTypography.bodySm,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(context);
                  widget.onOpenActiveTracking();
                },
              ),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: AppColors.emeraldSoft,
                child: Icon(Icons.verified_user_rounded, color: AppColors.emerald),
              ),
              title: Text('FUW Security Patrol Online', style: AppTypography.titleMd),
              subtitle: Text(
                'All campus sectors & Health Clinic triage active 24/7.',
                style: AppTypography.bodySm,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final location = widget.service.currentLocation;
    final perms = widget.service.permissions;
    final activeIncident = widget.service.activeIncident;

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 14),
          child: Center(
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: palette.elevated,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.shield_rounded, color: palette.textPrimary, size: 19),
            ),
          ),
        ),
        title: const Text('Home / Instant SOS'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: StatusBadge(
              label: perms.locationGranted ? 'GPS Ready' : 'GPS Off',
              foregroundColor:
                  perms.locationGranted ? AppColors.emerald : AppColors.crimson,
              backgroundColor:
                  perms.locationGranted ? AppColors.emeraldSoft : AppColors.crimsonSoft,
            ),
          ),
          IconButton(
            onPressed: _showNotificationsSheet,
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(Icons.notifications_none_rounded, color: palette.textPrimary),
                if (activeIncident != null && activeIncident.status.isActive)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.crimson,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!widget.service.isOnline ||
                widget.service.queuedOfflineCount > 0) ...[
              OfflineFallbackBanner(
                isOnline: widget.service.isOnline,
                queuedCount: widget.service.queuedOfflineCount,
                onCallSecurity: () =>
                    widget.service.hardware.makePhoneCall('+234 803 451 2201'),
                onCallClinic: () =>
                    widget.service.hardware.makePhoneCall('+234 806 912 4480'),
                onCallFire: () =>
                    widget.service.hardware.makePhoneCall('+234 809 334 7712'),
                onSendSms: () => widget.service.sendEmergencySmsFallback(),
                onRetrySync: _retryOfflineSync,
              ),
              const SizedBox(height: 14),
            ],
            if (activeIncident != null && activeIncident.status.isActive) ...[
              _ActiveDispatchBanner(
                incident: activeIncident,
                onTap: widget.onOpenActiveTracking,
              ),
              const SizedBox(height: 16),
            ],

            // SOS Hold-to-Trigger Section
            FuwCard(
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              child: Column(
                children: [
                  SizedBox(
                    width: 196,
                    height: 196,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, child) {
                            final scale = 1.0 + (_pulseController.value * 0.12);
                            return Transform.scale(
                              scale: _isHolding ? 1.14 : scale,
                              child: Container(
                                width: 184,
                                height: 184,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.crimson.withValues(alpha: 0.12),
                                ),
                              ),
                            );
                          },
                        ),
                        Container(
                          width: 158,
                          height: 158,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.crimson.withValues(alpha: 0.22),
                          ),
                        ),
                        GestureDetector(
                          onLongPressStart: (_) => _startSosHold(),
                          onLongPressEnd: (_) => _cancelSosHold(),
                          onLongPressCancel: _cancelSosHold,
                          onTapDown: (_) => _startSosHold(),
                          onTapUp: (_) => _cancelSosHold(),
                          onTapCancel: _cancelSosHold,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: _isHolding ? 142 : 134,
                            height: _isHolding ? 142 : 134,
                            decoration: BoxDecoration(
                              color: _isDispatching
                                  ? AppColors.crimsonDark
                                  : AppColors.crimson,
                              shape: BoxShape.circle,
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x55DC2626),
                                  blurRadius: 24,
                                  offset: Offset(0, 8),
                                ),
                              ],
                            ),
                            child: _isDispatching
                                ? const Center(
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 3,
                                    ),
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        _isHolding ? 'DISPATCHING IN' : 'HOLD FOR',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1.0,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _isHolding ? '$_countdownSeconds' : 'SOS',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 36,
                                          fontWeight: FontWeight.w900,
                                          height: 1.05,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _isHolding ? 'Release to cancel' : '(3s hold)',
                                        style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.9),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isHolding
                        ? 'Keep holding to send instant alert — release anytime to cancel.'
                        : 'Press and hold for 3 seconds to alert FUW Security Control.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySm,
                  ),
                  if (_isHolding) ...[
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: _cancelSosHold,
                      icon: const Icon(Icons.close_rounded, color: AppColors.crimson, size: 18),
                      label: const Text(
                        'Cancel SOS Trigger',
                        style: TextStyle(
                          color: AppColors.crimson,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Live FUW Campus Micro-Map
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Live FUW Campus Location', style: AppTypography.titleLg),
                if (_isRefreshingGps)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            FuwCampusMapPreview(
              locationLabel: location.name,
              latitude: location.latitude,
              longitude: location.longitude,
              isLocationEnabled: perms.locationGranted,
              onRefresh: _refreshGps,
            ),

            if (!perms.locationGranted) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: AppColors.amber, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Location permission is off. Enable GPS in Profile for exact responder routing.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 22),

            // Quick Incident Categories
            const Text('Quick Incident Report', style: AppTypography.titleLg),
            const SizedBox(height: 4),
            const Text(
              'Tap a category to attach photo, voice note, or details.',
              style: AppTypography.bodySm,
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.55,
              children: IncidentCategory.values.map((category) {
                return _CategoryTile(
                  category: category,
                  onTap: () => widget.onCategorySelected(category),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveDispatchBanner extends StatelessWidget {
  const _ActiveDispatchBanner({
    required this.incident,
    required this.onTap,
  });

  final IncidentReport incident;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FuwCard(
      onTap: onTap,
      borderColor: AppColors.crimson.withValues(alpha: 0.4),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.crimsonSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.radar_rounded, color: AppColors.crimson),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Active Dispatch • ${incident.id}',
                  style: AppTypography.titleMd,
                ),
                const SizedBox(height: 2),
                Text(
                  '${incident.status.label} • ${incident.responderUnit ?? "Assigning unit"}',
                  style: AppTypography.bodySm,
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios_rounded, size: 15, color: AppColors.navy),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.onTap,
  });

  final IncidentCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isCritical =
        category == IncidentCategory.medical || category == IncidentCategory.fire;

    return FuwCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isCritical ? AppColors.crimsonSoft : palette.elevated,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              category.icon,
              size: 20,
              color: isCritical ? AppColors.crimson : palette.textPrimary,
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  category.shortLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMd.copyWith(color: palette.textPrimary),
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: palette.textMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
