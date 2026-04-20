import 'dart:convert';
import 'dart:async';
import 'package:universal_html/html.dart' as html;


class DocumentActivity {
  final String activityId;
  final String documentId;
  final String actorId;
  final String actorName;
  final String action; // 'created', 'sent', 'opened', 'signed', 'declined', 'completed', 'commented'
  final DateTime timestamp;
  final String? details;
  final Map<String, dynamic> metadata;

  DocumentActivity({
    required this.activityId,
    required this.documentId,
    required this.actorId,
    required this.actorName,
    required this.action,
    required this.timestamp,
    this.details,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() {
    return {
      'activityId': activityId,
      'documentId': documentId,
      'actorId': actorId,
      'actorName': actorName,
      'action': action,
      'timestamp': timestamp.toIso8601String(),
      'details': details,
      'metadata': metadata,
    };
  }

  factory DocumentActivity.fromJson(Map<String, dynamic> json) {
    return DocumentActivity(
      activityId: json['activityId'],
      documentId: json['documentId'],
      actorId: json['actorId'],
      actorName: json['actorName'],
      action: json['action'],
      timestamp: DateTime.parse(json['timestamp']),
      details: json['details'],
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
    );
  }

  String get type => action;

  String get formattedTimestamp {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    
    return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
  }
}

class DocumentStatus {
  final String documentId;
  final String documentName;
  final String status; // 'draft', 'sent', 'in_progress', 'signed', 'completed', 'expired', 'declined'
  final List<SignerStatus> signers;
  final DateTime createdAt;
  final DateTime? sentAt;
  final DateTime? completedAt;
  final DateTime? expiresAt;
  final Map<String, dynamic> metadata;
  final List<DocumentActivity> activities;

  DocumentStatus({
    required this.documentId,
    required this.documentName,
    required this.status,
    required this.signers,
    required this.createdAt,
    this.sentAt,
    this.completedAt,
    this.expiresAt,
    this.metadata = const {},
    this.activities = const [],
  });

  Map<String, dynamic> toJson() {
    return {
      'documentId': documentId,
      'documentName': documentName,
      'status': status,
      'signers': signers.map((s) => s.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'sentAt': sentAt?.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'expiresAt': expiresAt?.toIso8601String(),
      'metadata': metadata,
      'activities': activities.map((a) => a.toJson()).toList(),
    };
  }

  factory DocumentStatus.fromJson(Map<String, dynamic> json) {
    return DocumentStatus(
      documentId: json['documentId'],
      documentName: json['documentName'],
      status: json['status'],
      signers: (json['signers'] as List)
          .map((s) => SignerStatus.fromJson(s))
          .toList(),
      createdAt: DateTime.parse(json['createdAt']),
      sentAt: json['sentAt'] != null ? DateTime.parse(json['sentAt']) : null,
      completedAt: json['completedAt'] != null 
          ? DateTime.parse(json['completedAt']) 
          : null,
      expiresAt: json['expiresAt'] != null 
          ? DateTime.parse(json['expiresAt']) 
          : null,
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
      activities: (json['activities'] as List?)
          ?.map((a) => DocumentActivity.fromJson(a))
          .toList() ?? [],
    );
  }

  // Get progress percentage
  double get progressPercentage {
    if (signers.isEmpty) return 0.0;
    final completedSigners = signers.where((s) => s.status == 'signed').length;
    return (completedSigners / signers.length) * 100;
  }

  // Check if all signers have signed
  bool get isCompleted {
    return signers.isNotEmpty && 
           signers.every((s) => s.status == 'signed');
  }

  // Check if document is expired
  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  // Get current signer (next one to sign)
  SignerStatus? get currentSigner {
    try {
      return signers.firstWhere((s) => 
          s.status != 'signed' && s.status != 'declined');
    } catch (e) {
      return null;
    }
  }

  // Get remaining signers
  List<SignerStatus> get remainingSigners {
    return signers.where((s) => 
        s.status != 'signed' && s.status != 'declined').toList();
  }

  // Get signed signers
  List<SignerStatus> get signedSigners {
    return signers.where((s) => s.status == 'signed').toList();
  }
}

class SignerStatus {
  final String signerId;
  final String name;
  final String email;
  final String status; // 'pending', 'sent', 'opened', 'signed', 'declined'
  final int order;
  final DateTime? sentAt;
  final DateTime? openedAt;
  final DateTime? lastActionAt;
  final String? signatureId;
  final String? declineReason;
  final Map<String, dynamic> metadata;

  SignerStatus({
    required this.signerId,
    required this.name,
    required this.email,
    required this.status,
    this.order = 0,
    this.sentAt,
    this.openedAt,
    this.lastActionAt,
    this.signatureId,
    this.declineReason,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() {
    return {
      'signerId': signerId,
      'name': name,
      'email': email,
      'status': status,
      'order': order,
      'sentAt': sentAt?.toIso8601String(),
      'openedAt': openedAt?.toIso8601String(),
      'lastActionAt': lastActionAt?.toIso8601String(),
      'signatureId': signatureId,
      'declineReason': declineReason,
      'metadata': metadata,
    };
  }

  factory SignerStatus.fromJson(Map<String, dynamic> json) {
    return SignerStatus(
      signerId: json['signerId'],
      name: json['name'],
      email: json['email'],
      status: json['status'],
      order: json['order'] ?? 0,
      sentAt: json['sentAt'] != null ? DateTime.parse(json['sentAt']) : null,
      openedAt: json['openedAt'] != null ? DateTime.parse(json['openedAt']) : null,
      lastActionAt: json['lastActionAt'] != null 
          ? DateTime.parse(json['lastActionAt']) 
          : null,
      signatureId: json['signatureId'],
      declineReason: json['declineReason'],
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
    );
  }

  SignerStatus copyWith({
    String? status,
    DateTime? sentAt,
    DateTime? openedAt,
    DateTime? lastActionAt,
    String? signatureId,
    String? declineReason,
  }) {
    return SignerStatus(
      signerId: signerId,
      name: name,
      email: email,
      status: status ?? this.status,
      order: order,
      sentAt: sentAt ?? this.sentAt,
      openedAt: openedAt ?? this.openedAt,
      lastActionAt: lastActionAt ?? this.lastActionAt,
      signatureId: signatureId ?? this.signatureId,
      declineReason: declineReason ?? this.declineReason,
      metadata: metadata,
    );
  }
}

class DocumentTrackerService {
  static const String _trackerKey = 'document_tracker';
  static const String _activitiesKey = 'document_activities';
  static final StreamController<DocumentStatus> _statusStreamController =
      StreamController<DocumentStatus>.broadcast();

  // Stream for real-time updates
  static Stream<DocumentStatus> get statusStream => _statusStreamController.stream;

  // Create new document tracking
  static Future<void> createDocumentTracking({
    required String documentId,
    required String documentName,
    required List<SignerStatus> signers,
    DateTime? expiresAt,
    Map<String, dynamic>? metadata,
  }) async {
    final documentStatus = DocumentStatus(
      documentId: documentId,
      documentName: documentName,
      status: 'draft',
      signers: signers,
      createdAt: DateTime.now(),
      expiresAt: expiresAt,
      metadata: metadata ?? {},
      activities: [
        DocumentActivity(
          activityId: _generateId(),
          documentId: documentId,
          actorId: 'system',
          actorName: 'System',
          action: 'created',
          timestamp: DateTime.now(),
          details: 'Document created',
        ),
      ],
    );

    await _saveDocumentStatus(documentStatus);
    _statusStreamController.add(documentStatus);
  }

  // Update document status
  static Future<void> updateDocumentStatus({
    required String documentId,
    required String newStatus,
    String? actorId,
    String? actorName,
  }) async {
    final documents = await _getAllDocumentStatuses();
    final docIndex = documents.indexWhere((doc) => doc.documentId == documentId);
    
    if (docIndex != -1) {
      final doc = documents[docIndex];
      final now = DateTime.now();
      
      final updatedActivities = List<DocumentActivity>.from(doc.activities);
      updatedActivities.add(
        DocumentActivity(
          activityId: _generateId(),
          documentId: documentId,
          actorId: actorId ?? 'system',
          actorName: actorName ?? 'System',
          action: newStatus,
          timestamp: now,
          details: 'Document status changed to $newStatus',
        ),
      );

      final updatedDocument = DocumentStatus(
        documentId: doc.documentId,
        documentName: doc.documentName,
        status: newStatus,
        signers: doc.signers,
        createdAt: doc.createdAt,
        sentAt: newStatus == 'sent' && doc.sentAt == null ? now : doc.sentAt,
        completedAt: newStatus == 'completed' ? now : doc.completedAt,
        expiresAt: doc.expiresAt,
        metadata: doc.metadata,
        activities: updatedActivities,
      );

      documents[docIndex] = updatedDocument;
      await _saveAllDocumentStatuses(documents);
      _statusStreamController.add(updatedDocument);
    }
  }

  // Update signer status with activity logging
  static Future<void> updateSignerStatus({
    required String documentId,
    required String signerId,
    required String newStatus,
    String? signatureId,
    String? declineReason,
  }) async {
    final documents = await _getAllDocumentStatuses();
    final docIndex = documents.indexWhere((doc) => doc.documentId == documentId);
    
    if (docIndex != -1) {
      final doc = documents[docIndex];
      final signerIndex = doc.signers.indexWhere((s) => s.signerId == signerId);
      
      if (signerIndex != -1) {
        final signer = doc.signers[signerIndex];
        final now = DateTime.now();
        
        final updatedSigner = signer.copyWith(
          status: newStatus,
          lastActionAt: now,
          signatureId: signatureId,
          declineReason: declineReason,
          openedAt: newStatus == 'opened' && signer.openedAt == null ? now : null,
        );

        // Update signer in document
        final updatedSigners = List<SignerStatus>.from(doc.signers);
        updatedSigners[signerIndex] = updatedSigner;

        // Add activity
        final updatedActivities = List<DocumentActivity>.from(doc.activities);
        updatedActivities.add(
          DocumentActivity(
            activityId: _generateId(),
            documentId: documentId,
            actorId: signerId,
            actorName: signer.name,
            action: newStatus,
            timestamp: now,
            details: _getActivityDetails(newStatus, signer.name),
          ),
        );

        // Calculate new document status
        final docStatus = _calculateDocumentStatus(updatedSigners);

        // Update document
        final updatedDocument = DocumentStatus(
          documentId: doc.documentId,
          documentName: doc.documentName,
          status: docStatus,
          signers: updatedSigners,
          createdAt: doc.createdAt,
          sentAt: doc.sentAt,
          completedAt: docStatus == 'completed' ? now : doc.completedAt,
          expiresAt: doc.expiresAt,
          metadata: doc.metadata,
          activities: updatedActivities,
        );

        documents[docIndex] = updatedDocument;
        await _saveAllDocumentStatuses(documents);
        _statusStreamController.add(updatedDocument);
      }
    }
  }

  // Get activity details string
  static String _getActivityDetails(String action, String signerName) {
    switch (action) {
      case 'opened':
        return '$signerName opened the document';
      case 'signed':
        return '$signerName signed the document';
      case 'declined':
        return '$signerName declined to sign';
      case 'sent':
        return 'Document sent to $signerName';
      default:
        return '$signerName performed action: $action';
    }
  }

  // Log custom activity
  static Future<void> logActivity({
    required String documentId,
    required String actorId,
    required String actorName,
    required String action,
    String? details,
    Map<String, dynamic>? metadata,
  }) async {
    final documents = await _getAllDocumentStatuses();
    final docIndex = documents.indexWhere((doc) => doc.documentId == documentId);
    
    if (docIndex != -1) {
      final doc = documents[docIndex];
      final updatedActivities = List<DocumentActivity>.from(doc.activities);
      
      updatedActivities.add(
        DocumentActivity(
          activityId: _generateId(),
          documentId: documentId,
          actorId: actorId,
          actorName: actorName,
          action: action,
          timestamp: DateTime.now(),
          details: details,
          metadata: metadata ?? {},
        ),
      );

      final updatedDocument = DocumentStatus(
        documentId: doc.documentId,
        documentName: doc.documentName,
        status: doc.status,
        signers: doc.signers,
        createdAt: doc.createdAt,
        sentAt: doc.sentAt,
        completedAt: doc.completedAt,
        expiresAt: doc.expiresAt,
        metadata: doc.metadata,
        activities: updatedActivities,
      );

      documents[docIndex] = updatedDocument;
      await _saveAllDocumentStatuses(documents);
      _statusStreamController.add(updatedDocument);
    }
  }

  // Get document status
  static Future<DocumentStatus?> getDocumentStatus(String documentId) async {
    final documents = await _getAllDocumentStatuses();
    try {
      return documents.firstWhere((doc) => doc.documentId == documentId);
    } catch (e) {
      return null;
    }
  }

  // Get all document statuses
  static Future<List<DocumentStatus>> getAllDocumentStatuses() async {
    return await _getAllDocumentStatuses();
  }

  // Get documents by status
  static Future<List<DocumentStatus>> getDocumentsByStatus(String status) async {
    final allDocuments = await _getAllDocumentStatuses();
    return allDocuments.where((doc) => doc.status == status).toList();
  }

  // Get documents by signer
  static Future<List<DocumentStatus>> getDocumentsBySigner(String signerId) async {
    final allDocuments = await _getAllDocumentStatuses();
    return allDocuments.where((doc) => 
        doc.signers.any((s) => s.signerId == signerId)).toList();
  }

  // Get recent activities
  static Future<List<DocumentActivity>> getRecentActivities({
    int limit = 10,
    String? documentId,
  }) async {
    final documents = await _getAllDocumentStatuses();
    final allActivities = <DocumentActivity>[];
    
    for (final doc in documents) {
      if (documentId == null || doc.documentId == documentId) {
        allActivities.addAll(doc.activities);
      }
    }
    
    // Sort by timestamp descending
    allActivities.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    
    return allActivities.take(limit).toList();
  }

  // Get tracking statistics
  static Future<Map<String, dynamic>> getTrackingStats() async {
    final documents = await _getAllDocumentStatuses();
    
    final totalDocuments = documents.length;
    final completedDocuments = documents.where((d) => d.status == 'completed').length;
    final pendingDocuments = documents.where((d) => 
        d.status == 'sent' || d.status == 'in_progress').length;
    final draftDocuments = documents.where((d) => d.status == 'draft').length;
    final expiredDocuments = documents.where((d) => d.isExpired).length;
    
    final totalSigners = documents.fold(0, (sum, doc) => sum + doc.signers.length);
    final signedSigners = documents.fold(0, (sum, doc) => 
        sum + doc.signers.where((s) => s.status == 'signed').length);
    
    final averageSigningTime = _calculateAverageSigningTime(documents);
    
    return {
      'totalDocuments': totalDocuments,
      'completedDocuments': completedDocuments,
      'pendingDocuments': pendingDocuments,
      'draftDocuments': draftDocuments,
      'expiredDocuments': expiredDocuments,
      'totalSigners': totalSigners,
      'signedSigners': signedSigners,
      'completionRate': totalDocuments > 0 
          ? (completedDocuments / totalDocuments * 100).toStringAsFixed(1)
          : '0.0',
      'signingRate': totalSigners > 0 
          ? (signedSigners / totalSigners * 100).toStringAsFixed(1)
          : '0.0',
      'averageSigningTime': averageSigningTime,
    };
  }

  // Calculate average signing time in hours
  static double _calculateAverageSigningTime(List<DocumentStatus> documents) {
    final completedDocs = documents.where((d) => 
        d.status == 'completed' && d.sentAt != null && d.completedAt != null);
    
    if (completedDocs.isEmpty) return 0.0;
    
    final totalHours = completedDocs.fold(0.0, (sum, doc) {
      final duration = doc.completedAt!.difference(doc.sentAt!);
      return sum + duration.inHours;
    });
    
    return totalHours / completedDocs.length;
  }

  // Check for expired documents
  static Future<List<DocumentStatus>> checkExpiredDocuments() async {
    final documents = await _getAllDocumentStatuses();
    final expiredDocs = <DocumentStatus>[];
    
    for (final doc in documents) {
      if (doc.isExpired && doc.status != 'completed' && doc.status != 'expired') {
        // Update status to expired
        await updateDocumentStatus(
          documentId: doc.documentId,
          newStatus: 'expired',
        );
        expiredDocs.add(doc);
      }
    }
    
    return expiredDocs;
  }

  // Delete document tracking
  static Future<void> deleteDocumentTracking(String documentId) async {
    final documents = await _getAllDocumentStatuses();
    documents.removeWhere((doc) => doc.documentId == documentId);
    await _saveAllDocumentStatuses(documents);
  }

  // Calculate document status based on signers
  static String _calculateDocumentStatus(List<SignerStatus> signers) {
    if (signers.isEmpty) return 'draft';
    
    final allSigned = signers.every((s) => s.status == 'signed');
    final anyDeclined = signers.any((s) => s.status == 'declined');
    final anyOpened = signers.any((s) => s.status == 'opened');
    final anySigned = signers.any((s) => s.status == 'signed');
    
    if (allSigned) return 'completed';
    if (anyDeclined) return 'declined';
    if (anySigned) return 'in_progress';
    if (anyOpened) return 'sent';
    return 'draft';
  }

  // Private helper methods
  static Future<List<DocumentStatus>> _getAllDocumentStatuses() async {
    try {
      final jsonString = _getFromLocalStorage(_trackerKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        return jsonList.map((json) => DocumentStatus.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error loading document statuses: $e');
    }
    
    return [];
  }

  static Future<void> _saveDocumentStatus(DocumentStatus documentStatus) async {
    final documents = await _getAllDocumentStatuses();
    final existingIndex = documents.indexWhere((d) => d.documentId == documentStatus.documentId);
    
    if (existingIndex >= 0) {
      documents[existingIndex] = documentStatus;
    } else {
      documents.add(documentStatus);
    }
    
    await _saveAllDocumentStatuses(documents);
  }

  static Future<void> _saveAllDocumentStatuses(List<DocumentStatus> documents) async {
    final jsonString = jsonEncode(documents.map((d) => d.toJson()).toList());
    _saveToLocalStorage(_trackerKey, jsonString);
  }

  // Get analytics data
  static Future<Map<String, int>> getAnalytics() async {
    try {
      final documents = await _getAllDocumentStatuses();
      final activities = await getRecentActivities(limit: 1000);
      
      final analytics = <String, int>{
        'total_documents': documents.length,
        'completed_documents': documents.where((d) => d.status == 'completed').length,
        'in_progress_documents': documents.where((d) => d.status == 'in_progress').length,
        'draft_documents': documents.where((d) => d.status == 'draft').length,
        'declined_documents': documents.where((d) => d.status == 'declined').length,
        'total_activities': activities.length,
        'signature_activities': activities.where((a) => a.type == 'signature').length,
        'view_activities': activities.where((a) => a.type == 'view').length,
        'decline_activities': activities.where((a) => a.type == 'decline').length,
      };
      
      return analytics;
    } catch (e) {
      print('Error getting analytics: $e');
      return {};
    }
  }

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

  static String _generateId() {
    return 'id_${DateTime.now().millisecondsSinceEpoch}_${(DateTime.now().microsecond % 1000)}';
  }

  // Dispose stream
  static void dispose() {
    _statusStreamController.close();
  }
}
