import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../../core/models/incident_report.dart';
import '../../core/services/emergency_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/shared_widgets.dart';

class ReportEvidenceScreen extends StatefulWidget {
  const ReportEvidenceScreen({
    super.key,
    required this.service,
    this.initialCategory = IncidentCategory.medical,
    required this.onSubmitted,
  });

  final EmergencyService service;
  final IncidentCategory initialCategory;
  final ValueChanged<IncidentReport> onSubmitted;

  @override
  State<ReportEvidenceScreen> createState() => _ReportEvidenceScreenState();
}

class _ReportEvidenceScreenState extends State<ReportEvidenceScreen> {
  late IncidentCategory _selectedCategory;
  final _descriptionController = TextEditingController();
  final _manualLocationController = TextEditingController();
  final List<String> _attachedPhotos = [];

  Timer? _recordTimer;
  Timer? _playTimer;
  bool _isRecording = false;
  bool _hasVoiceNote = false;
  bool _isPlaying = false;
  int _voiceSeconds = 0;
  int _playProgressSeconds = 0;
  String? _voiceFilePath;

  bool _isRefreshingLocation = false;
  bool _isSubmitting = false;
  bool _submitSucceeded = false;
  String? _submitError;
  String? _locationError;
  String? _pendingClientRequestId;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
  }

  @override
  void didUpdateWidget(covariant ReportEvidenceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialCategory != widget.initialCategory) {
      _selectedCategory = widget.initialCategory;
    }
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _playTimer?.cancel();
    if (_isRecording) {
      unawaited(widget.service.hardware.stopVoiceRecording());
    }
    if (_isPlaying) {
      unawaited(widget.service.hardware.stopVoicePlayback());
    }
    _descriptionController.dispose();
    _manualLocationController.dispose();
    super.dispose();
  }

  Future<void> _showPhotoSourceSheet() async {
    if (_attachedPhotos.length >= 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum of 4 evidence photos attached.')),
      );
      return;
    }

    final fromCamera = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: AppColors.navy),
                title: const Text('Take Photo with Camera'),
                onTap: () => Navigator.pop(context, true),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: AppColors.navy),
                title: const Text('Choose from Gallery'),
                onTap: () => Navigator.pop(context, false),
              ),
            ],
          ),
        ),
      ),
    );

    if (fromCamera == null || !mounted) return;

    final path = await widget.service.hardware.pickImage(fromCamera: fromCamera);
    if (!mounted) return;

    if (path == null) {
      if (fromCamera) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No photo captured or camera permission denied.'),
          ),
        );
      }
      return;
    }

    setState(() {
      _attachedPhotos.add(path);
    });
  }

  void _removePhoto(int index) {
    setState(() => _attachedPhotos.removeAt(index));
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      _recordTimer?.cancel();
      final savedPath = await widget.service.hardware.stopVoiceRecording();
      if (!mounted) return;
      setState(() {
        _isRecording = false;
        _voiceFilePath = savedPath;
        _hasVoiceNote = _voiceSeconds > 0 && savedPath != null;
      });
    } else {
      _playTimer?.cancel();
      await widget.service.hardware.stopVoicePlayback();
      try {
        await widget.service.hardware.startVoiceRecording();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission is required to record voice notes.'),
          ),
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _isRecording = true;
        _isPlaying = false;
        _hasVoiceNote = false;
        _voiceFilePath = null;
        _voiceSeconds = 0;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_voiceSeconds >= 45) {
          _toggleRecording();
        } else {
          setState(() => _voiceSeconds++);
        }
      });
    }
  }

  Future<void> _togglePlayback() async {
    if (!_hasVoiceNote || _voiceFilePath == null) return;
    if (_isPlaying) {
      _playTimer?.cancel();
      await widget.service.hardware.stopVoicePlayback();
      if (mounted) setState(() => _isPlaying = false);
    } else {
      setState(() {
        _isPlaying = true;
        _playProgressSeconds = 0;
      });
      await widget.service.hardware.playVoiceNote(
        _voiceFilePath!,
        onComplete: () {
          _playTimer?.cancel();
          if (mounted) {
            setState(() {
              _isPlaying = false;
              _playProgressSeconds = 0;
            });
          }
        },
      );
      _playTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_playProgressSeconds >= _voiceSeconds) {
          timer.cancel();
          setState(() {
            _isPlaying = false;
            _playProgressSeconds = 0;
          });
        } else {
          setState(() => _playProgressSeconds++);
        }
      });
    }
  }

  Future<void> _clearVoiceNote() async {
    _recordTimer?.cancel();
    _playTimer?.cancel();
    await widget.service.hardware.stopVoicePlayback();
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _hasVoiceNote = false;
      _isPlaying = false;
      _voiceFilePath = null;
      _voiceSeconds = 0;
      _playProgressSeconds = 0;
    });
  }

  Future<void> _refreshLocation() async {
    if (_isRefreshingLocation || _isSubmitting) return;
    setState(() {
      _isRefreshingLocation = true;
      _locationError = null;
    });
    try {
      await widget.service.refreshCampusLocation().timeout(
            const Duration(seconds: 10),
          );
    } on TimeoutException {
      if (mounted) {
        const msg =
            'GPS fix timed out. You can retry or type a manual landmark below.';
        setState(() => _locationError = msg);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(msg),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: _refreshLocation,
            ),
          ),
        );
      }
    } on StateError catch (e) {
      if (mounted) {
        setState(() => _locationError = e.message);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: _refreshLocation,
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        const msg =
            'Could not refresh GPS. Enter a manual location or retry.';
        setState(() => _locationError = msg);
      }
    } finally {
      if (mounted) setState(() => _isRefreshingLocation = false);
    }
  }

  Future<void> _submitReport() async {
    if (_isSubmitting || widget.service.isBusy) return;
    _pendingClientRequestId ??=
        'req-${DateTime.now().microsecondsSinceEpoch}';

    setState(() {
      _isSubmitting = true;
      _submitError = null;
      _submitSucceeded = false;
    });

    try {
      final report = await widget.service
          .submitIncidentReport(
            category: _selectedCategory,
            description: _descriptionController.text,
            photoLabels: _attachedPhotos,
            hasVoiceNote: _hasVoiceNote,
            voiceNoteDurationSeconds: _voiceSeconds,
            manualLocationLabel: _manualLocationController.text,
            clientRequestId: _pendingClientRequestId,
          )
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;
      _pendingClientRequestId = null;
      setState(() {
        _isSubmitting = false;
        _submitSucceeded = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            report.status == IncidentStatus.queuedOffline
                ? 'No internet — ${report.id} saved locally & queued for auto-sync.'
                : 'Emergency alert ${report.id} dispatched!',
          ),
          backgroundColor: report.status == IncidentStatus.queuedOffline
              ? AppColors.amber
              : AppColors.emerald,
          duration: const Duration(seconds: 3),
        ),
      );
      widget.onSubmitted(report);
    } on TimeoutException {
      if (mounted) {
        const msg =
            'Network timed out while sending alert. Tap Retry or call Security.';
        setState(() {
          _isSubmitting = false;
          _submitError = msg;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(msg),
            action: SnackBarAction(label: 'Retry', onPressed: _submitReport),
          ),
        );
      }
    } on SocketException {
      if (mounted) {
        const msg =
            'No internet connection. Reconnect and tap Retry, or call Security directly.';
        setState(() {
          _isSubmitting = false;
          _submitError = msg;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(msg),
            action: SnackBarAction(label: 'Retry', onPressed: _submitReport),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        const msg =
            'Failed to submit report. Tap Retry or call Security directly.';
        setState(() {
          _isSubmitting = false;
          _submitError = msg;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(msg),
            action: SnackBarAction(label: 'Retry', onPressed: _submitReport),
          ),
        );
      }
    }
  }

  String _formatDuration(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  String _formatClock(DateTime? time) {
    if (time == null) return 'Approx.';
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    final s = time.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final location = widget.service.currentLocation;
    final gpsEnabled = widget.service.permissions.locationGranted;

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        title: const Text('Report & Evidence'),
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
                onSendSms: () => widget.service.sendEmergencySmsFallback(
                  category: _selectedCategory,
                  manualLocationLabel: _manualLocationController.text,
                ),
                onRetrySync: () => widget.service.syncOfflineQueue(),
              ),
              const SizedBox(height: 14),
            ],
            // Incident Type Selector
            const Text('Incident Category', style: AppTypography.titleLg),
            const SizedBox(height: 10),
            FuwCard(
              padding: const EdgeInsets.all(14),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: IncidentCategory.values.map((category) {
                  final selected = category == _selectedCategory;
                  return ChoiceChip(
                    selected: selected,
                    label: Text(category.displayName),
                    avatar: Icon(
                      category.icon,
                      size: 16,
                      color: selected ? palette.primaryActionFg : palette.textPrimary,
                    ),
                    selectedColor: palette.primaryActionBg,
                    backgroundColor: palette.elevated,
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: selected ? palette.primaryActionFg : palette.textPrimary,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    side: BorderSide.none,
                    onSelected: (_) => setState(() => _selectedCategory = category),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 18),

            // Photo Evidence Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Photo Evidence (Optional)', style: AppTypography.titleLg),
                Text(
                  'Compressed • ${_attachedPhotos.length}/4',
                  style: AppTypography.bodySm,
                ),
              ],
            ),
            const SizedBox(height: 10),
            FuwCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_attachedPhotos.isEmpty)
                    InkWell(
                      onTap: _showPhotoSourceSheet,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 22),
                        decoration: BoxDecoration(
                          color: AppColors.canvas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.borderStrong,
                            style: BorderStyle.solid,
                          ),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.add_a_photo_rounded,
                              size: 28,
                              color: AppColors.navy,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Tap to capture or attach photo',
                              style: AppTypography.titleMd,
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Helps responders assess scene severity',
                              style: AppTypography.bodySm,
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ...List.generate(_attachedPhotos.length, (index) {
                          final photoPath = _attachedPhotos[index];
                          final isLocalFile = !photoPath.startsWith('simulated://') &&
                              File(photoPath).existsSync();
                          return Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              color: AppColors.navy.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.borderStrong),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (isLocalFile)
                                  Image.file(
                                    File(photoPath),
                                    fit: BoxFit.cover,
                                  )
                                else
                                  Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.image_rounded,
                                          color: AppColors.navy,
                                          size: 28,
                                        ),
                                        const SizedBox(height: 4),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 6),
                                          child: Text(
                                            photoPath.split(RegExp(r'[/\\]')).last,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.navy,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: InkWell(
                                    onTap: () => _removePhoto(index),
                                    child: Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: const BoxDecoration(
                                        color: AppColors.crimson,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        color: Colors.white,
                                        size: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        if (_attachedPhotos.length < 4)
                          InkWell(
                            onTap: _showPhotoSourceSheet,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                color: AppColors.canvas,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.borderStrong),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_rounded, color: AppColors.navy),
                                  SizedBox(height: 4),
                                  Text(
                                    'Add Photo',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Voice Note Recorder
            const Text('Voice Note (Optional)', style: AppTypography.titleLg),
            const SizedBox(height: 10),
            FuwCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      InkWell(
                        onTap: _toggleRecording,
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: _isRecording ? AppColors.crimson : AppColors.navy,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isRecording
                                  ? 'Recording voice note...'
                                  : _hasVoiceNote
                                      ? 'Voice note ready'
                                      : 'Tap mic to record audio',
                              style: AppTypography.titleMd,
                            ),
                            const SizedBox(height: 6),
                            _VoiceWaveformBar(
                              isActive: _isRecording || _isPlaying,
                              hasAudio: _hasVoiceNote,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _formatDuration(
                              _isPlaying ? _playProgressSeconds : _voiceSeconds,
                            ),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy,
                            ),
                          ),
                          const Text(
                            '45s max',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (_hasVoiceNote) ...[
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: _togglePlayback,
                          icon: Icon(
                            _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            color: AppColors.navy,
                          ),
                          label: Text(_isPlaying ? 'Pause' : 'Play'),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: _clearVoiceNote,
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.crimson),
                          label: const Text(
                            'Clear',
                            style: TextStyle(color: AppColors.crimson),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Location Details & Description
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Location & Additional Details', style: AppTypography.titleLg),
                TextButton.icon(
                  onPressed: (_isRefreshingLocation || _isSubmitting)
                      ? null
                      : _refreshLocation,
                  icon: _isRefreshingLocation
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location_rounded, size: 17),
                  label: const Text('Refresh Location'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FuwCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: gpsEnabled ? AppColors.emeraldSoft : AppColors.crimsonSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          gpsEnabled ? Icons.location_on_rounded : Icons.location_off_rounded,
                          color: gpsEnabled ? AppColors.emerald : AppColors.crimson,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              gpsEnabled
                                  ? (location.isLastKnown
                                      ? '${location.name} (Last-known)'
                                      : location.name)
                                  : 'GPS Unavailable (Fallback Ready)',
                              style: AppTypography.titleMd,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              gpsEnabled
                                  ? '${location.latitude.toStringAsFixed(5)}, ${location.longitude.toStringAsFixed(5)}'
                                      '${location.accuracyMeters != null ? ' • ±${location.accuracyMeters!.toStringAsFixed(0)}m' : ''}'
                                      ' • ${_formatClock(location.timestamp)}'
                                  : 'Fallback: ${location.latitude.toStringAsFixed(5)}, ${location.longitude.toStringAsFixed(5)} (or type landmark below)',
                              style: AppTypography.bodySm,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (_locationError != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.amberSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline_rounded, size: 17, color: AppColors.amber),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _locationError!,
                              style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                            ),
                          ),
                          TextButton(
                            onPressed: _isRefreshingLocation ? null : _refreshLocation,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: _manualLocationController,
                    enabled: !_isSubmitting,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Campus Landmark / Room (Fallback / Extra Context)',
                      hintText: 'e.g. Science Block B, 2nd Floor Lab, or Hostel C Gate',
                      prefixIcon: Icon(Icons.place_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _descriptionController,
                    enabled: !_isSubmitting,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Brief Description (Optional)',
                      hintText: 'e.g. Room number, injuries, or suspect direction...',
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            if (_submitError != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.crimsonSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.crimson.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.crimson),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _submitError!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.crimson,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _isSubmitting ? null : _submitReport,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ] else if (_submitSucceeded) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: AppColors.emerald),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Emergency alert dispatched to FUW Security Control.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.emerald,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            const SizedBox(height: 6),

            // Submit CTA
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submitReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.crimson,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.3,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
                label: Text(
                  _isSubmitting ? 'DISPATCHING ALERT...' : 'SUBMIT EMERGENCY ALERT',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VoiceWaveformBar extends StatelessWidget {
  const _VoiceWaveformBar({
    required this.isActive,
    required this.hasAudio,
  });

  final bool isActive;
  final bool hasAudio;

  static const _heights = [6.0, 14.0, 22.0, 10.0, 18.0, 24.0, 12.0, 20.0, 9.0, 16.0, 22.0, 11.0, 15.0, 7.0];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_heights.length, (i) {
        final color = isActive
            ? AppColors.crimson
            : hasAudio
                ? AppColors.navy
                : AppColors.borderStrong;
        return Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 1.5),
            height: isActive ? _heights[i] : (hasAudio ? _heights[i] * 0.75 : 5),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        );
      }),
    );
  }
}
