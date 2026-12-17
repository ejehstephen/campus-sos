import 'package:flutter/material.dart';
import '../../core/models/emergency_contact.dart';
import '../../core/models/incident_report.dart';
import '../../core/services/emergency_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/shared_widgets.dart';
import '../../core/theme/status_badge.dart';

class LogsDirectoryScreen extends StatelessWidget {
  const LogsDirectoryScreen({
    super.key,
    required this.service,
    required this.onOpenIncident,
  });

  final EmergencyService service;
  final ValueChanged<IncidentReport> onOpenIncident;

  Future<void> _triggerCall(BuildContext context, EmergencyContact contact) async {
    final launched = await service.hardware.makePhoneCall(contact.phoneNumber);
    if (!context.mounted) return;
    if (!launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to open dialer for ${contact.title} (${contact.phoneNumber}).',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  String _formatDate(DateTime dt) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${months[dt.month - 1]} ${dt.day}, $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final incidents = service.incidentHistory;
    final contacts = service.emergencyContacts;

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        title: const Text('Incident Logs & Directory'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Safety Notice Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.navy,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline_rounded, color: Colors.white, size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FUW Campus Safety Notice',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'All emergency lines are monitored 24/7. False alarms may attract disciplinary review.',
                          style: TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // Emergency Numbers Directory
            const Text('Emergency Directory', style: AppTypography.titleLg),
            const SizedBox(height: 4),
            const Text(
              'Tap any unit for one-tap voice call.',
              style: AppTypography.bodySm,
            ),
            const SizedBox(height: 10),
            FuwCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: List.generate(contacts.length, (index) {
                  final contact = contacts[index];
                  final isLast = index == contacts.length - 1;
                  return Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: contact.unitTag == 'SECURITY' ||
                                    contact.unitTag == 'FIRE'
                                ? AppColors.crimsonSoft
                                : palette.elevated,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            contact.icon,
                            color: contact.unitTag == 'SECURITY' ||
                                    contact.unitTag == 'FIRE'
                                ? AppColors.crimson
                                : palette.textPrimary,
                            size: 20,
                          ),
                        ),
                        title: Text(contact.title, style: AppTypography.titleMd),
                        subtitle: Text(
                          '${contact.subtitle}\n${contact.phoneNumber}',
                          style: AppTypography.bodySm,
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          onPressed: () => _triggerCall(context, contact),
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.emeraldSoft,
                            foregroundColor: AppColors.emerald,
                          ),
                          icon: const Icon(Icons.call_rounded, size: 20),
                          tooltip: 'Call ${contact.title}',
                        ),
                      ),
                      if (!isLast) const Divider(indent: 68),
                    ],
                  );
                }),
              ),
            ),

            const SizedBox(height: 24),

            // Past Incident Reports
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Past Incident Reports', style: AppTypography.titleLg),
                Text('${incidents.length} total', style: AppTypography.bodySm),
              ],
            ),
            if (service.queuedOfflineCount > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.amberSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.amber.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.cloud_off_rounded, color: AppColors.amber, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${service.queuedOfflineCount} report(s) queued offline — auto-syncs on reconnect.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final synced = await service.syncOfflineQueue();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              synced > 0
                                  ? 'Synced $synced queued alert(s) to FUW Security.'
                                  : 'Still offline — queued alerts remain saved locally.',
                            ),
                          ),
                        );
                      },
                      child: const Text('Retry Now'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            if (incidents.isEmpty)
              const FuwCard(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.history_toggle_off_rounded,
                      size: 36,
                      color: AppColors.textMuted,
                    ),
                    SizedBox(height: 8),
                    Text('No Incidents Recorded', style: AppTypography.titleMd),
                    SizedBox(height: 4),
                    Text(
                      'Your submitted SOS and incident reports will appear here.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySm,
                    ),
                  ],
                ),
              )
            else
              ...incidents.map((report) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FuwCard(
                    onTap: () => onOpenIncident(report),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: palette.elevated,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            report.category.icon,
                            color: palette.textPrimary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                report.category.displayName,
                                style: AppTypography.titleMd,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${report.locationName} • ${_formatDate(report.createdAt)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodySm,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge.fromIncidentStatus(report.status),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
