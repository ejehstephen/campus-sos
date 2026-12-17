import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/models/incident_report.dart';
import '../../core/services/emergency_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/shared_widgets.dart';
import '../../core/theme/status_badge.dart';

class LiveTrackingScreen extends StatefulWidget {
  const LiveTrackingScreen({
    super.key,
    required this.service,
    required this.incident,
    this.onBackToHome,
  });

  final EmergencyService service;
  final IncidentReport? incident;
  final VoidCallback? onBackToHome;

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> {
  bool _isRefreshing = false;

  double _responderProgressFor(IncidentReport report) {
    switch (report.status) {
      case IncidentStatus.queuedOffline:
        return 0.05;
      case IncidentStatus.pending:
        return 0.2;
      case IncidentStatus.acknowledged:
        return 0.45;
      case IncidentStatus.responding:
        final onScene = report.steps.any(
          (s) => s.title == 'On Scene' && s.isCompleted,
        );
        return onScene ? 0.95 : 0.72;
      case IncidentStatus.resolved:
        return 1.0;
      case IncidentStatus.cancelled:
        return 0.0;
    }
  }

  Future<void> _refreshStatus(String id) async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      await widget.service
          .refreshIncidentStatus(id)
          .timeout(const Duration(seconds: 10));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dispatch status synced with FUW Control.')),
        );
      }
    } on TimeoutException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Status sync timed out. Check connection.'),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => _refreshStatus(id),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Unable to sync dispatch status.'),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => _refreshStatus(id),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  Future<void> _confirmCancel(IncidentReport report) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Emergency Alert?'),
        content: const Text(
          'Only cancel if this SOS was triggered accidentally or the situation is already safe.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep Active'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.crimson,
              minimumSize: const Size(110, 42),
            ),
            child: const Text('Cancel Alert'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.service.cancelIncident(report.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Incident ${report.id} cancelled.')),
        );
      }
    }
  }

  Future<void> _simulateCall(String unit, String phone) async {
    final launched = await widget.service.hardware.makePhoneCall(phone);
    if (!mounted) return;
    if (!launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to open dialer for $unit ($phone).'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final report = widget.incident;

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        title: const Text('Real-Time Dispatch Tracking'),
        actions: [
          if (report != null)
            IconButton(
              onPressed: _isRefreshing ? null : () => _refreshStatus(report.id),
              icon: _isRefreshing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
              tooltip: 'Refresh status',
            ),
        ],
      ),
      body: report == null ? _buildEmptyState() : _buildTrackingBody(report),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.radar_rounded,
                size: 36,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            const Text('No Active Dispatch', style: AppTypography.headlineSm),
            const SizedBox(height: 6),
            const Text(
              'Trigger an SOS or select a past incident from Logs to inspect its dispatch timeline.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMd,
            ),
            if (widget.onBackToHome != null) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: 200,
                child: ElevatedButton(
                  onPressed: widget.onBackToHome,
                  child: const Text('Go to Home SOS'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTrackingBody(IncidentReport report) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Active Incident Summary Card
          FuwCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: report.status == IncidentStatus.resolved
                            ? AppColors.emeraldSoft
                            : AppColors.crimsonSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        report.category.icon,
                        color: report.status == IncidentStatus.resolved
                            ? AppColors.emerald
                            : AppColors.crimson,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(report.category.displayName, style: AppTypography.titleLg),
                          const SizedBox(height: 2),
                          Text('ID: ${report.id}', style: AppTypography.bodySm),
                          Text(
                            '${report.latitude.toStringAsFixed(5)}, ${report.longitude.toStringAsFixed(5)}'
                            '${report.locationAccuracyMeters != null ? ' • ±${report.locationAccuracyMeters!.toStringAsFixed(0)}m' : ''}'
                            '${report.isLocationApproximate ? ' (Fallback)' : ''}',
                            style: AppTypography.bodySm,
                          ),
                        ],
                      ),
                    ),
                    StatusBadge.fromIncidentStatus(report.status),
                  ],
                ),
                if (report.description != null) ...[
                  const SizedBox(height: 12),
                  Text(report.description!, style: AppTypography.bodyMd),
                ],
                if (report.photoLabels.isNotEmpty || report.hasVoiceNote) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (report.photoLabels.isNotEmpty)
                        StatusBadge(
                          label: '${report.photoLabels.length} Photo(s)',
                          foregroundColor: AppColors.navy,
                          backgroundColor: AppColors.canvas,
                          icon: Icons.photo_library_rounded,
                        ),
                      if (report.hasVoiceNote)
                        StatusBadge(
                          label: 'Voice (${report.voiceNoteDurationSeconds}s)',
                          foregroundColor: AppColors.navy,
                          backgroundColor: AppColors.canvas,
                          icon: Icons.mic_rounded,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Map Preview with Responder Marker
          FuwCampusMapPreview(
            locationLabel: report.locationName,
            latitude: report.latitude,
            longitude: report.longitude,
            isLocationEnabled: true,
            showResponderMarker: report.status.isActive,
            responderLabel: report.responderUnit ?? 'Patrol Unit',
            responderProgress: _responderProgressFor(report),
            height: 164,
          ),

          const SizedBox(height: 16),

          // Assigned Responder Info
          FuwCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.navy,
                  child: Icon(Icons.local_police_rounded, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.responderUnit ?? 'FUW Rapid Response',
                        style: AppTypography.titleMd,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        report.responderName ?? 'Assigning nearest officer...',
                        style: AppTypography.bodySm,
                      ),
                      if (report.status.isActive && (report.etaMinutes ?? 0) > 0) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Estimated Arrival: ~${report.etaMinutes} min',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.crimson,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _simulateCall(
                    report.responderUnit ?? 'FUW Security',
                    report.responderPhone ?? '+234 803 451 2201',
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(88, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  icon: const Icon(Icons.call_rounded, size: 16),
                  label: const Text('Call'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          if (report.status == IncidentStatus.queuedOffline) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.amberSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.amber.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.cloud_off_rounded, color: AppColors.amber, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Saved Offline — Waiting for Connection',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'GPS coordinates, timestamp, and attachments are locked locally. Auto-syncs when data returns, or use SMS/Call now.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final synced = await widget.service.syncOfflineQueue();
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  synced > 0
                                      ? 'Alert synced to FUW Security!'
                                      : 'Still offline — saved locally for auto-sync.',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.sync_rounded, size: 17),
                          label: const Text('Retry Now'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => widget.service.sendEmergencySmsFallback(
                            report: report,
                          ),
                          icon: const Icon(Icons.sms_rounded, size: 17),
                          label: const Text('Send via SMS'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],

          // Response Progress Timeline
          const Text('Dispatch Timeline', style: AppTypography.titleLg),
          const SizedBox(height: 10),
          FuwCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: List.generate(report.steps.length, (index) {
                final step = report.steps[index];
                final isLast = index == report.steps.length - 1;
                return _TimelineRow(step: step, isLast: isLast);
              }),
            ),
          ),

          if (report.status.isActive) ...[
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () => _confirmCancel(report),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.crimson,
                side: const BorderSide(color: AppColors.crimson),
              ),
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Cancel Accidental Alert'),
            ),
          ],
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.step,
    required this.isLast,
  });

  final IncidentStatusStep step;
  final bool isLast;

  String _formatTime(DateTime? dt) {
    if (dt == null) return '--:--';
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final dotColor = step.isCompleted
        ? (step.isCurrent ? AppColors.crimson : AppColors.emerald)
        : AppColors.borderStrong;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: step.isCompleted ? dotColor : AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: dotColor, width: 2),
                ),
                child: step.isCompleted
                    ? const Icon(Icons.check_rounded, size: 13, color: Colors.white)
                    : null,
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: step.isCompleted ? AppColors.emerald : AppColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        step.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: step.isCompleted
                              ? AppColors.navy
                              : AppColors.textMuted,
                        ),
                      ),
                      Text(
                        _formatTime(step.timestamp),
                        style: AppTypography.bodySm,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(step.subtitle, style: AppTypography.bodySm),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
