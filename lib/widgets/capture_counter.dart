import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

class CaptureCounter extends StatelessWidget {
  final int count;
  final String label;
  final VoidCallback? onTap;

  const CaptureCounter({
    super.key,
    required this.count,
    this.label = 'Scans',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: count > 0
                ? AppColors.primary.withOpacity(0.5)
                : AppColors.surface,
            width: 1.2,
          ),
          boxShadow: count > 0
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.15),
                    blurRadius: 12,
                    spreadRadius: 2,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _AnimatedCountDigit(count: count),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedCountDigit extends StatefulWidget {
  final int count;

  const _AnimatedCountDigit({required this.count});

  @override
  State<_AnimatedCountDigit> createState() => _AnimatedCountDigitState();
}

class _AnimatedCountDigitState extends State<_AnimatedCountDigit>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;
  int _previousCount = 0;

  @override
  void initState() {
    super.initState();
    _previousCount = widget.count;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.4), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.4, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
  }

  @override
  void didUpdateWidget(_AnimatedCountDigit oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count != _previousCount) {
      _previousCount = widget.count;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scaleAnim,
      builder: (_, child) {
        return Transform.scale(scale: _scaleAnim.value, child: child);
      },
      child: Text(
        widget.count.toString(),
        style: const TextStyle(
          color: AppColors.textAccent,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// A row of category counters (URL, QR, Barcode, etc.)
class CaptureCounterRow extends StatelessWidget {
  final Map<String, int> counters;

  const CaptureCounterRow({super.key, required this.counters});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: counters.entries
          .map((e) => CaptureCounter(count: e.value, label: e.key))
          .toList(),
    );
  }
}
