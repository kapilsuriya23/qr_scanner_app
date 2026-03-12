class CaptureModel {
  final String id;
  final String imagePath;
  final DateTime capturedAt;

  const CaptureModel({
    required this.id,
    required this.imagePath,
    required this.capturedAt,
  });

  factory CaptureModel.fromImagePath(String imagePath) {
    return CaptureModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      imagePath: imagePath,
      capturedAt: DateTime.now(),
    );
  }

  factory CaptureModel.fromJson(Map<String, dynamic> json) {
    return CaptureModel(
      id: json['id'] as String,
      imagePath: json['imagePath'] as String,
      capturedAt: DateTime.parse(json['capturedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'imagePath': imagePath,
        'capturedAt': capturedAt.toIso8601String(),
      };

  String get fileName => imagePath.split('/').last;

  String get dateLabel {
    final now = DateTime.now();
    final diff = now.difference(capturedAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${capturedAt.day}/${capturedAt.month}/${capturedAt.year}';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is CaptureModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
