import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

class ScanButton extends StatefulWidget {
  final bool isScanning;
  final VoidCallback? onPressed;
  final double size;

  const ScanButton({
    super.key,
    required this.isScanning,
    this.onPressed,
    this.size = 72,
  });

  @override
  State<ScanButton> createState() => _ScanButtonState();
}

class _ScanButtonState extends State<ScanButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _pulseAnim = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    if (widget.isScanning) _pulseController.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(ScanButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isScanning && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isScanning && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseAnim,
      builder: (_, child) {
        return Transform.scale(
          scale: widget.isScanning ? _pulseAnim.value : 1.0,
          child: child,
        );
      },
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: widget.isScanning
                ? const LinearGradient(
                    colors: [Color(0xFFFF5252), Color(0xFFFF1744)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : AppColors.primaryGradient,
            boxShadow: [
              BoxShadow(
                color: widget.isScanning
                    ? Colors.redAccent.withOpacity(0.45)
                    : AppColors.primary.withOpacity(0.45),
                blurRadius: 20,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Icon(
            widget.isScanning ? Icons.stop_rounded : Icons.qr_code_scanner,
            color: Colors.white,
            size: widget.size * 0.44,
          ),
        ),
      ),
    );
  }
}

/// A smaller icon-only action button used in the app bar / toolbar.
class IconActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final bool isActive;
  final String? tooltip;
  final Color? activeColor;

  const IconActionButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.isActive = false,
    this.tooltip,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive
        ? (activeColor ?? AppColors.primary)
        : AppColors.textSecondary;

    return Tooltip(
      message: tooltip ?? '',
      child: GestureDetector(
        onTap: onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive
                ? color.withOpacity(0.15)
                : AppColors.cardBackground,
            border: Border.all(
              color: isActive ? color.withOpacity(0.5) : Colors.transparent,
              width: 1,
            ),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
      ),
    );
  }
}
