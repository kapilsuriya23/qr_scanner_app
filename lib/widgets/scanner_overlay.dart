import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

class ScannerOverlay extends StatelessWidget {
  final double scanAreaSize;
  final bool isScanning;

  const ScannerOverlay({
    super.key,
    this.scanAreaSize = 260,
    this.isScanning = true,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Fully opaque dark overlay with a transparent rectangular cutout.
        // Using a SaveLayer so BlendMode.clear punches a true hole,
        // removing any teal/cyan tint mobile_scanner draws internally.
        CustomPaint(
          painter: _OverlayPainter(scanAreaSize: scanAreaSize),
          child: const SizedBox.expand(),
        ),
        // Corner bracket decorations
        Center(
          child: SizedBox(
            width: scanAreaSize,
            height: scanAreaSize,
            child: CustomPaint(painter: _CornerPainter()),
          ),
        ),
      ],
    );
  }
}

// ─── Painters ─────────────────────────────────────────────────────────────────

class _OverlayPainter extends CustomPainter {
  final double scanAreaSize;

  _OverlayPainter({required this.scanAreaSize});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final half = scanAreaSize / 2;
    final holeRect = Rect.fromLTRB(cx - half, cy - half, cx + half, cy + half);
    final holeRRect =
        RRect.fromRectAndRadius(holeRect, const Radius.circular(12));

    // Save a layer so BlendMode.clear works correctly
    canvas.saveLayer(Offset.zero & size, Paint());

    // Draw fully opaque black over the entire screen
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = const Color(0xE5000000), // ~90% opaque black
    );

    // Punch a clean transparent hole where the camera should show through
    canvas.drawRRect(
      holeRRect,
      Paint()..blendMode = BlendMode.clear,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(_OverlayPainter oldDelegate) =>
      oldDelegate.scanAreaSize != scanAreaSize;
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.scannerCorner
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const length = 28.0;
    const r = 10.0;
    final w = size.width;
    final h = size.height;

    _drawCorner(canvas, paint, 0, 0, length, r, isTopLeft: true);
    _drawCorner(canvas, paint, w, 0, length, r, isTopRight: true);
    _drawCorner(canvas, paint, 0, h, length, r, isBottomLeft: true);
    _drawCorner(canvas, paint, w, h, length, r, isBottomRight: true);
  }

  void _drawCorner(
    Canvas canvas,
    Paint paint,
    double x,
    double y,
    double len,
    double radius, {
    bool isTopLeft = false,
    bool isTopRight = false,
    bool isBottomLeft = false,
    bool isBottomRight = false,
  }) {
    final path = Path();
    if (isTopLeft) {
      path.moveTo(x, y + len);
      path.lineTo(x, y + radius);
      path.quadraticBezierTo(x, y, x + radius, y);
      path.lineTo(x + len, y);
    } else if (isTopRight) {
      path.moveTo(x - len, y);
      path.lineTo(x - radius, y);
      path.quadraticBezierTo(x, y, x, y + radius);
      path.lineTo(x, y + len);
    } else if (isBottomLeft) {
      path.moveTo(x, y - len);
      path.lineTo(x, y - radius);
      path.quadraticBezierTo(x, y, x + radius, y);
      path.lineTo(x + len, y);
    } else if (isBottomRight) {
      path.moveTo(x - len, y);
      path.lineTo(x - radius, y);
      path.quadraticBezierTo(x, y, x, y - radius);
      path.lineTo(x, y - len);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CornerPainter oldDelegate) => false;
}
