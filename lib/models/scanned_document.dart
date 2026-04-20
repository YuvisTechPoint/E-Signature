class ScannedDocument {
  String id;
  String name;
  List<String> imagePaths;
  String? pdfPath;
  DateTime createdAt;
  DateTime modifiedAt;
  int fileSize;

  ScannedDocument({
    required this.id,
    required this.name,
    required this.imagePaths,
    this.pdfPath,
    required this.createdAt,
    required this.modifiedAt,
    this.fileSize = 0,
  });

  // Convenience getter for filePath
  String get filePath => pdfPath ?? (imagePaths.isNotEmpty ? imagePaths.first : '');

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'imagePaths': imagePaths,
    'pdfPath': pdfPath,
    'createdAt': createdAt.toIso8601String(),
    'modifiedAt': modifiedAt.toIso8601String(),
    'fileSize': fileSize,
  };

  factory ScannedDocument.fromJson(Map<String, dynamic> json) => ScannedDocument(
    id: json['id'],
    name: json['name'],
    imagePaths: List<String>.from(json['imagePaths']),
    pdfPath: json['pdfPath'],
    createdAt: DateTime.parse(json['createdAt']),
    modifiedAt: DateTime.parse(json['modifiedAt']),
    fileSize: json['fileSize'] ?? 0,
  );
}
