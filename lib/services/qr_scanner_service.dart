import 'package:flutter/foundation.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/capture_model.dart';

typedef OnQRDetected = void Function(CaptureModel capture);
typedef OnScanError = void Function(String message);

class QRScannerService {
  QRScannerService._();

  static final QRScannerService instance = QRScannerService._();

  MobileScannerController? _controller;
  bool _isScanning = false;
  String? _lastScannedValue;
  DateTime? _lastScanTime;

  // Debounce duration — avoids duplicate scans of the same code
  static const _debounceDuration = Duration(milliseconds: 1500);

  // ─── Public API ────────────────────────────────────────────────────────────

  bool get isScanning => _isScanning;

  MobileScannerController get controller {
    _controller ??= _buildController();
    return _controller!;
  }

  /// Subscribes to barcode events only.
  /// The [MobileScanner] widget manages camera start/stop automatically.
  void listenForBarcodes({
    OnQRDetected? onDetected,
    OnScanError? onError,
  }) {
    _controller ??= _buildController();
    _controller!.barcodes.listen(
      (capture) => _handleCapture(capture, onDetected),
      onError: (e) {
        debugPrint('QRScannerService stream error: $e');
        onError?.call('Scanner error: $e');
      },
    );
    _isScanning = true;
  }

  /// Starts the scanner. Call [onDetected] for every new, debounced barcode.
  Future<void> startScanning({
    OnQRDetected? onDetected,
    OnScanError? onError,
  }) async {
    if (_isScanning) return;

    try {
      _controller ??= _buildController();

      _controller!.barcodes.listen(
        (capture) => _handleCapture(capture, onDetected),
        onError: (e) {
          debugPrint('QRScannerService stream error: $e');
          onError?.call('Scanner error: $e');
        },
      );

      _isScanning = true;
      debugPrint('QRScannerService: scanning started');
    } catch (e) {
      debugPrint('QRScannerService.startScanning error: $e');
      onError?.call('Failed to start scanner: $e');
    }
  }

  /// Stops the scanner and disposes the controller.
  Future<void> stopScanning() async {
    if (!_isScanning) return;
    try {
      await _controller?.stop();
      _isScanning = false;
      debugPrint('QRScannerService: scanning stopped');
    } catch (e) {
      debugPrint('QRScannerService.stopScanning error: $e');
    }
  }

  /// Toggles the device torch / flashlight.
  Future<void> toggleTorch() async {
    try {
      await _controller?.toggleTorch();
    } catch (e) {
      debugPrint('QRScannerService.toggleTorch error: $e');
    }
  }

  /// Switches between front and back camera.
  Future<void> switchCamera() async {
    try {
      await _controller?.switchCamera();
    } catch (e) {
      debugPrint('QRScannerService.switchCamera error: $e');
    }
  }

  /// Pauses scanning (e.g., while processing a result).
  Future<void> pauseScanning() async {
    try {
      await _controller?.stop();
    } catch (e) {
      debugPrint('QRScannerService.pauseScanning error: $e');
    }
  }

  /// Resumes scanning after a pause.
  Future<void> resumeScanning() async {
    try {
      await _controller?.start();
    } catch (e) {
      debugPrint('QRScannerService.resumeScanning error: $e');
    }
  }

  /// Releases all resources.
  Future<void> dispose() async {
    await _controller?.dispose();
    _controller = null;
    _isScanning = false;
    _lastScannedValue = null;
    _lastScanTime = null;
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  MobileScannerController _buildController() {
    return MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  void _handleCapture(
    BarcodeCapture capture,
    OnQRDetected? onDetected,
  ) {
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final barcode = barcodes.first;
    final rawValue = barcode.rawValue;
    if (rawValue == null || rawValue.isEmpty) return;

    // Debounce
    final now = DateTime.now();
    if (_lastScannedValue == rawValue &&
        _lastScanTime != null &&
        now.difference(_lastScanTime!) < _debounceDuration) {
      return;
    }

    _lastScannedValue = rawValue;
    _lastScanTime = now;

    final captureModel = CaptureModel.fromScan(rawValue: rawValue);
    debugPrint('QRScannerService: detected → ${captureModel.displayValue}');
    onDetected?.call(captureModel);
  }
}
