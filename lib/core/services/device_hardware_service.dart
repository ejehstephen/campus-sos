import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/app_user.dart';

/// Coordinates returned by [DeviceHardwareService], including accuracy and fallback metadata.
class GpsCoordinates {
  const GpsCoordinates({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
    this.timestamp,
    this.isLastKnown = false,
  });

  final double latitude;
  final double longitude;
  final double? accuracyMeters;
  final DateTime? timestamp;
  final bool isLastKnown;
}

/// Abstraction over device hardware plugins (GPS, Camera/Gallery, Mic, Audio, Calls, Permissions).
/// Allows [RealDeviceHardwareService] on devices and [SimulatedDeviceHardwareService] in tests.
abstract class DeviceHardwareService {
  Future<PermissionStatusState> syncPermissions();
  Future<bool> requestLocationPermission();
  Future<bool> requestCameraPermission();
  Future<bool> requestMicrophonePermission();
  Future<void> openSystemSettings();

  Future<GpsCoordinates?> getCurrentCoordinates();
  Stream<GpsCoordinates> watchCoordinates();
  Future<String?> reverseGeocode({
    required double latitude,
    required double longitude,
  });
  Future<String?> pickImage({required bool fromCamera});

  Future<void> startVoiceRecording();
  Future<String?> stopVoiceRecording();
  Future<void> playVoiceNote(String filePath, {VoidCallback? onComplete});
  Future<void> stopVoicePlayback();

  Future<bool> makePhoneCall(String phoneNumber);
  Future<bool> sendSms({required String phoneNumber, required String body});
  Future<bool> hasInternetConnection();
  Future<List<Map<String, dynamic>>> loadOfflineOutbox();
  Future<void> saveOfflineOutbox(List<Map<String, dynamic>> items);

  void dispose();
}

/// Real device implementation backed by geolocator, image_picker, record,
/// audioplayers, url_launcher, and permission_handler.
class RealDeviceHardwareService implements DeviceHardwareService {
  RealDeviceHardwareService()
      : _imagePicker = ImagePicker(),
        _recorder = AudioRecorder();

  final ImagePicker _imagePicker;
  final AudioRecorder _recorder;
  AudioPlayer? _player;

  AudioPlayer get _audioPlayer => _player ??= AudioPlayer();

  StreamSubscription<void>? _playerCompleteSub;
  String? _activeRecordingPath;

  Future<T> _safeCall<T>(Future<T> Function() action, T fallback) async {
    try {
      return await action();
    } on MissingPluginException {
      return fallback;
    } on PlatformException {
      return fallback;
    }
  }

  Future<bool> _requestPermission(Permission permission) {
    return _safeCall(() async {
      var status = await permission.status;
      if (!status.isGranted) {
        status = await permission.request();
      }
      return status.isGranted;
    }, false);
  }

  @override
  Future<PermissionStatusState> syncPermissions() async {
    final loc = await _safeCall(() => Permission.locationWhenInUse.isGranted, false);
    final mic = await _safeCall(() => Permission.microphone.isGranted, false);
    final cam = await _safeCall(() => Permission.camera.isGranted, false);
    return PermissionStatusState(
      locationGranted: loc,
      microphoneGranted: mic,
      cameraGranted: cam,
    );
  }

  @override
  Future<bool> requestLocationPermission() async {
    final serviceEnabled = await _safeCall(
      () => Geolocator.isLocationServiceEnabled(),
      false,
    );
    if (!serviceEnabled) {
      return false;
    }
    return _requestPermission(Permission.locationWhenInUse);
  }

  @override
  Future<bool> requestCameraPermission() => _requestPermission(Permission.camera);

  @override
  Future<bool> requestMicrophonePermission() =>
      _requestPermission(Permission.microphone);

  @override
  Future<void> openSystemSettings() async {
    await _safeCall(() => openAppSettings(), false);
  }

