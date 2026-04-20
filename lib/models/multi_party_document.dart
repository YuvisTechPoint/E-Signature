import 'signature.dart';

enum SigningStatus {
  pending,
  inProgress,
  completed,
  rejected,
}

enum DocumentStatus {
  draft,
  sent,
  inProgress,
  completed,
  expired,
  rejected,
}

class Signer {
  final String id;
  final String name;
  final String email;
  final SigningStatus status;
  final DateTime? signedAt;
  final String? signatureId;
  final String? comments;
  final int order; // Signing order

  Signer({
    required this.id,
    required this.name,
    required this.email,
    required this.status,
    this.signedAt,
    this.signatureId,
    this.comments,
    required this.order,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'status': status.toString(),
      'signedAt': signedAt?.toIso8601String(),
      'signatureId': signatureId,
      'comments': comments,
      'order': order,
    };
  }

  factory Signer.fromJson(Map<String, dynamic> json) {
    return Signer(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      status: SigningStatus.values.firstWhere(
        (e) => e.toString() == json['status'],
        orElse: () => SigningStatus.pending,
      ),
      signedAt: json['signedAt'] != null 
          ? DateTime.parse(json['signedAt']) 
          : null,
      signatureId: json['signatureId'],
      comments: json['comments'],
      order: json['order'],
    );
  }

  Signer copyWith({
    String? id,
    String? name,
    String? email,
    SigningStatus? status,
    DateTime? signedAt,
    String? signatureId,
    String? comments,
    int? order,
  }) {
    return Signer(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      status: status ?? this.status,
      signedAt: signedAt ?? this.signedAt,
      signatureId: signatureId ?? this.signatureId,
      comments: comments ?? this.comments,
      order: order ?? this.order,
    );
  }
}

class MultiPartyDocument {
  final String id;
  final String name;
  final String documentPath; // PDF path or data URL
  final String ownerId;
  final String ownerName;
  final List<Signer> signers;
  final DocumentStatus status;
  final DateTime createdAt;
  final DateTime? expiresAt;
  final String? message;
  final List<DocumentComment> comments;
  final String? finalPdfPath;

  MultiPartyDocument({
    required this.id,
    required this.name,
    required this.documentPath,
    required this.ownerId,
    required this.ownerName,
    required this.signers,
    required this.status,
    required this.createdAt,
    this.expiresAt,
    this.message,
    this.comments = const [],
    this.finalPdfPath,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'documentPath': documentPath,
      'ownerId': ownerId,
      'ownerName': ownerName,
      'signers': signers.map((s) => s.toJson()).toList(),
      'status': status.toString(),
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt?.toIso8601String(),
      'message': message,
      'comments': comments.map((c) => c.toJson()).toList(),
      'finalPdfPath': finalPdfPath,
    };
  }

  factory MultiPartyDocument.fromJson(Map<String, dynamic> json) {
    return MultiPartyDocument(
      id: json['id'],
      name: json['name'],
      documentPath: json['documentPath'],
      ownerId: json['ownerId'],
      ownerName: json['ownerName'],
      signers: (json['signers'] as List)
          .map((s) => Signer.fromJson(s))
          .toList(),
      status: DocumentStatus.values.firstWhere(
        (e) => e.toString() == json['status'],
        orElse: () => DocumentStatus.draft,
      ),
      createdAt: DateTime.parse(json['createdAt']),
      expiresAt: json['expiresAt'] != null 
          ? DateTime.parse(json['expiresAt']) 
          : null,
      message: json['message'],
      comments: (json['comments'] as List?)
          ?.map((c) => DocumentComment.fromJson(c))
          .toList() ?? [],
      finalPdfPath: json['finalPdfPath'],
    );
  }

  // Get signers by status
  List<Signer> getSignersByStatus(SigningStatus status) {
    return signers.where((s) => s.status == status).toList();
  }

  // Get next signer in order
  Signer? getNextSigner() {
    final pendingSigners = getSignersByStatus(SigningStatus.pending);
    if (pendingSigners.isEmpty) return null;
    
    pendingSigners.sort((a, b) => a.order.compareTo(b.order));
    return pendingSigners.first;
  }

  // Check if all signers have signed
  bool get isCompleted {
    return signers.every((s) => s.status == SigningStatus.completed);
  }

  // Get progress percentage
  double get progressPercentage {
    if (signers.isEmpty) return 0.0;
    final completedCount = getSignersByStatus(SigningStatus.completed).length;
    return completedCount / signers.length;
  }

  // Convenience getters
  String get title => name;
  String get filePath => documentPath;

  // Get signer role by name
  String getSignerRole(String signerName) {
    final signer = signers.firstWhere(
      (s) => s.name == signerName,
      orElse: () => Signer(
        id: '',
        name: '',
        email: '',
        status: SigningStatus.pending,
        order: 0,
      ),
    );
    return signer.order == 1 ? 'Primary Signer' : 'Signer ${signer.order}';
  }
}

class DocumentComment {
  final String id;
  final String authorId;
  final String authorName;
  final String content;
  final DateTime createdAt;
  final String? replyToId; // For threaded comments

  DocumentComment({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.content,
    required this.createdAt,
    this.replyToId,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'authorId': authorId,
      'authorName': authorName,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'replyToId': replyToId,
    };
  }

  factory DocumentComment.fromJson(Map<String, dynamic> json) {
    return DocumentComment(
      id: json['id'],
      authorId: json['authorId'],
      authorName: json['authorName'],
      content: json['content'],
      createdAt: DateTime.parse(json['createdAt']),
      replyToId: json['replyToId'],
    );
  }
}

class SigningInvite {
  final String id;
  final String documentId;
  final String signerEmail;
  final String signerName;
  final String inviteUrl;
  final DateTime createdAt;
  final DateTime? expiresAt;
  final bool isUsed;

  SigningInvite({
    required this.id,
    required this.documentId,
    required this.signerEmail,
    required this.signerName,
    required this.inviteUrl,
    required this.createdAt,
    this.expiresAt,
    this.isUsed = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'documentId': documentId,
      'signerEmail': signerEmail,
      'signerName': signerName,
      'inviteUrl': inviteUrl,
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt?.toIso8601String(),
      'isUsed': isUsed,
    };
  }

  factory SigningInvite.fromJson(Map<String, dynamic> json) {
    return SigningInvite(
      id: json['id'],
      documentId: json['documentId'],
      signerEmail: json['signerEmail'],
      signerName: json['signerName'],
      inviteUrl: json['inviteUrl'],
      createdAt: DateTime.parse(json['createdAt']),
      expiresAt: json['expiresAt'] != null 
          ? DateTime.parse(json['expiresAt']) 
          : null,
      isUsed: json['isUsed'] ?? false,
    );
  }
}
