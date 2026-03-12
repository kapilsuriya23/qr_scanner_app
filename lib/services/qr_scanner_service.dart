import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../models/capture_model.dart';

typedef OnQRDetected = void Function(CaptureModel capture);
typedef OnScanError = void Function(String message);

class QRScannerService {
  QRScannerService._();

  static final QRScannerService instance = QRScannerService._();

  MobileScannerController? _controller;
  StreamSubscription<BarcodeCapture>? _subscription;

  bool _isScanning = false;

  // Tracks the value currently visible in the frame
  String? _currentFrameValue;

  // Tracks the last captured value — reset when frame goes empty
  String? _lastCapturedValue;

  // How long with no QR in frame before we consider camera "moved away"
  static const _clearDelay = Duration(milliseconds: 800);
  Timer? _clearTimer;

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

    // Cancel any previous subscription before reattaching
    _subscription?.cancel();

    _subscription = _controller!.barcodes.listen(
      (capture) => _handleCapture(capture, onDetected),
      onError: (e) {
        debugPrint('QRScannerService stream error: $e');
        onError?.call('Scanner error: $e');
      },
    );
    _isScanning = true;
    debugPrint('QRScannerService: listening for barcodes');
  }

  /// Toggles the device torch / flashlight.
  Future<void> toggleTorch() async {
    try {
      await _controller?.toggleTorch();
    } catch (e) {
      debugPrint('QRScannerService.toggleTorch error: $e');
    }
  }

  /// Stops the camera stream.
  Future<void> stopScanning() async {
    try {
      _clearTimer?.cancel();
      await _subscription?.cancel();
      _subscription = null;
      await _controller?.stop();
      _isScanning = false;
      debugPrint('QRScannerService: stopped');
    } catch (e) {
      debugPrint('QRScannerService.stopScanning error: $e');
    }
  }

  /// Pauses camera (e.g. app backgrounded).
  Future<void> pauseScanning() async {
    try {
      await _controller?.stop();
    } catch (e) {
      debugPrint('QRScannerService.pauseScanning error: $e');
    }
  }

  /// Resumes camera after pause.
  Future<void> resumeScanning() async {
    try {
      await _controller?.start();
    } catch (e) {
      debugPrint('QRScannerService.resumeScanning error: $e');
    }
  }

  /// Releases all resources.
  Future<void> dispose() async {
    _clearTimer?.cancel();
    await _subscription?.cancel();
    _subscription = null;
    await _controller?.dispose();
    _controller = null;
    _isScanning = false;
    _currentFrameValue = null;
    _lastCapturedValue = null;
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  MobileScannerController _buildController() {
    return MobileScannerController(
      // Use normal speed so we get continuous frames including empty ones
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  void _handleCapture(
    BarcodeCapture capture,
    OnQRDetected? onDetected,
  ) {
    final barcodes = capture.barcodes;

    // ── No QR in frame ──────────────────────────────────────────────────────
    if (barcodes.isEmpty) {
      _currentFrameValue = null;

      // Start a timer — if no QR appears within _clearDelay,
      // the camera has moved away and the same QR can be captured again
      _clearTimer?.cancel();
      _clearTimer = Timer(_clearDelay, () {
        _lastCapturedValue = null;
        debugPrint('QRScannerService: frame cleared — ready for next scan');
      });
      return;
    }

    // ── QR detected in frame ────────────────────────────────────────────────
    final rawValue = barcodes.first.rawValue;
    if (rawValue == null || rawValue.isEmpty) return;

    // Cancel the clear timer — QR is still visible
    _clearTimer?.cancel();
    _currentFrameValue = rawValue;

    // Skip if this exact QR was already captured and camera hasn't moved away
    if (rawValue == _lastCapturedValue) return;

    // New QR (or same QR after camera moved away) — capture it
    _lastCapturedValue = rawValue;

    final captureModel = CaptureModel.fromScan(rawValue: rawValue);
    debugPrint('QRScannerService: captured → ${captureModel.displayValue}');
    onDetected?.call(captureModel);
  }
}
