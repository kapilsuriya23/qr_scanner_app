import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Crops [rawBytes] (PNG/JPEG from BarcodeCapture.image) to a centred square
/// of [cropSize] × [cropSize] logical pixels, matching the scan overlay frame.
///
/// Because the camera image dimensions may differ from the screen dimensions
/// we compute the crop region proportionally:
///   - find the centre of the image
///   - derive the crop box as (cropFraction) of the shorter side
///
/// [scanAreaSize]  – the overlay frame size in logical pixels (e.g. 300)
/// [screenWidth]   – screen width in logical pixels
/// [screenHeight]  – screen height in logical pixels
Future<Uint8List?> cropToScanArea({
  required Uint8List rawBytes,
  required double scanAreaSize,
  required double screenWidth,
  required double screenHeight,
}) async {
  return compute(
      _cropIsolate,
      _CropArgs(
        rawBytes: rawBytes,
        scanAreaSize: scanAreaSize,
        screenWidth: screenWidth,
        screenHeight: screenHeight,
      ));
}

// ─── Isolate payload ─────────────────────────────────────────────────────────

class _CropArgs {
  final Uint8List rawBytes;
  final double scanAreaSize;
  final double screenWidth;
  final double screenHeight;

  const _CropArgs({
    required this.rawBytes,
    required this.scanAreaSize,
    required this.screenWidth,
    required this.screenHeight,
  });
}

Uint8List? _cropIsolate(_CropArgs args) {
  try {
    // Decode whatever format the camera gave us
    final image = img.decodeImage(args.rawBytes);
    if (image == null) return null;

    final imgW = image.width.toDouble();
    final imgH = image.height.toDouble();

    // The fraction of the screen that the scan area occupies
    // Use the smaller screen dimension as reference (portrait mode)
    final shortSide = args.screenWidth < args.screenHeight
        ? args.screenWidth
        : args.screenHeight;
    final fraction = args.scanAreaSize / shortSide;

    // Apply that same fraction to the image dimensions
    // Camera image may be landscape — use the shorter side of the image
    final imgShortSide = imgW < imgH ? imgW : imgH;
    final cropPx =
        (fraction * imgShortSide).round().clamp(1, imgShortSide.toInt());

    // Centre crop box
    final cx = (imgW / 2).round();
    final cy = (imgH / 2).round();
    final x = (cx - cropPx / 2).round().clamp(0, image.width - cropPx);
    final y = (cy - cropPx / 2).round().clamp(0, image.height - cropPx);

    final cropped =
        img.copyCrop(image, x: x, y: y, width: cropPx, height: cropPx);

    // Re-encode as PNG
    return Uint8List.fromList(img.encodePng(cropped));
  } catch (e) {
    debugPrint('ImageCropUtil error: $e');
    return null;
  }
}
