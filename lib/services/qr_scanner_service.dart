import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

// Passes the captured image bytes directly from the BarcodeCapture event
typedef OnQRDetected = Future<void> Function(Uint8List imageBytes);
typedef OnScanError = void Function(String message);

class QRScannerService {
  QRScannerService._();
  static final QRScannerService instance = QRScannerService._();

  MobileScannerController? _controller;
  StreamSubscription<BarcodeCapture>? _subscription;
  bool _isScanning = false;

  String? _lastCapturedValue;
  static const _clearDelay = Duration(milliseconds: 800);
  Timer? _clearTimer;

  bool get isScanning => _isScanning;

  MobileScannerController get controller {
    _controller ??= _buildController();
    return _controller!;
  }

  void listenForBarcodes({
    OnQRDetected? onDetected,
    OnScanError? onError,
  }) {
    _controller ??= _buildController();
    _subscription?.cancel();
    _subscription = _controller!.barcodes.listen(
      (capture) => _handleCapture(capture, onDetected),
      onError: (e) {
        debugPrint('QRScannerService stream error: $e');
        onError?.call('Scanner error: $e');
      },
    );
    _isScanning = true;
  }

  Future<void> toggleTorch() async {
    try {
      await _controller?.toggleTorch();
    } catch (e) {
      debugPrint('QRScannerService.toggleTorch error: $e');
    }
  }

  Future<void> stopScanning() async {
    try {
      _clearTimer?.cancel();
      await _subscription?.cancel();
      _subscription = null;
      await _controller?.stop();
      _isScanning = false;
    } catch (e) {
      debugPrint('QRScannerService.stopScanning error: $e');
    }
  }

  Future<void> pauseScanning() async {
    try {
      await _controller?.stop();
    } catch (_) {}
  }

  Future<void> resumeScanning() async {
    try {
      await _controller?.start();
    } catch (_) {}
  }

  Future<void> cleanUp() async {
    _clearTimer?.cancel();
    await _subscription?.cancel();
    _subscription = null;
    await _controller?.dispose();
    _controller = null;
    _isScanning = false;
    _lastCapturedValue = null;
  }

  // returnImage: true tells the controller to include the camera frame
  // in every BarcodeCapture event as capture.image (Uint8List)
  MobileScannerController _buildController() => MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
        facing: CameraFacing.back,
        torchEnabled: false,
        returnImage: true,
      );

  void _handleCapture(BarcodeCapture capture, OnQRDetected? onDetected) {
    final barcodes = capture.barcodes;

    if (barcodes.isEmpty) {
      _clearTimer?.cancel();
      _clearTimer = Timer(_clearDelay, () {
        _lastCapturedValue = null;
        debugPrint('QRScannerService: frame cleared');
      });
      return;
    }

    final rawValue = barcodes.first.rawValue;
    if (rawValue == null || rawValue.isEmpty) return;

    _clearTimer?.cancel();
    if (rawValue == _lastCapturedValue) return;

    // Get the image that came with this detection event
    final imageBytes = capture.image;
    if (imageBytes == null) {
      debugPrint('QRScannerService: no image in capture, skipping');
      return;
    }

    _lastCapturedValue = rawValue;
    debugPrint(
        'QRScannerService: QR detected with image (${imageBytes.length} bytes)');

    // ignore: discarded_futures
    onDetected?.call(imageBytes);
  }
}
