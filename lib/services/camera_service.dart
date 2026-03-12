import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

enum CameraPermissionStatus { granted, denied, permanentlyDenied, restricted }

class CameraService {
  CameraService._();

  static final CameraService instance = CameraService._();

  bool _isCameraAvailable = false;
  bool _hasPermission = false;

  bool get isCameraAvailable => _isCameraAvailable;
  bool get hasPermission => _hasPermission;

  // ─── Public API ────────────────────────────────────────────────────────────

  /// Requests camera permission and returns the result status.
  Future<CameraPermissionStatus> requestPermission() async {
    if (kIsWeb) {
      // Web handles permissions via browser; assume granted.
      _hasPermission = true;
      return CameraPermissionStatus.granted;
    }

    try {
      final status = await Permission.camera.request();
      return _mapPermissionStatus(status);
    } catch (e) {
      debugPrint('CameraService.requestPermission error: $e');
      return CameraPermissionStatus.denied;
    }
  }

  /// Checks the current camera permission status without prompting.
  Future<CameraPermissionStatus> checkPermission() async {
    if (kIsWeb) {
      _hasPermission = true;
      return CameraPermissionStatus.granted;
    }

    try {
      final status = await Permission.camera.status;
      final mapped = _mapPermissionStatus(status);
      _hasPermission = mapped == CameraPermissionStatus.granted;
      return mapped;
    } catch (e) {
      debugPrint('CameraService.checkPermission error: $e');
      return CameraPermissionStatus.denied;
    }
  }

  /// Opens the device app settings so the user can grant permission manually.
  Future<bool> openSettings() async {
    try {
      return await openAppSettings();
    } catch (e) {
      debugPrint('CameraService.openSettings error: $e');
      return false;
    }
  }

  /// Initialises the service: checks permission and camera availability.
  Future<void> initialise() async {
    final status = await checkPermission();
    _hasPermission = status == CameraPermissionStatus.granted;
    _isCameraAvailable = _hasPermission;
    debugPrint(
      'CameraService.initialise: hasPermission=$_hasPermission, '
      'isCameraAvailable=$_isCameraAvailable',
    );
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  CameraPermissionStatus _mapPermissionStatus(PermissionStatus status) {
    switch (status) {
      case PermissionStatus.granted:
      case PermissionStatus.limited:
        _hasPermission = true;
        return CameraPermissionStatus.granted;
      case PermissionStatus.permanentlyDenied:
        _hasPermission = false;
        return CameraPermissionStatus.permanentlyDenied;
      case PermissionStatus.restricted:
        _hasPermission = false;
        return CameraPermissionStatus.restricted;
      default:
        _hasPermission = false;
        return CameraPermissionStatus.denied;
    }
  }
}
