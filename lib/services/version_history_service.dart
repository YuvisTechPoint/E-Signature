import 'dart:convert';
import 'dart:typed_data';
import 'dart:math' as math;
import 'package:universal_html/html.dart' as html;

class DocumentVersion {
  final String id;
  final String documentId;
  final String versionName;
  final String description;
  final Uint8List documentData;
  final DateTime createdAt;
  final String createdBy;
  final String action; // 'created', 'signed', 'modified', 'restored', 'auto_save'
  final String? parentVersionId;
  final Map<String, dynamic> metadata;
  final int versionNumber;

  DocumentVersion({
    required this.id,
    required this.documentId,
    required this.versionName,
    required this.description,
    required this.documentData,
    required this.createdAt,
    required this.createdBy,
    required this.action,
    this.parentVersionId,
    this.metadata = const {},
    required this.versionNumber,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'documentId': documentId,
      'versionName': versionName,
      'description': description,
      'documentData': _bytesToBase64(documentData),
      'createdAt': createdAt.toIso8601String(),
      'createdBy': createdBy,
      'action': action,
      'parentVersionId': parentVersionId,
      'metadata': metadata,
      'versionNumber': versionNumber,
    };
  }

  factory DocumentVersion.fromJson(Map<String, dynamic> json) {
    return DocumentVersion(
      id: json['id'],
      documentId: json['documentId'],
      versionName: json['versionName'],
      description: json['description'],
      documentData: _base64ToBytes(json['documentData']),
      createdAt: DateTime.parse(json['createdAt']),
      createdBy: json['createdBy'],
      action: json['action'],
      parentVersionId: json['parentVersionId'],
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
      versionNumber: json['versionNumber'] ?? 1,
    );
  }

  // Get file size in human readable format
  String get fileSizeFormatted {
    final bytes = documentData.length;
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  // Get time ago string
  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    if (difference.inDays < 30) return '${(difference.inDays / 7).floor()}w ago';
    return '${(difference.inDays / 30).floor()}mo ago';
  }

  // Check if this is the latest version
  bool isLatestVersion(List<DocumentVersion> allVersions) {
    if (allVersions.isEmpty) return true;
    return allVersions.every((v) => v.createdAt.isBefore(createdAt) || v.id == id);
  }

  // Convert bytes to base64
  static String _bytesToBase64(Uint8List bytes) {
    return html.window.btoa(String.fromCharCodes(bytes));
  }

  // Convert base64 to bytes
  static Uint8List _base64ToBytes(String base64) {
    final decoded = html.window.atob(base64);
    return Uint8List.fromList(decoded.codeUnits);
  }
}

class VersionComparison {
  final DocumentVersion version1;
  final DocumentVersion version2;
  final Map<String, dynamic> differences;

  VersionComparison({
    required this.version1,
    required this.version2,
    required this.differences,
  });

  // Get summary of differences
  String get summary {
    final sizeDiff = differences['sizeDifference'] as int;
    final timeDiff = differences['timeDifference'] as int;
    
    final sizeText = sizeDiff > 0 
        ? '+${_formatBytes(sizeDiff.abs())}'
        : '-${_formatBytes(sizeDiff.abs())}';
    
    return 'Size: $sizeText, Time: ${timeDiff}d apart';
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class VersionHistoryService {
  static const String _versionsKey = 'document_versions';
  static const String _autoSaveKey = 'auto_save_versions';

  // Create a new version
  static Future<String> createVersion({
    required String documentId,
    required String versionName,
    required String description,
    required Uint8List documentData,
    required String createdBy,
    required String action,
    String? parentVersionId,
    Map<String, dynamic>? metadata,
  }) async {
    final versions = await getDocumentVersions(documentId);
    final versionNumber = versions.isEmpty ? 1 : versions.first.versionNumber + 1;

    final version = DocumentVersion(
      id: _generateId(),
      documentId: documentId,
      versionName: versionName,
      description: description,
      documentData: documentData,
      createdAt: DateTime.now(),
      createdBy: createdBy,
      action: action,
      parentVersionId: parentVersionId,
      metadata: metadata ?? {},
      versionNumber: versionNumber,
    );

    await _saveVersion(version);
    return version.id;
  }

  // Auto-save version (for draft documents)
  static Future<String?> autoSaveVersion({
    required String documentId,
    required Uint8List documentData,
    required String createdBy,
  }) async {
    try {
      // Check if auto-save is enabled
      final autoSaveEnabled = _getAutoSaveSetting();
      if (!autoSaveEnabled) return null;

      // Check if enough time has passed since last auto-save
      final lastAutoSave = await _getLastAutoSave(documentId);
      if (lastAutoSave != null) {
        final timeSinceLastSave = DateTime.now().difference(lastAutoSave);
        if (timeSinceLastSave.inMinutes < 5) return null; // Auto-save every 5 minutes
      }

      final versionId = await createVersion(
        documentId: documentId,
        versionName: 'Auto-save ${_formatTime(DateTime.now())}',
        description: 'Automatically saved draft',
        documentData: documentData,
        createdBy: createdBy,
        action: 'auto_save',
        metadata: {'isAutoSave': true},
      );

      await _updateLastAutoSave(documentId, DateTime.now());
      return versionId;
    } catch (e) {
      print('Error auto-saving version: $e');
      return null;
    }
  }

  // Get all versions for a document
  static Future<List<DocumentVersion>> getDocumentVersions(String documentId) async {
    final allVersions = await _getAllVersions();
    return allVersions
        .where((v) => v.documentId == documentId)
        .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)); // Newest first
  }

