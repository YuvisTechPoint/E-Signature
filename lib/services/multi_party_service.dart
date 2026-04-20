import 'dart:convert';
import 'dart:math';
import 'package:universal_html/html.dart' as html;
import '../models/multi_party_document.dart';

class MultiPartyService {
  static const String _documentsKey = 'multi_party_documents';
  static const String _invitesKey = 'signing_invites';
  
  // Create a new multi-party document
  static Future<MultiPartyDocument> createDocument({
    required String name,
    required String documentPath,
    required String ownerId,
    required String ownerName,
    required List<Signer> signers,
    String? message,
    DateTime? expiresAt,
  }) async {
    final document = MultiPartyDocument(
      id: _generateId(),
      name: name,
      documentPath: documentPath,
      ownerId: ownerId,
      ownerName: ownerName,
      signers: signers,
      status: DocumentStatus.draft,
      createdAt: DateTime.now(),
      expiresAt: expiresAt,
      message: message,
    );

    await _saveDocument(document);
    return document;
  }

  // Send document for signing
  static Future<void> sendForSigning(String documentId) async {
    final document = await getDocument(documentId);
    if (document == null) return;

    final updatedDocument = MultiPartyDocument(
      id: document.id,
      name: document.name,
      documentPath: document.documentPath,
      ownerId: document.ownerId,
      ownerName: document.ownerName,
      signers: document.signers,
      status: DocumentStatus.sent,
      createdAt: document.createdAt,
      expiresAt: document.expiresAt,
      message: document.message,
      comments: document.comments,
      finalPdfPath: document.finalPdfPath,
    );

    await _saveDocument(updatedDocument);
    
    // Send invites to all signers
    await _sendInvites(updatedDocument);
  }

  // Get document by ID
  static Future<MultiPartyDocument?> getDocument(String documentId) async {
    final documents = await getAllDocuments();
    try {
      return documents.firstWhere((doc) => doc.id == documentId);
    } catch (e) {
      return null;
    }
  }

