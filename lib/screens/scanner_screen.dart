import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../models/capture_model.dart';
import '../providers/capture_provider.dart';
import '../services/qr_scanner_service.dart';
import '../widgets/scanner_overlay.dart';
import '../widgets/scan_button.dart';
import '../widgets/capture_counter.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with WidgetsBindingObserver {
  final QRScannerService _scannerService = QRScannerService.instance;

  bool _torchOn = false;
  bool _isProcessing = false;
  CaptureModel? _lastCapture;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _startScanning();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _scannerService.stopScanning();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _scannerService.pauseScanning();
    } else if (state == AppLifecycleState.resumed) {
      _scannerService.resumeScanning();
    }
  }

  // ─── Scanner ───────────────────────────────────────────────────────────────

  void _startScanning() {
    // Just listen to barcode events — MobileScanner widget starts the camera automatically
    _scannerService.listenForBarcodes(
      onDetected: (capture) {
        if (_isProcessing) return;
        _isProcessing = true;
        HapticFeedback.mediumImpact();

        final provider = context.read<CaptureProvider>();
        provider.addCapture(capture);
        setState(() => _lastCapture = capture);

        Future.delayed(const Duration(milliseconds: 1800), () {
          if (mounted) setState(() => _isProcessing = false);
        });
      },
      onError: (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e), backgroundColor: AppColors.error),
          );
        }
      },
    );
  }

  Future<void> _toggleTorch() async {
    await _scannerService.toggleTorch();
    setState(() => _torchOn = !_torchOn);
  }

  // ─── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera preview
          Positioned.fill(
            child: MobileScanner(
              controller: _scannerService.controller,
            ),
          ),

          // Scanner overlay — scanAreaSize increased to 300
          ScannerOverlay(isScanning: !_isProcessing, scanAreaSize: 300),

          // Top bar
          SafeArea(child: _buildTopBar()),

          // Bottom panel
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomPanel(),
          ),

          // Scan result toast
          if (_lastCapture != null)
            Positioned(
              top: MediaQuery.of(context).padding.top + 70,
              left: 20,
              right: 20,
              child: _ScanResultToast(
                capture: _lastCapture!,
                onDismiss: () => setState(() => _lastCapture = null),
                onCopy: () => Clipboard.setData(
                    ClipboardData(text: _lastCapture!.rawValue)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          IconActionButton(
            icon: Icons.arrow_back_ios_new_rounded,
            onPressed: () => Navigator.pop(context),
          ),
          const Spacer(),
          const Text(
            'Scan QR / Barcode',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          IconActionButton(
            icon: _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
            isActive: _torchOn,
            activeColor: AppColors.warning,
            onPressed: _toggleTorch,
            tooltip: 'Toggle flash',
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.black.withOpacity(0.85),
            Colors.transparent,
          ],
        ),
      ),
      child: Column(
        children: [
          Consumer<CaptureProvider>(
            builder: (_, provider, __) => CaptureCounter(
              count: provider.captureCount,
              label: 'Captured',
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ScanButton(
                isScanning: !_isProcessing,
                size: 72,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Tap to stop scanning',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Scan Result Toast ────────────────────────────────────────────────────────

class _ScanResultToast extends StatelessWidget {
  final CaptureModel capture;
  final VoidCallback onDismiss;
  final VoidCallback onCopy;

  const _ScanResultToast({
    required this.capture,
    required this.onDismiss,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: 1.0,
      duration: const Duration(milliseconds: 300),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.success.withOpacity(0.5)),
          boxShadow: [
            BoxShadow(
              color: AppColors.success.withOpacity(0.2),
              blurRadius: 16,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: AppColors.success, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    capture.typeLabel,
                    style: const TextStyle(
                      color: AppColors.success,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    capture.displayValue,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.copy_rounded,
                  size: 18, color: AppColors.textSecondary),
              onPressed: onCopy,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 4),
            IconButton(
              icon: const Icon(Icons.close_rounded,
                  size: 18, color: AppColors.textSecondary),
              onPressed: onDismiss,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ),
    );
  }
}
