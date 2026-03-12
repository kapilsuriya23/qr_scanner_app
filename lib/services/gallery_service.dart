import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';

class GalleryService {
  GalleryService._();
  static final GalleryService instance = GalleryService._();

  /// Saves [imageBytes] as PNG to the device gallery album "QR Captures".
  /// Returns the temp file path used (as a reference id), or null on failure.
  Future<String?> saveImageToGallery(Uint8List imageBytes) async {
    try {
      // Check/request gallery permission
      final hasAccess = await Gal.hasAccess(toAlbum: true);
      if (!hasAccess) {
        final granted = await Gal.requestAccess(toAlbum: true);
        if (!granted) {
          debugPrint('GalleryService: gallery permission denied');
          return null;
        }
      }

      // Write bytes to a temp file
      final tempDir = await getTemporaryDirectory();
      final fileName = 'qr_${DateTime.now().millisecondsSinceEpoch}.png';
      final tempFile = File('${tempDir.path}/$fileName');
      await tempFile.writeAsBytes(imageBytes);

      // Save to gallery under "QR Captures" album
      await Gal.putImage(tempFile.path, album: 'QR Captures');

      debugPrint('GalleryService: saved $fileName');

      // Return the path as a lightweight reference
      return tempFile.path;
    } on GalException catch (e) {
      debugPrint('GalleryService GalException: ${e.type}');
      return null;
    } catch (e) {
      debugPrint('GalleryService.saveImageToGallery error: $e');
      return null;
    }
  }
}