  // Get all documents
  static Future<List<MultiPartyDocument>> getAllDocuments() async {
    try {
      final jsonString = _getFromLocalStorage(_documentsKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        return jsonList.map((json) => MultiPartyDocument.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error loading documents: $e');
    }
    
    return [];
  }

  // Get documents by owner
  static Future<List<MultiPartyDocument>> getDocumentsByOwner(String ownerId) async {
    final allDocuments = await getAllDocuments();
    return allDocuments.where((doc) => doc.ownerId == ownerId).toList();
  }

  // Get documents where user is a signer
  static Future<List<MultiPartyDocument>> getDocumentsForSigner(String signerEmail) async {
    final allDocuments = await getAllDocuments();
    return allDocuments.where((doc) => 
      doc.signers.any((signer) => signer.email == signerEmail)
    ).toList();
  }

  // Add signer to document
  static Future<void> addSigner(String documentId, Signer signer) async {
    final document = await getDocument(documentId);
    if (document == null) return;

    final updatedSigners = List<Signer>.from(document.signers);
    updatedSigners.add(signer);

    final updatedDocument = MultiPartyDocument(
      id: document.id,
      name: document.name,
      documentPath: document.documentPath,
      ownerId: document.ownerId,
      ownerName: document.ownerName,
      signers: updatedSigners,
      status: document.status,
      createdAt: document.createdAt,
      expiresAt: document.expiresAt,
      message: document.message,
      comments: document.comments,
      finalPdfPath: document.finalPdfPath,
    );

    await _saveDocument(updatedDocument);
  }

  // Update signer status
  static Future<void> updateSignerStatus({
    required String documentId,
    required String signerId,
    required SigningStatus status,
    String? signatureId,
    String? comments,
  }) async {
    final document = await getDocument(documentId);
    if (document == null) return;

    final updatedSigners = document.signers.map((signer) {
      if (signer.id == signerId) {
        return signer.copyWith(
          status: status,
          signatureId: signatureId,
          comments: comments,
          signedAt: status == SigningStatus.completed ? DateTime.now() : signer.signedAt,
        );
      }
      return signer;
    }).toList();

    final updatedDocument = MultiPartyDocument(
      id: document.id,
      name: document.name,
      documentPath: document.documentPath,
      ownerId: document.ownerId,
      ownerName: document.ownerName,
      signers: updatedSigners,
      status: _calculateDocumentStatus(updatedSigners),
      createdAt: document.createdAt,
      expiresAt: document.expiresAt,
      message: document.message,
      comments: document.comments,
      finalPdfPath: document.finalPdfPath,
    );

    await _saveDocument(updatedDocument);
  }

  // Add comment to document
  static Future<void> addComment({
    required String documentId,
    required String authorId,
    required String authorName,
    required String content,
    String? replyToId,
  }) async {
    final document = await getDocument(documentId);
    if (document == null) return;

    final comment = DocumentComment(
      id: _generateId(),
      authorId: authorId,
      authorName: authorName,
      content: content,
      createdAt: DateTime.now(),
      replyToId: replyToId,
    );

    final updatedComments = List<DocumentComment>.from(document.comments);
    updatedComments.add(comment);

    final updatedDocument = MultiPartyDocument(
      id: document.id,
      name: document.name,
      documentPath: document.documentPath,
      ownerId: document.ownerId,
      ownerName: document.ownerName,
      signers: document.signers,
      status: document.status,
      createdAt: document.createdAt,
      expiresAt: document.expiresAt,
      message: document.message,
      comments: updatedComments,
      finalPdfPath: document.finalPdfPath,
    );

    await _saveDocument(updatedDocument);
  }

  // Generate signing invite
  static Future<SigningInvite> generateInvite({
    required String documentId,
    required String signerEmail,
    required String signerName,
  }) async {
    final invite = SigningInvite(
      id: _generateId(),
      documentId: documentId,
      signerEmail: signerEmail,
      signerName: signerName,
      inviteUrl: _generateInviteUrl(documentId, signerEmail),
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(days: 30)),
    );

    await _saveInvite(invite);
    return invite;
  }

  // Send email invite (placeholder - would integrate with email service)
  static Future<void> sendEmailInvite(SigningInvite invite) async {
    // In a real app, this would integrate with an email service like SendGrid, AWS SES, etc.
    print('Sending email invite to ${invite.signerEmail}');
    print('Invite URL: ${invite.inviteUrl}');
    
    // For demo purposes, we'll just log the invite
    // In production, you'd send an actual email with the invite URL
  }

  // Send invites to all signers
  static Future<void> _sendInvites(MultiPartyDocument document) async {
    for (final signer in document.signers) {
      final invite = await generateInvite(
        documentId: document.id,
        signerEmail: signer.email,
        signerName: signer.name,
      );
      
      await sendEmailInvite(invite);
    }
  }

  // Calculate document status based on signer statuses
  static DocumentStatus _calculateDocumentStatus(List<Signer> signers) {
    if (signers.isEmpty) return DocumentStatus.draft;
    
    final completedCount = signers.where((s) => s.status == SigningStatus.completed).length;
    final rejectedCount = signers.where((s) => s.status == SigningStatus.rejected).length;
    
    if (rejectedCount > 0) return DocumentStatus.rejected;
    if (completedCount == signers.length) return DocumentStatus.completed;
    if (completedCount > 0) return DocumentStatus.inProgress;
    
    return DocumentStatus.sent;
  }

  // Generate unique ID
  static String _generateId() {
    return DateTime.now().millisecondsSinceEpoch.toString() + 
           Random().nextInt(1000).toString();
  }

  // Generate invite URL
  static String _generateInviteUrl(String documentId, String signerEmail) {
    // In a real app, this would be a proper URL to your signing page
    return 'https://yourapp.com/sign?doc=$documentId&email=${Uri.encodeComponent(signerEmail)}';
  }

  // Save document to storage
  static Future<void> _saveDocument(MultiPartyDocument document) async {
    final documents = await getAllDocuments();
    final existingIndex = documents.indexWhere((d) => d.id == document.id);
    
    if (existingIndex >= 0) {
      documents[existingIndex] = document;
    } else {
      documents.add(document);
    }
    
    final jsonString = jsonEncode(documents.map((d) => d.toJson()).toList());
    _saveToLocalStorage(_documentsKey, jsonString);
  }

  // Save invite to storage
  static Future<void> _saveInvite(SigningInvite invite) async {
    final invites = await _getAllInvites();
    invites.add(invite);
    
    final jsonString = jsonEncode(invites.map((i) => i.toJson()).toList());
    _saveToLocalStorage(_invitesKey, jsonString);
  }

  // Get all invites
  static Future<List<SigningInvite>> _getAllInvites() async {
    try {
      final jsonString = _getFromLocalStorage(_invitesKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        return jsonList.map((json) => SigningInvite.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error loading invites: $e');
    }
    
    return [];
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
