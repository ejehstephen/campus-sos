import 'package:flutter/material.dart';
import '../models/incident_report.dart';
import 'app_theme.dart';

/// Semantic pill badge for incident status, priority, and permission states.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.foregroundColor,
    required this.backgroundColor,
    this.showDot = true,
    this.icon,
  });

  factory StatusBadge.fromIncidentStatus(IncidentStatus status) {
    switch (status) {
      case IncidentStatus.queuedOffline:
        return const StatusBadge(
          label: 'Queued Offline',
          foregroundColor: AppColors.amber,
          backgroundColor: AppColors.amberSoft,
          icon: Icons.cloud_off_rounded,
        );
      case IncidentStatus.pending:
        return const StatusBadge(
          label: 'Pending',
          foregroundColor: AppColors.amber,
          backgroundColor: AppColors.amberSoft,
        );
      case IncidentStatus.acknowledged:
        return const StatusBadge(
          label: 'Acknowledged',
          foregroundColor: AppColors.blue,
          backgroundColor: AppColors.blueSoft,
        );
      case IncidentStatus.responding:
        return const StatusBadge(
          label: 'Responding',
          foregroundColor: AppColors.crimson,
          backgroundColor: AppColors.crimsonSoft,
        );
      case IncidentStatus.resolved:
        return const StatusBadge(
          label: 'Resolved',
          foregroundColor: AppColors.emerald,
          backgroundColor: AppColors.emeraldSoft,
        );
      case IncidentStatus.cancelled:
        return const StatusBadge(
          label: 'Cancelled',
          foregroundColor: AppColors.textMuted,
          backgroundColor: AppColors.canvas,
          showDot: false,
        );
    }
  }

  final String label;
  final Color foregroundColor;
  final Color backgroundColor;
  final bool showDot;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foregroundColor),
            const SizedBox(width: 5),
          ] else if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: foregroundColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: foregroundColor,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
