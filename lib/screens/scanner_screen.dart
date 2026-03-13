import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startScanning());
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

  void _startScanning() {
    // Pass actual screen size so crop math is accurate
    final size = MediaQuery.of(context).size;
    _scannerService.screenWidth = size.width;
    _scannerService.screenHeight = size.height;

    final provider = context.read<CaptureProvider>();
    _scannerService.listenForBarcodes(
      onDetected: (data) async {
        HapticFeedback.mediumImpact();
        await provider.onQRDetected(data);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Full-screen camera preview
          Positioned.fill(
            child: MobileScanner(controller: _scannerService.controller),
          ),

          // Dark overlay with transparent 300×300 scan window
          const ScannerOverlay(scanAreaSize: 300),

          // Top bar
          SafeArea(child: _buildTopBar()),

          // Bottom panel
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildBottomPanel(),
          ),

          // "Saved to Gallery" toast
          Consumer<CaptureProvider>(
            builder: (_, provider, __) {
              if (!provider.justSaved) return const SizedBox.shrink();
              return Positioned(
                top: MediaQuery.of(context).padding.top + 70,
                left: 20,
                right: 20,
                child: _SavedToast(onDismiss: provider.dismissSavedToast),
              );
            },
          ),

          // White flash when processing
          Consumer<CaptureProvider>(
            builder: (_, provider, __) {
              if (provider.appState != AppState.processing) {
                return const SizedBox.shrink();
              }
              return Positioned.fill(
                child: IgnorePointer(
                  child: Container(color: Colors.white.withOpacity(0.3)),
                ),
              );
            },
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
          colors: [Colors.black.withOpacity(0.85), Colors.transparent],
        ),
      ),
      child: Column(
        children: [
          Consumer<CaptureProvider>(
            builder: (_, provider, __) => CaptureCounter(
              count: provider.captureCount,
              label: 'Saved',
            ),
          ),
          const SizedBox(height: 20),
          ScanButton(
            isScanning: true,
            size: 72,
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(height: 10),
          const Text(
            'Tap to stop scanning',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

// ─── Saved Toast ──────────────────────────────────────────────────────────────

class _SavedToast extends StatelessWidget {
  final VoidCallback onDismiss;
  const _SavedToast({required this.onDismiss});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded,
                color: AppColors.success, size: 20),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Saved to Gallery',
                  style: TextStyle(
                    color: AppColors.success,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'QR image saved to "QR Captures" album',
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded,
                size: 16, color: AppColors.textSecondary),
            onPressed: onDismiss,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}
