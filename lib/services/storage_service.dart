import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/capture_model.dart';

/// Stores only a lightweight list of capture metadata (id, imagePath, date).
/// The actual images live in the device gallery.
class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  static const _capturesKey = 'qr_captures_v2';
  static const _maxEntries = 500;

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get _p {
    assert(_prefs != null, 'StorageService.init() must be called first');
    return _prefs!;
  }

  Future<List<CaptureModel>> loadCaptures() async {
    try {
      final raw = _p.getString(_capturesKey);
      if (raw == null) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => CaptureModel.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
    } catch (e) {
      debugPrint('StorageService.loadCaptures error: $e');
      return [];
    }
  }

  Future<bool> saveCapture(CaptureModel capture) async {
    try {
      final existing = await loadCaptures();
      existing.insert(0, capture);
      final trimmed = existing.take(_maxEntries).toList();
      return await _persist(trimmed);
    } catch (e) {
      debugPrint('StorageService.saveCapture error: $e');
      return false;
    }
  }

  Future<bool> deleteCapture(String id) async {
    try {
      final existing = await loadCaptures();
      final updated = existing.where((c) => c.id != id).toList();
      return await _persist(updated);
    } catch (e) {
      debugPrint('StorageService.deleteCapture error: $e');
      return false;
    }
  }

  Future<bool> clearAll() async {
    try {
      return await _p.remove(_capturesKey);
    } catch (e) {
      debugPrint('StorageService.clearAll error: $e');
      return false;
    }
  }

  Future<bool> _persist(List<CaptureModel> list) async {
    final encoded = jsonEncode(list.map((c) => c.toJson()).toList());
    return await _p.setString(_capturesKey, encoded);
  }
}