  // Get latest version
  static Future<DocumentVersion?> getLatestVersion(String documentId) async {
    final versions = await getDocumentVersions(documentId);
    return versions.isNotEmpty ? versions.first : null;
  }

  // Get specific version
  static Future<DocumentVersion?> getVersion(String versionId) async {
    final allVersions = await _getAllVersions();
    try {
      return allVersions.firstWhere((v) => v.id == versionId);
    } catch (e) {
      return null;
    }
  }

  // Compare two versions
  static Future<VersionComparison?> compareVersions(
    String versionId1, 
    String versionId2,
  ) async {
    final version1 = await getVersion(versionId1);
    final version2 = await getVersion(versionId2);
    
    if (version1 == null || version2 == null) return null;

    final differences = {
      'version1': {
        'id': version1.id,
        'versionName': version1.versionName,
        'createdAt': version1.createdAt.toIso8601String(),
        'createdBy': version1.createdBy,
        'action': version1.action,
        'size': version1.documentData.length,
        'versionNumber': version1.versionNumber,
      },
      'version2': {
        'id': version2.id,
        'versionName': version2.versionName,
        'createdAt': version2.createdAt.toIso8601String(),
        'createdBy': version2.createdBy,
        'action': version2.action,
        'size': version2.documentData.length,
        'versionNumber': version2.versionNumber,
      },
      'timeDifference': version2.createdAt.difference(version1.createdAt).inDays,
      'sizeDifference': version2.documentData.length - version1.documentData.length,
      'isNewer': version2.createdAt.isAfter(version1.createdAt),
      'isLarger': version2.documentData.length > version1.documentData.length,
    };

    return VersionComparison(
      version1: version1,
      version2: version2,
      differences: differences,
    );
  }

  // Restore to a specific version
  static Future<String?> restoreToVersion(String versionId) async {
    try {
      final version = await getVersion(versionId);
      if (version == null) return null;

      // Create a new version for the restore action
      final restoredVersionId = await createVersion(
        documentId: version.documentId,
        versionName: 'Restored from v${version.versionNumber}',
        description: 'Restored to version created on ${_formatDate(version.createdAt)} by ${version.createdBy}',
        documentData: version.documentData,
        createdBy: 'System',
        action: 'restored',
        parentVersionId: versionId,
        metadata: {
          'restoredFrom': versionId,
          'originalVersion': version.versionName,
          'originalVersionNumber': version.versionNumber,
        },
      );

      return restoredVersionId;
    } catch (e) {
      print('Error restoring version: $e');
      return null;
    }
  }

  // Create branch from version
  static Future<String?> createBranch({
    required String versionId,
    required String branchName,
    required String createdBy,
  }) async {
    try {
      final version = await getVersion(versionId);
      if (version == null) return null;

      final branchVersionId = await createVersion(
        documentId: version.documentId,
        versionName: 'Branch: $branchName',
        description: 'Created branch from version ${version.versionNumber}',
        documentData: version.documentData,
        createdBy: createdBy,
        action: 'branched',
        parentVersionId: versionId,
        metadata: {
          'isBranch': true,
          'branchName': branchName,
          'parentVersion': version.versionName,
        },
      );

      return branchVersionId;
    } catch (e) {
      print('Error creating branch: $e');
      return null;
    }
  }

  // Get version statistics
  static Future<Map<String, dynamic>> getVersionStats(String documentId) async {
    final versions = await getDocumentVersions(documentId);
    
    if (versions.isEmpty) {
      return {
        'totalVersions': 0,
        'latestVersion': null,
        'oldestVersion': null,
        'totalSize': 0,
        'averageSize': 0,
        'lastModified': null,
        'actions': <String, int>{},
        'branches': 0,
        'autoSaves': 0,
      };
    }

    final totalSize = versions.fold(0, (sum, v) => sum + v.documentData.length);
    final averageSize = totalSize / versions.length;
    final branches = versions.where((v) => v.metadata['isBranch'] == true).length;
    final autoSaves = versions.where((v) => v.action == 'auto_save').length;

    return {
      'totalVersions': versions.length,
      'latestVersion': versions.first.versionName,
      'oldestVersion': versions.last.versionName,
      'totalSize': totalSize,
      'averageSize': averageSize.round(),
      'lastModified': versions.first.createdAt.toIso8601String(),
      'actions': _getActionCounts(versions),
      'branches': branches,
      'autoSaves': autoSaves,
      'versionNumbers': versions.map((v) => v.versionNumber).toList(),
    };
  }

