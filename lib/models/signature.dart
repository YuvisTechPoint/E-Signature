import 'dart:typed_data';

enum SignatureType {
  personal,
  business,
  initials,
}

class Signature {
  final String id;
  final String name;
  final SignatureType type;
  final String dataUrl; // Base64 encoded signature image
  final DateTime createdAt;
  final DateTime lastUsed;
  final bool isDefault;

  Signature({
    required this.id,
    required this.name,
    required this.type,
    required this.dataUrl,
    required this.createdAt,
    required this.lastUsed,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type.toString(),
      'dataUrl': dataUrl,
      'createdAt': createdAt.toIso8601String(),
      'lastUsed': lastUsed.toIso8601String(),
      'isDefault': isDefault,
    };
  }

  factory Signature.fromJson(Map<String, dynamic> json) {
    return Signature(
      id: json['id'],
      name: json['name'],
      type: SignatureType.values.firstWhere(
        (e) => e.toString() == json['type'],
        orElse: () => SignatureType.personal,
      ),
      dataUrl: json['dataUrl'],
      createdAt: DateTime.parse(json['createdAt']),
      lastUsed: DateTime.parse(json['lastUsed']),
      isDefault: json['isDefault'] ?? false,
    );
  }

  Signature copyWith({
    String? id,
    String? name,
    SignatureType? type,
    String? dataUrl,
    DateTime? createdAt,
    DateTime? lastUsed,
    bool? isDefault,
  }) {
    return Signature(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      dataUrl: dataUrl ?? this.dataUrl,
      createdAt: createdAt ?? this.createdAt,
      lastUsed: lastUsed ?? this.lastUsed,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}

class SignatureLibrary {
  final List<Signature> signatures;
  final String? defaultSignatureId;

  SignatureLibrary({
    required this.signatures,
    this.defaultSignatureId,
  });

  Map<String, dynamic> toJson() {
    return {
      'signatures': signatures.map((s) => s.toJson()).toList(),
      'defaultSignatureId': defaultSignatureId,
    };
  }

  factory SignatureLibrary.fromJson(Map<String, dynamic> json) {
    return SignatureLibrary(
      signatures: (json['signatures'] as List)
          .map((s) => Signature.fromJson(s))
          .toList(),
      defaultSignatureId: json['defaultSignatureId'],
    );
  }

  List<Signature> getByType(SignatureType type) {
    return signatures.where((s) => s.type == type).toList();
  }

  Signature? getDefault() {
    if (defaultSignatureId != null) {
      try {
        return signatures.firstWhere((s) => s.id == defaultSignatureId);
      } catch (e) {
        return signatures.isNotEmpty ? signatures.first : null;
      }
    }
    return signatures.isNotEmpty ? signatures.first : null;
  }
}
