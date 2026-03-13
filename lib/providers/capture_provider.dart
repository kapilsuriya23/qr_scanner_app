//import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../models/capture_model.dart';
import '../services/storage_service.dart';
import '../services/gallery_service.dart';
import '../services/qr_scanner_service.dart';
import '../services/camera_service.dart';
import '../core/utils/image_crop_util.dart';

enum AppState { idle, scanning, processing, error }

class CaptureProvider extends ChangeNotifier {
  final StorageService _storage = StorageService.instance;
  final GalleryService _gallery = GalleryService.instance;
  final QRScannerService _scanner = QRScannerService.instance;
  final CameraService _camera = CameraService.instance;

  // The scan frame size in logical pixels — must match ScannerOverlay
  static const double scanAreaSize = 300.0;

  List<CaptureModel> _captures = [];
  AppState _appState = AppState.idle;
  String? _errorMessage;
  bool _hasPermission = false;
  bool _justSaved = false;
  bool _isProcessing = false;

  List<CaptureModel> get captures => List.unmodifiable(_captures);
  AppState get appState => _appState;
  String? get errorMessage => _errorMessage;
  bool get hasPermission => _hasPermission;
  bool get isScanning => _appState == AppState.scanning;
  int get captureCount => _captures.length;
  bool get justSaved => _justSaved;

  // ─── Init ──────────────────────────────────────────────────────────────────

  Future<void> initialise() async {
    await _storage.init();
    _captures = await _storage.loadCaptures();
    await _requestCameraPermission();
    notifyListeners();
  }

  Future<void> _requestCameraPermission() async {
    final status = await _camera.requestPermission();
    _hasPermission = status == CameraPermissionStatus.granted;
  }

  // ─── Scanning ──────────────────────────────────────────────────────────────

  Future<void> startScanning() async {
    if (!_hasPermission) {
      await _requestCameraPermission();
      if (!_hasPermission) {
        _setError('Camera permission is required.');
        return;
      }
    }
    _setState(AppState.scanning);
    _scanner.listenForBarcodes(
      onDetected: onQRDetected,
      onError: _setError,
    );
  }

  Future<void> stopScanning() async {
    await _scanner.stopScanning();
    _setState(AppState.idle);
  }

  Future<void> toggleTorch() async {
    await _scanner.toggleTorch();
    notifyListeners();
  }

  // ─── QR detected → crop to scan area → save to gallery ────────────────────

  Future<void> onQRDetected(QRCaptureData data) async {
    if (_isProcessing) return;
    _isProcessing = true;
    _setState(AppState.processing);

    try {
      // Crop the full camera frame down to just the scan area square
      final croppedBytes = await cropToScanArea(
        rawBytes: data.imageBytes,
        scanAreaSize: scanAreaSize,
        screenWidth: data.screenWidth,
        screenHeight: data.screenHeight,
      );

      final bytesToSave = croppedBytes ?? data.imageBytes; // fallback to full

      final savedPath = await _gallery.saveImageToGallery(bytesToSave);

      if (savedPath != null) {
        final capture = CaptureModel.fromImagePath(savedPath);
        _captures.insert(0, capture);
        _justSaved = true;
        await _storage.saveCapture(capture);
        notifyListeners();

        Future.delayed(const Duration(milliseconds: 2500), () {
          _justSaved = false;
          notifyListeners();
        });
      } else {
        _setError('Failed to save image to gallery.');
      }
    } catch (e) {
      debugPrint('CaptureProvider.onQRDetected error: $e');
      _setError('Could not save image.');
    }

    _isProcessing = false;
    _setState(AppState.scanning);
  }

  // ─── Manage ────────────────────────────────────────────────────────────────

  Future<void> deleteCapture(String id) async {
    _captures.removeWhere((c) => c.id == id);
    notifyListeners();
    await _storage.deleteCapture(id);
  }

  Future<void> clearAllCaptures() async {
    _captures.clear();
    notifyListeners();
    await _storage.clearAll();
  }

  void dismissSavedToast() {
    _justSaved = false;
    notifyListeners();
  }

  // ─── Private ───────────────────────────────────────────────────────────────

  void _setState(AppState state) {
    _appState = state;
    if (state != AppState.error) _errorMessage = null;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    _appState = AppState.error;
    notifyListeners();
  }

  @override
  void dispose() {
    // ignore: discarded_futures
    _scanner.cleanUp();
    super.dispose();
  }
}