  @override
  Future<GpsCoordinates?> getCurrentCoordinates() async {
    final granted = await requestLocationPermission();
    if (!granted) return null;

    final live = await _safeCall<GpsCoordinates?>(() async {
      try {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 8),
          ),
        );
        return GpsCoordinates(
          latitude: position.latitude,
          longitude: position.longitude,
          accuracyMeters: position.accuracy,
          timestamp: position.timestamp,
        );
      } on TimeoutException {
        return null;
      }
    }, null);

    if (live != null) return live;

    // Graceful fallback when GPS times out indoors or under cover.
    return _safeCall<GpsCoordinates?>(() async {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown == null) return null;
      return GpsCoordinates(
        latitude: lastKnown.latitude,
        longitude: lastKnown.longitude,
        accuracyMeters: lastKnown.accuracy,
        timestamp: lastKnown.timestamp,
        isLastKnown: true,
      );
    }, null);
  }

  @override
  Stream<GpsCoordinates> watchCoordinates() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 8,
      ),
    )
        .map(
          (position) => GpsCoordinates(
            latitude: position.latitude,
            longitude: position.longitude,
            accuracyMeters: position.accuracy,
            timestamp: position.timestamp,
          ),
        )
        .handleError((_) {});
  }

  @override
  Future<String?> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 4);
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': latitude.toStringAsFixed(6),
        'lon': longitude.toStringAsFixed(6),
        'zoom': '18',
        'addressdetails': '1',
      });
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 4));
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'com.example.emergency_app/1.0',
      );
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(const Duration(seconds: 4));
      if (response.statusCode != 200) return null;

      final body = await response.transform(utf8.decoder).join();
      final json = jsonDecode(body) as Map<String, dynamic>;
      final address = json['address'] as Map<String, dynamic>?;
      final name = json['name'] as String?;

      if (address != null) {
        final primary = name?.trim().isNotEmpty == true
            ? name!.trim()
            : (address['amenity'] ??
                    address['building'] ??
                    address['road'] ??
                    address['pedestrian'] ??
                    address['neighbourhood'] ??
                    address['suburb'])
                ?.toString();
        final secondary = (address['road'] != null &&
                address['road'].toString() != primary)
            ? address['road'].toString()
            : (address['suburb'] ??
                    address['town'] ??
                    address['city'] ??
                    address['state'])
                ?.toString();

        if (primary != null && primary.isNotEmpty) {
          if (secondary != null && secondary.isNotEmpty && secondary != primary) {
            return '$primary, $secondary';
          }
          return primary;
        }
      }

      final displayName = json['display_name'] as String?;
      if (displayName != null && displayName.trim().isNotEmpty) {
        return displayName.split(',').take(2).map((s) => s.trim()).join(', ');
      }
      return null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<String?> pickImage({required bool fromCamera}) async {
    if (fromCamera) {
      final granted = await requestCameraPermission();
      if (!granted) return null;
    }

    return _safeCall<String?>(() async {
      final XFile? file = await _imagePicker.pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 65,
        maxWidth: 1280,
        maxHeight: 1280,
      );
      return file?.path;
    }, null);
  }

  @override
  Future<void> startVoiceRecording() async {
    final granted = await requestMicrophonePermission();
    if (!granted) {
      throw StateError('Microphone permission denied.');
    }

    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}${Platform.pathSeparator}fuw_voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    _activeRecordingPath = path;

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 48000,
        sampleRate: 22050,
        numChannels: 1,
      ),
      path: path,
    );
  }

  @override
  Future<String?> stopVoiceRecording() async {
    return _safeCall<String?>(() async {
      final path = await _recorder.stop();
      return path ?? _activeRecordingPath;
    }, _activeRecordingPath);
  }

  @override
  Future<void> playVoiceNote(String filePath, {VoidCallback? onComplete}) async {
    await _safeCall(() async {
      await _playerCompleteSub?.cancel();
      _playerCompleteSub = _audioPlayer.onPlayerComplete.listen((_) {
        onComplete?.call();
      });
      await _audioPlayer.play(DeviceFileSource(filePath));
    }, null);
  }

  @override
  Future<void> stopVoicePlayback() async {
    await _safeCall(() async => _player?.stop(), null);
  }

  @override
  Future<bool> makePhoneCall(String phoneNumber) async {
    final sanitized = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri(scheme: 'tel', path: sanitized);
    return _safeCall(() async {
      if (await canLaunchUrl(uri)) {
        return launchUrl(uri);
      }
      return false;
    }, false);
  }

  @override
  Future<bool> sendSms({
    required String phoneNumber,
    required String body,
  }) async {
    final sanitized = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri(
      scheme: 'sms',
      path: sanitized,
      queryParameters: {'body': body},
    );
    return _safeCall(() async {
      if (await canLaunchUrl(uri)) {
        return launchUrl(uri);
      }
      return false;
    }, false);
  }

  @override
  Future<bool> hasInternetConnection() async {
    try {
      final result = await InternetAddress.lookup('dns.google')
          .timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<File> _outboxFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}fuw_offline_outbox.json');
  }

  @override
  Future<List<Map<String, dynamic>>> loadOfflineOutbox() async {
    return _safeCall<List<Map<String, dynamic>>>(() async {
      final file = await _outboxFile();
      if (!await file.exists()) return const [];
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.whereType<Map<String, dynamic>>().toList();
    }, const []);
  }

  @override
  Future<void> saveOfflineOutbox(List<Map<String, dynamic>> items) async {
    await _safeCall<void>(() async {
      final file = await _outboxFile();
      await file.writeAsString(jsonEncode(items), flush: true);
    }, null);
  }

  @override
  void dispose() {
    _playerCompleteSub?.cancel();
    _recorder.dispose();
    _player?.dispose();
  }
}