  // Get action counts
  static Map<String, int> _getActionCounts(List<DocumentVersion> versions) {
    final counts = <String, int>{};
    for (final version in versions) {
      counts[version.action] = (counts[version.action] ?? 0) + 1;
    }
    return counts;
  }

  // Search versions
  static Future<List<DocumentVersion>> searchVersions({
    required String documentId,
    String? query,
    String? action,
    String? createdBy,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    var versions = await getDocumentVersions(documentId);

    if (query != null && query.isNotEmpty) {
      versions = versions.where((v) => 
          v.versionName.toLowerCase().contains(query.toLowerCase()) ||
          v.description.toLowerCase().contains(query.toLowerCase())).toList();
    }

    if (action != null) {
      versions = versions.where((v) => v.action == action).toList();
    }

    if (createdBy != null) {
      versions = versions.where((v) => v.createdBy.toLowerCase().contains(createdBy.toLowerCase())).toList();
    }

    if (fromDate != null) {
      versions = versions.where((v) => v.createdAt.isAfter(fromDate)).toList();
    }

    if (toDate != null) {
      versions = versions.where((v) => v.createdAt.isBefore(toDate)).toList();
    }

    return versions;
  }

  // Clean up old versions (keep only last N versions)
  static Future<void> cleanupOldVersions(String documentId, {int keepVersions = 10}) async {
    final versions = await getDocumentVersions(documentId);
    
    if (versions.length > keepVersions) {
      final versionsToDelete = versions.skip(keepVersions).toList();
      await _deleteVersions(versionsToDelete.map((v) => v.id).toList());
    }
  }

  // Clean up auto-save versions older than specified days
  static Future<void> cleanupAutoSaveVersions({int olderThanDays = 7}) async {
    final allVersions = await _getAllVersions();
    final cutoffDate = DateTime.now().subtract(Duration(days: olderThanDays));
    
    final autoSaveVersionsToDelete = allVersions
        .where((v) => v.action == 'auto_save' && v.createdAt.isBefore(cutoffDate))
        .map((v) => v.id)
        .toList();
    
    if (autoSaveVersionsToDelete.isNotEmpty) {
      await _deleteVersions(autoSaveVersionsToDelete);
    }
  }

  // Delete specific versions
  static Future<void> _deleteVersions(List<String> versionIds) async {
    final allVersions = await _getAllVersions();
    final updatedVersions = allVersions
        .where((v) => !versionIds.contains(v.id))
        .toList();
    
    await _saveAllVersions(updatedVersions);
  }

  // Delete all versions for a document
  static Future<void> deleteAllVersions(String documentId) async {
    final allVersions = await _getAllVersions();
    final updatedVersions = allVersions
        .where((v) => v.documentId != documentId)
        .toList();
    
    await _saveAllVersions(updatedVersions);
  }

  // Export version as file
  static String exportVersionAsDataUrl(DocumentVersion version) {
    final base64 = html.window.btoa(String.fromCharCodes(version.documentData));
    return 'data:application/pdf;base64,$base64';
  }

  // Get all versions (private)
  static Future<List<DocumentVersion>> _getAllVersions() async {
    try {
      final jsonString = _getFromLocalStorage(_versionsKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        return jsonList.map((json) => DocumentVersion.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error loading versions: $e');
    }
    
    return [];
  }

  // Save version (private)
  static Future<void> _saveVersion(DocumentVersion version) async {
    final allVersions = await _getAllVersions();
    allVersions.add(version);
    await _saveAllVersions(allVersions);
  }

  // Save all versions (private)
  static Future<void> _saveAllVersions(List<DocumentVersion> versions) async {
    final jsonString = jsonEncode(versions.map((v) => v.toJson()).toList());
    _saveToLocalStorage(_versionsKey, jsonString);
  }

  // Auto-save settings
  static bool _getAutoSaveSetting() {
    try {
      final setting = _getFromLocalStorage('auto_save_enabled');
      return setting == 'true';
    } catch (e) {
      return true; // Default enabled
    }
  }

  static Future<void> setAutoSaveSetting(bool enabled) async {
    _saveToLocalStorage('auto_save_enabled', enabled.toString());
  }

  static Future<DateTime?> _getLastAutoSave(String documentId) async {
    try {
      final data = _getFromLocalStorage('$_autoSaveKey$documentId');
      return data != null ? DateTime.parse(data) : null;
    } catch (e) {
      return null;
    }
  }

  static Future<void> _updateLastAutoSave(String documentId, DateTime timestamp) async {
    _saveToLocalStorage('$_autoSaveKey$documentId', timestamp.toIso8601String());
  }

  // Generate unique ID
  static String _generateId() {
    return 'v_${DateTime.now().millisecondsSinceEpoch}_${math.Random().nextInt(1000)}';
  }

  // Format date
  static String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  // Format time
  static String _formatTime(DateTime date) {
    return '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  // Local storage helpers
  static String? _getFromLocalStorage(String key) {
    try {
      return html.window.localStorage[key];
    } catch (e) {
      return null;
    }
  }

  static void _saveToLocalStorage(String key, String value) {
    try {
      html.window.localStorage[key] = value;
    } catch (e) {
      print('Error saving to localStorage: $e');
    }
  }
}