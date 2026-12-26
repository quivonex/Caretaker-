import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../api/api_exception.dart';
import '../api/upload_file.dart';

/// A GPS fix that passed the mock-location check.
class LiveFix {
  const LiveFix(this.latitude, this.longitude, this.accuracy,
      {this.isMocked = false});

  final double latitude;
  final double longitude;
  final double accuracy;
  final bool isMocked;

  /// Fields for the attendance API with a check_in / check_out [prefix].
  Map<String, dynamic> fields(String prefix) => <String, dynamic>{
        '${prefix}_latitude': latitude.toStringAsFixed(6),
        '${prefix}_longitude': longitude.toStringAsFixed(6),
        '${prefix}_accuracy': accuracy.toStringAsFixed(1),
        '${prefix}_location':
            '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}',
        // Sent so the server can verify mock-location status.
        'is_mocked': isMocked ? 'true' : 'false',
      };
}

/// Current location and live photo for caretaker attendance.
class LiveCapture {
  LiveCapture._();

  /// Reads the current location. Refuses when GPS is off, permission is
  /// denied, or the location comes from a mock-location app.
  static Future<LiveFix> location() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const ApiException('Please turn on location (GPS) and try again.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const ApiException(
          'Location permission is needed to mark attendance.');
    }
    if (permission == LocationPermission.deniedForever) {
      await Geolocator.openAppSettings();
      throw const ApiException(
          'Location permission is blocked. Allow it in app settings.');
    }

    final Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 25),
        ),
      );
    } catch (_) {
      throw const ApiException(
          'Could not get your location. Move to an open area and try again.');
    }

    // Android reports locations from mock-location / fake-GPS apps.
    if (position.isMocked) {
      throw const ApiException(
          'Fake (mock) location detected. Turn off mock location apps '
          'and try again.');
    }
    return LiveFix(position.latitude, position.longitude, position.accuracy,
        isMocked: position.isMocked);
  }

  /// Opens the camera (front camera, no gallery) for a live photo.
  /// Returns null when the caretaker closes the camera.
  static Future<UploadFile?> photo() async {
    final shot = await ImagePicker().pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      imageQuality: 70,
      maxWidth: 1280,
    );
    if (shot == null) return null;
    final bytes = await shot.readAsBytes();
    final name = shot.name.isNotEmpty
        ? shot.name
        : 'attendance_${DateTime.now().millisecondsSinceEpoch}.jpg';
    if (kDebugMode) debugPrint('Attendance photo: ${bytes.length} bytes');
    return UploadFile(name: name, bytes: bytes);
  }
}
