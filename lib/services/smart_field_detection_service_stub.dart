// Stub file for APK build - replaces smart_field_detection_service.dart
import 'dart:typed_data';

class DetectedField {
  final String id;
  final String type;
  final String label;
  final String value;
  final double confidence;
  final Map<String, dynamic> boundingBox;
  final String? suggestedValue;
  final double x;
  final double y;
  final double width;
  final double height;

  DetectedField({
    required this.id,
    required this.type,
    required this.label,
    required this.value,
    required this.confidence,
    required this.boundingBox,
    this.suggestedValue,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'label': label,
      'value': value,
      'confidence': confidence,
      'boundingBox': boundingBox,
      'suggestedValue': suggestedValue,
      'x': x,
      'y': y,
      'width': width,
      'height': height,
    };
  }
}

class SmartFieldDetectionService {
  static Future<List<DetectedField>> detectFields(Uint8List documentData) async {
    // Stub implementation - returns empty list
    return [];
  }

  static Future<Map<String, String>> getAutoFillSuggestions() async {
    // Stub implementation - returns empty map
    return {};
  }

  static Future<void> updateDetectionStats(List<DetectedField> fields) async {
    // Stub implementation - does nothing
  }
}
