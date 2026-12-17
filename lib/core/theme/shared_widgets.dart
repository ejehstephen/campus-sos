import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'app_theme.dart';

/// Adaptive card that renders milk-white in Light mode and slate-navy (#0F172A)
/// with a 1px #1E293B border in Dark mode (per DESIGN.md).
class FuwCard extends StatelessWidget {
  const FuwCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveBorder = borderColor ?? (isDark ? palette.border : null);

    final decoration = BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: effectiveBorder != null
          ? Border.all(color: effectiveBorder, width: 1.1)
          : null,
      boxShadow: [
        BoxShadow(
          color: palette.cardShadow,
          blurRadius: isDark ? 16 : 12,
          offset: const Offset(0, 4),
        ),
      ],
    );

    return Container(
      decoration: decoration,
      child: Material(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: padding,
                  child: child,
                ),
              ),
      ),
    );
  }
}

/// Brand crest badge for Federal University Wukari Emergency Response.
class FuwCrestBadge extends StatelessWidget {
  const FuwCrestBadge({super.key, this.size = 84});

  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final radius = BorderRadius.circular(size * 0.24);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: radius,
        border: Border.all(color: palette.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: palette.cardShadow,
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          'assets/images/app_logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            color: AppColors.navy,
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.shield_rounded,
                  color: Colors.white,
                  size: size * 0.34,
                ),
                const SizedBox(height: 2),
                Text(
                  'FUW',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: size * 0.14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive OpenStreetMap preview for FUW Wukari coordinates (no API key required).
class FuwCampusMapPreview extends StatefulWidget {
  const FuwCampusMapPreview({
    super.key,
    required this.locationLabel,
    required this.latitude,
    required this.longitude,
    this.isLocationEnabled = true,
    this.showResponderMarker = false,
    this.responderLabel,
    this.responderProgress = 0.25,
    this.height = 148,
    this.onRefresh,
  });

  final String locationLabel;
  final double latitude;
  final double longitude;
  final bool isLocationEnabled;
  final bool showResponderMarker;
  final String? responderLabel;
  final double responderProgress;
  final double height;
  final VoidCallback? onRefresh;

  @override
  State<FuwCampusMapPreview> createState() => _FuwCampusMapPreviewState();
}

class _FuwCampusMapPreviewState extends State<FuwCampusMapPreview> {
  final MapController _mapController = MapController();

  @override
  void didUpdateWidget(covariant FuwCampusMapPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.latitude != widget.latitude ||
        oldWidget.longitude != widget.longitude) {
      _mapController.move(
        LatLng(widget.latitude, widget.longitude),
        16.5,
      );
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userPoint = LatLng(widget.latitude, widget.longitude);
    final clampedProgress = widget.responderProgress.clamp(0.0, 1.0);
    final responderPoint = LatLng(
      widget.latitude + 0.0016 * (1.0 - clampedProgress),
      widget.longitude + 0.0018 * (1.0 - clampedProgress),
    );

    final mapBg = isDark
        ? (widget.isLocationEnabled ? const Color(0xFF131C31) : const Color(0xFF171F33))
        : (widget.isLocationEnabled ? const Color(0xFFEBF0F7) : const Color(0xFFF1F5F9));

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: widget.height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: mapBg,
          border: Border.all(color: palette.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _CampusMapGridPainter(
                  isLocationEnabled: widget.isLocationEnabled,
                  showRoute: widget.showResponderMarker,
                  isDark: isDark,
                ),
              ),
            ),

            Positioned.fill(
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: userPoint,
                  initialZoom: 16.5,
                  minZoom: 13,
                  maxZoom: 18.5,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.emergency_app',
                    errorTileCallback: (_, _, _) {},
                  ),
                  if (widget.isLocationEnabled && widget.showResponderMarker)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: [userPoint, responderPoint],
                          color: AppColors.navy,
                          strokeWidth: 3,
                        ),
                      ],
                    ),
                  if (widget.isLocationEnabled)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: userPoint,
                          width: 38,
                          height: 38,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.crimson,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2.5),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x40DC2626),
                                  blurRadius: 10,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.person_pin_circle_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                        if (widget.showResponderMarker)
                          Marker(
                            point: responderPoint,
                            width: 110,
                            height: 58,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.primaryActionBg,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    widget.responderLabel ?? 'Patrol Unit',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: palette.primaryActionFg,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: AppColors.navyLight,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.local_police_rounded,
                                    color: Colors.white,
                                    size: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),

            // Campus Zone Watermark
            Positioned(
              left: 12,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.card.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.isLocationEnabled
                          ? Icons.my_location_rounded
                          : Icons.location_off_rounded,
                      size: 13,
                      color: widget.isLocationEnabled
                          ? AppColors.emerald
                          : AppColors.crimson,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      widget.isLocationEnabled
                          ? 'FUW Campus GPS Active'
                          : 'GPS Signal Off',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: widget.isLocationEnabled
                            ? palette.textPrimary
                            : AppColors.crimson,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (widget.onRefresh != null)
              Positioned(
                right: 10,
                top: 8,
                child: Material(
                  color: palette.card.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    onTap: widget.onRefresh,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        border: Border.all(color: palette.border),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.refresh_rounded,
                        size: 16,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),

            // OSM Attribution
            Positioned(
              right: 12,
              bottom: 48,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.card.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '© OpenStreetMap',
                  style: TextStyle(
                    fontSize: 9,
                    color: palette.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),

            // Bottom coordinate pill
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: palette.card.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      size: 15,
                      color: AppColors.crimson,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        widget.locationLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: palette.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      widget.isLocationEnabled
                          ? '${widget.latitude.toStringAsFixed(4)}°N, ${widget.longitude.toStringAsFixed(4)}°E'
                          : 'No fix',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CampusMapGridPainter extends CustomPainter {
  const _CampusMapGridPainter({
    required this.isLocationEnabled,
    required this.showRoute,
    required this.isDark,
  });

  final bool isLocationEnabled;
  final bool showRoute;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = isDark
          ? const Color(0xFF1E293B)
          : (isLocationEnabled ? const Color(0xFFD7E1EE) : const Color(0xFFE2E8F0))
      ..strokeWidth = 1;

    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final roadPaint = Paint()
      ..color = isDark
          ? const Color(0xFF28354D)
          : Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(0, size.height * 0.58),
      Offset(size.width, size.height * 0.42),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.36, 0),
      Offset(size.width * 0.52, size.height),
      roadPaint,
    );

    if (showRoute && isLocationEnabled) {
      final routePaint = Paint()
        ..color = isDark ? AppColors.darkTextPrimary : AppColors.navy
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke;

      final path = Path()
        ..moveTo(size.width * 0.5 - 26, size.height * 0.5 + 4)
        ..quadraticBezierTo(
          size.width * 0.62,
          size.height * 0.34,
          size.width - 66,
          62,
        );
      canvas.drawPath(path, routePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CampusMapGridPainter oldDelegate) {
    return oldDelegate.isLocationEnabled != isLocationEnabled ||
        oldDelegate.showRoute != showRoute ||
        oldDelegate.isDark != isDark;
  }
}

/// Clear offline/weak-network banner with one-tap cellular call, SMS fallback, and outbox retry.
class OfflineFallbackBanner extends StatelessWidget {
  const OfflineFallbackBanner({
    super.key,
    required this.isOnline,
    required this.queuedCount,
    required this.onCallSecurity,
    required this.onCallClinic,
    required this.onCallFire,
    required this.onSendSms,
    this.onRetrySync,
  });

  final bool isOnline;
  final int queuedCount;
  final VoidCallback onCallSecurity;
  final VoidCallback onCallClinic;
  final VoidCallback onCallFire;
  final VoidCallback onSendSms;
  final VoidCallback? onRetrySync;

  @override
  Widget build(BuildContext context) {
    final title = !isOnline
        ? 'No internet connection — report queued & quick fallback options ready'
        : '$queuedCount report(s) queued offline — ready to sync';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.amberSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.cloud_off_rounded, color: AppColors.amber, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      queuedCount > 0
                          ? '$queuedCount queued alert(s) saved locally. Auto-syncs when data returns.'
                          : 'Cellular calls and SMS work even when mobile data is down.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (queuedCount > 0 && onRetrySync != null)
                TextButton(
                  onPressed: onRetrySync,
                  child: const Text('Retry Now'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(Icons.local_police_rounded, size: 16, color: AppColors.crimson),
                label: const Text('Call Security'),
                onPressed: onCallSecurity,
              ),
              ActionChip(
                avatar: const Icon(Icons.local_hospital_rounded, size: 16, color: AppColors.navy),
                label: const Text('Call Clinic'),
                onPressed: onCallClinic,
              ),
              ActionChip(
                avatar: const Icon(Icons.fire_truck_rounded, size: 16, color: AppColors.amber),
                label: const Text('Call Fire'),
                onPressed: onCallFire,
              ),
              ActionChip(
                avatar: const Icon(Icons.sms_rounded, size: 16, color: AppColors.emerald),
                label: const Text('Send via SMS'),
                onPressed: onSendSms,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
