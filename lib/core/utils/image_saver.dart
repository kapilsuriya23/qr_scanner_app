import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class ImageSaver {
  ImageSaver._();

  /// Saves a Uint8List image to the device gallery/downloads.
  /// Returns the saved file path on success, null on failure.
  static Future<String?> saveToGallery(
    Uint8List imageBytes, {
    String prefix = 'qr_scan',
  }) async {
    try {
      if (!kIsWeb) {
        final hasPermission = await _requestStoragePermission();
        if (!hasPermission) return null;
      }

      final directory = await _getSaveDirectory();
      if (directory == null) return null;

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = '${prefix}_$timestamp.png';
      final filePath = '${directory.path}/$fileName';

      final file = File(filePath);
      await file.writeAsBytes(imageBytes);

      return filePath;
    } catch (e) {
      debugPrint('ImageSaver.saveToGallery error: $e');
      return null;
    }
  }

  /// Saves image bytes to a temporary file and returns the path.
  static Future<String?> saveToTemp(
    Uint8List imageBytes, {
    String prefix = 'qr_temp',
  }) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath = '${tempDir.path}/${prefix}_$timestamp.png';

      final file = File(filePath);
      await file.writeAsBytes(imageBytes);

      return filePath;
    } catch (e) {
      debugPrint('ImageSaver.saveToTemp error: $e');
      return null;
    }
  }

  /// Deletes a file at the given path.
  static Future<bool> deleteFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('ImageSaver.deleteFile error: $e');
      return false;
    }
  }

  /// Clears all temporary QR files from the temp directory.
  static Future<void> clearTempFiles({String prefix = 'qr_'}) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final dir = Directory(tempDir.path);
      final entities = dir.listSync();
      for (final entity in entities) {
        if (entity is File && entity.path.split('/').last.startsWith(prefix)) {
          await entity.delete();
        }
      }
    } catch (e) {
      debugPrint('ImageSaver.clearTempFiles error: $e');
    }
  }

  static Future<bool> _requestStoragePermission() async {
    if (Platform.isAndroid) {
      final status = await Permission.storage.request();
      return status.isGranted;
    } else if (Platform.isIOS) {
      final status = await Permission.photos.request();
      return status.isGranted;
    }
    return true;
  }

  static Future<Directory?> _getSaveDirectory() async {
    try {
      if (Platform.isAndroid) {
        final externalDirs = await getExternalStorageDirectories(
          type: StorageDirectory.pictures,
        );
        if (externalDirs != null && externalDirs.isNotEmpty) {
          final dir = Directory('${externalDirs.first.path}/QRCaptureScanner');
          if (!await dir.exists()) await dir.create(recursive: true);
          return dir;
        }
      } else if (Platform.isIOS) {
        final appDocDir = await getApplicationDocumentsDirectory();
        final dir = Directory('${appDocDir.path}/QRCaptureScanner');
        if (!await dir.exists()) await dir.create(recursive: true);
        return dir;
      }
      // Desktop / other
      final docsDir = await getApplicationDocumentsDirectory();
      final dir = Directory('${docsDir.path}/QRCaptureScanner');
      if (!await dir.exists()) await dir.create(recursive: true);
      return dir;
    } catch (e) {
      debugPrint('ImageSaver._getSaveDirectory error: $e');
      return null;
    }
  }
}
