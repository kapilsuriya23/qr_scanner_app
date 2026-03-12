import 'dart:typed_data';

enum CaptureType { qrCode, barcode, text, url, contact, wifi, unknown }

class CaptureModel {
  final String id;
  final String rawValue;
  final CaptureType type;
  final DateTime capturedAt;
  final String? imagePath;
  final Uint8List? imageBytes;
  final Map<String, dynamic>? metadata;

  const CaptureModel({
    required this.id,
    required this.rawValue,
    required this.type,
    required this.capturedAt,
    this.imagePath,
    this.imageBytes,
    this.metadata,
  });

  /// Creates a CaptureModel from a scanned QR/barcode value.
  factory CaptureModel.fromScan({
    required String rawValue,
    String? imagePath,
    Uint8List? imageBytes,
    Map<String, dynamic>? metadata,
  }) {
    return CaptureModel(
      id: '${DateTime.now().millisecondsSinceEpoch}_${rawValue.hashCode.abs()}',
      rawValue: rawValue,
      type: _detectType(rawValue),
      capturedAt: DateTime.now(),
      imagePath: imagePath,
      imageBytes: imageBytes,
      metadata: metadata,
    );
  }

  /// Creates a CaptureModel from a JSON map (e.g., from local storage).
  factory CaptureModel.fromJson(Map<String, dynamic> json) {
    return CaptureModel(
      id: json['id'] as String,
      rawValue: json['rawValue'] as String,
      type: CaptureType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => CaptureType.unknown,
      ),
      capturedAt: DateTime.parse(json['capturedAt'] as String),
      imagePath: json['imagePath'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  /// Converts this model to a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'rawValue': rawValue,
      'type': type.name,
      'capturedAt': capturedAt.toIso8601String(),
      'imagePath': imagePath,
      'metadata': metadata,
    };
  }

  /// Returns a human-readable label for the capture type.
  String get typeLabel {
    switch (type) {
      case CaptureType.qrCode:
        return 'QR Code';
      case CaptureType.barcode:
        return 'Barcode';
      case CaptureType.text:
        return 'Text';
      case CaptureType.url:
        return 'URL';
      case CaptureType.contact:
        return 'Contact';
      case CaptureType.wifi:
        return 'Wi-Fi';
      case CaptureType.unknown:
        return 'Unknown';
    }
  }

  /// Returns a display-friendly short value.
  String get displayValue {
    if (rawValue.length <= 60) return rawValue;
    return '${rawValue.substring(0, 57)}...';
  }

  CaptureModel copyWith({
    String? id,
    String? rawValue,
    CaptureType? type,
    DateTime? capturedAt,
    String? imagePath,
    Uint8List? imageBytes,
    Map<String, dynamic>? metadata,
  }) {
    return CaptureModel(
      id: id ?? this.id,
      rawValue: rawValue ?? this.rawValue,
      type: type ?? this.type,
      capturedAt: capturedAt ?? this.capturedAt,
      imagePath: imagePath ?? this.imagePath,
      imageBytes: imageBytes ?? this.imageBytes,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CaptureModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'CaptureModel(id: $id, type: ${type.name}, value: $displayValue)';

  // ─── Private helpers ───────────────────────────────────────────────────────

  static CaptureType _detectType(String value) {
    final lower = value.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return CaptureType.url;
    }
    if (lower.startsWith('begin:vcard') || lower.startsWith('mecard:')) {
      return CaptureType.contact;
    }
    if (lower.startsWith('wifi:')) {
      return CaptureType.wifi;
    }
    if (RegExp(r'^\d+$').hasMatch(value)) {
      return CaptureType.barcode;
    }
    return CaptureType.text;
  }
}
