import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/capture_model.dart';

class StorageService {
  StorageService._();

  static final StorageService instance = StorageService._();

  static const _capturesKey = 'qr_captures';
  static const _maxStoredCaptures = 500;

  SharedPreferences? _prefs;

  // ─── Initialisation ────────────────────────────────────────────────────────

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    debugPrint('StorageService: initialised');
  }

  SharedPreferences get _p {
    assert(_prefs != null, 'StorageService.init() must be called first');
    return _prefs!;
  }

  // ─── Captures ──────────────────────────────────────────────────────────────

  /// Loads all stored captures, newest first.
  Future<List<CaptureModel>> loadCaptures() async {
    try {
      final raw = _p.getString(_capturesKey);
      if (raw == null || raw.isEmpty) return [];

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

  /// Saves a single capture. Enforces [_maxStoredCaptures] limit (FIFO drop).
  Future<bool> saveCapture(CaptureModel capture) async {
    try {
      final existing = await loadCaptures();

      // Deduplicate by id
      final filtered = existing.where((c) => c.id != capture.id).toList();
      filtered.insert(0, capture);

      // Trim to limit
      final trimmed = filtered.take(_maxStoredCaptures).toList();

      return await _persistList(trimmed);
    } catch (e) {
      debugPrint('StorageService.saveCapture error: $e');
      return false;
    }
  }

  /// Saves multiple captures at once.
  Future<bool> saveCaptures(List<CaptureModel> captures) async {
    try {
      final existing = await loadCaptures();
      final ids = captures.map((c) => c.id).toSet();
      final merged = [
        ...captures,
        ...existing.where((c) => !ids.contains(c.id)),
      ]..sort((a, b) => b.capturedAt.compareTo(a.capturedAt));

      final trimmed = merged.take(_maxStoredCaptures).toList();
      return await _persistList(trimmed);
    } catch (e) {
      debugPrint('StorageService.saveCaptures error: $e');
      return false;
    }
  }

  /// Deletes a capture by id. Returns true if it was found and removed.
  Future<bool> deleteCapture(String id) async {
    try {
      final existing = await loadCaptures();
      final updated = existing.where((c) => c.id != id).toList();
      if (updated.length == existing.length) return false; // not found
      return await _persistList(updated);
    } catch (e) {
      debugPrint('StorageService.deleteCapture error: $e');
      return false;
    }
  }

  /// Clears all stored captures.
  Future<bool> clearAllCaptures() async {
    try {
      return await _p.remove(_capturesKey);
    } catch (e) {
      debugPrint('StorageService.clearAllCaptures error: $e');
      return false;
    }
  }

  /// Returns the number of stored captures.
  Future<int> captureCount() async {
    final captures = await loadCaptures();
    return captures.length;
  }

  // ─── Private helpers ───────────────────────────────────────────────────────

  Future<bool> _persistList(List<CaptureModel> list) async {
    final encoded = jsonEncode(list.map((c) => c.toJson()).toList());
    return await _p.setString(_capturesKey, encoded);
  }
}
