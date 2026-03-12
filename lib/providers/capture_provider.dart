import 'package:flutter/foundation.dart';
import '../models/capture_model.dart';
import '../services/storage_service.dart';
import '../services/qr_scanner_service.dart';
import '../services/camera_service.dart';

enum AppState { idle, scanning, processing, error }

class CaptureProvider extends ChangeNotifier {
  final StorageService _storage = StorageService.instance;
  final QRScannerService _scanner = QRScannerService.instance;
  final CameraService _camera = CameraService.instance;

  // ─── State ─────────────────────────────────────────────────────────────────

  List<CaptureModel> _captures = [];
  AppState _appState = AppState.idle;
  String? _errorMessage;
  CaptureModel? _lastCapture;
  bool _torchOn = false;
  bool _hasPermission = false;

  // ─── Getters ───────────────────────────────────────────────────────────────

  List<CaptureModel> get captures => List.unmodifiable(_captures);
  AppState get appState => _appState;
  String? get errorMessage => _errorMessage;
  CaptureModel? get lastCapture => _lastCapture;
  bool get torchOn => _torchOn;
  bool get hasPermission => _hasPermission;
  bool get isScanning => _appState == AppState.scanning;
  int get captureCount => _captures.length;

  // ─── Initialisation ────────────────────────────────────────────────────────

  Future<void> initialise() async {
    await _storage.init();
    await _loadCaptures();
    await _requestCameraPermission();
  }

  Future<void> _requestCameraPermission() async {
    final status = await _camera.requestPermission();
    _hasPermission = status == CameraPermissionStatus.granted;
    notifyListeners();
  }

  Future<void> _loadCaptures() async {
    _captures = await _storage.loadCaptures();
    notifyListeners();
  }

  // ─── Scanning ──────────────────────────────────────────────────────────────

  Future<void> startScanning() async {
    if (!_hasPermission) {
      await _requestCameraPermission();
      if (!_hasPermission) {
        _setError('Camera permission is required to scan QR codes.');
        return;
      }
    }

    _setState(AppState.scanning);
    // listenForBarcodes only subscribes to events —
    // MobileScanner widget manages camera start/stop automatically
    _scanner.listenForBarcodes(
      onDetected: _onQRDetected,
      onError: _setError,
    );
  }

  Future<void> stopScanning() async {
    await _scanner.stopScanning();
    _setState(AppState.idle);
  }

  Future<void> toggleTorch() async {
    await _scanner.toggleTorch();
    _torchOn = !_torchOn;
    notifyListeners();
  }

  // ─── Capture management ────────────────────────────────────────────────────

  Future<void> addCapture(CaptureModel capture) async {
    _captures.insert(0, capture);
    _lastCapture = capture;
    notifyListeners();
    await _storage.saveCapture(capture);
  }

  Future<void> deleteCapture(String id) async {
    _captures.removeWhere((c) => c.id == id);
    notifyListeners();
    await _storage.deleteCapture(id);
  }

  Future<void> clearAllCaptures() async {
    _captures.clear();
    _lastCapture = null;
    notifyListeners();
    await _storage.clearAllCaptures();
  }

  void dismissLastCapture() {
    _lastCapture = null;
    notifyListeners();
  }

  // ─── Filtering ─────────────────────────────────────────────────────────────

  List<CaptureModel> getByType(CaptureType type) =>
      _captures.where((c) => c.type == type).toList();

  List<CaptureModel> search(String query) {
    final q = query.toLowerCase();
    return _captures
        .where(
          (c) =>
              c.rawValue.toLowerCase().contains(q) ||
              c.typeLabel.toLowerCase().contains(q),
        )
        .toList();
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  void _onQRDetected(CaptureModel capture) {
    _setState(AppState.processing);
    addCapture(capture).then((_) => _setState(AppState.scanning));
  }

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
    _scanner.dispose();
    super.dispose();
  }
}