/// Safe fallback / test implementation that simulates hardware without platform channels.
class SimulatedDeviceHardwareService implements DeviceHardwareService {
  SimulatedDeviceHardwareService({
    this.simulatedOnline = true,
    this.positionStream,
    this.onReverseGeocode,
  });

  bool simulatedOnline;
  final Stream<GpsCoordinates>? positionStream;
  final Future<String?> Function(double lat, double lng)? onReverseGeocode;
  PermissionStatusState _state = const PermissionStatusState();
  int _photoCount = 0;
  List<Map<String, dynamic>> _outbox = [];

  @override
  Future<PermissionStatusState> syncPermissions() async => _state;

  @override
  Future<bool> requestLocationPermission() async {
    _state = _state.copyWith(locationGranted: true);
    return true;
  }

  @override
  Future<bool> requestCameraPermission() async {
    _state = _state.copyWith(cameraGranted: true);
    return true;
  }

  @override
  Future<bool> requestMicrophonePermission() async {
    _state = _state.copyWith(microphoneGranted: true);
    return true;
  }

  @override
  Future<void> openSystemSettings() async {}

  @override
  Future<GpsCoordinates?> getCurrentCoordinates() async {
    return GpsCoordinates(
      latitude: 7.8446,
      longitude: 9.7768,
      accuracyMeters: 8.5,
      timestamp: DateTime.now(),
    );
  }

  @override
  Stream<GpsCoordinates> watchCoordinates() =>
      positionStream ?? const Stream.empty();

  @override
  Future<String?> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    if (onReverseGeocode != null) {
      return onReverseGeocode!(latitude, longitude);
    }
    return null;
  }

  @override
  Future<String?> pickImage({required bool fromCamera}) async {
    _photoCount++;
    return 'simulated://Evidence_$_photoCount.jpg';
  }

  @override
  Future<void> startVoiceRecording() async {}

  @override
  Future<String?> stopVoiceRecording() async => 'simulated://voice_note.m4a';

  @override
  Future<void> playVoiceNote(String filePath, {VoidCallback? onComplete}) async {}

  @override
  Future<void> stopVoicePlayback() async {}

  @override
  Future<bool> makePhoneCall(String phoneNumber) async => true;

  @override
  Future<bool> sendSms({
    required String phoneNumber,
    required String body,
  }) async =>
      true;

  @override
  Future<bool> hasInternetConnection() async => simulatedOnline;

  @override
  Future<List<Map<String, dynamic>>> loadOfflineOutbox() async =>
      List<Map<String, dynamic>>.from(_outbox);

  @override
  Future<void> saveOfflineOutbox(List<Map<String, dynamic>> items) async {
    _outbox = List<Map<String, dynamic>>.from(items);
  }

  @override
  void dispose() {}
}
