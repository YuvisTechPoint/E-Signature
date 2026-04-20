import 'dart:convert';
import 'package:universal_html/html.dart' as html;

class DocumentComment {
  final String id;
  final String documentId;
  final String authorId;
  final String authorName;
  final String authorEmail;
  final String comment;
  final DateTime createdAt;
  final String? parentCommentId; // For replies
  final List<String> mentions; // User IDs mentioned
  final bool isResolved;
  final Map<String, dynamic> metadata;

  DocumentComment({
    required this.id,
    required this.documentId,
    required this.authorId,
    required this.authorName,
    required this.authorEmail,
    required this.comment,
    required this.createdAt,
    this.parentCommentId,
    this.mentions = const [],
    this.isResolved = false,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'documentId': documentId,
      'authorId': authorId,
      'authorName': authorName,
      'authorEmail': authorEmail,
      'comment': comment,
      'createdAt': createdAt.toIso8601String(),
      'parentCommentId': parentCommentId,
      'mentions': mentions,
      'isResolved': isResolved,
      'metadata': metadata,
    };
  }

  factory DocumentComment.fromJson(Map<String, dynamic> json) {
    return DocumentComment(
      id: json['id'],
      documentId: json['documentId'],
      authorId: json['authorId'],
      authorName: json['authorName'],
      authorEmail: json['authorEmail'],
      comment: json['comment'],
      createdAt: DateTime.parse(json['createdAt']),
      parentCommentId: json['parentCommentId'],
      mentions: List<String>.from(json['mentions'] ?? []),
      isResolved: json['isResolved'] ?? false,
      metadata: Map<String, dynamic>.from(json['metadata'] ?? {}),
    );
  }

  // Check if comment is a reply
  bool get isReply => parentCommentId != null;

  // Get formatted time ago
  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);
    
    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
    }
  }
}

class CommentSystemService {
  static const String _commentsKey = 'document_comments';

  // Add a comment
  static Future<void> addComment({
    required String documentId,
    required String authorId,
    required String authorName,
    required String authorEmail,
    required String comment,
    String? parentCommentId,
    List<String>? mentions,
  }) async {
    final newComment = DocumentComment(
      id: _generateId(),
      documentId: documentId,
      authorId: authorId,
      authorName: authorName,
      authorEmail: authorEmail,
      comment: comment,
      createdAt: DateTime.now(),
      parentCommentId: parentCommentId,
      mentions: mentions ?? [],
    );

    await _saveComment(newComment);
  }

  // Get comments for a document
  static Future<List<DocumentComment>> getDocumentComments(String documentId) async {
    final allComments = await _getAllComments();
    return allComments
        .where((c) => c.documentId == documentId)
        .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt)); // Oldest first
  }

  // Get comment thread (comment + replies)
  static Future<List<DocumentComment>> getCommentThread(String commentId) async {
    final allComments = await _getAllComments();
    final mainComment = allComments.firstWhere((c) => c.id == commentId);
    final replies = allComments
        .where((c) => c.parentCommentId == commentId)
        .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    
    return [mainComment, ...replies];
  }

  // Reply to a comment
  static Future<void> replyToComment({
    required String parentCommentId,
    required String documentId,
    required String authorId,
    required String authorName,
    required String authorEmail,
    required String reply,
    List<String>? mentions,
  }) async {
    await addComment(
      documentId: documentId,
      authorId: authorId,
      authorName: authorName,
      authorEmail: authorEmail,
      comment: reply,
      parentCommentId: parentCommentId,
      mentions: mentions,
    );
  }

  // Resolve/Unresolve a comment
  static Future<void> toggleCommentResolution(String commentId) async {
    final allComments = await _getAllComments();
    final commentIndex = allComments.indexWhere((c) => c.id == commentId);
    
    if (commentIndex != -1) {
      final comment = allComments[commentIndex];
      final updatedComment = DocumentComment(
        id: comment.id,
        documentId: comment.documentId,
        authorId: comment.authorId,
        authorName: comment.authorName,
        authorEmail: comment.authorEmail,
        comment: comment.comment,
        createdAt: comment.createdAt,
        parentCommentId: comment.parentCommentId,
        mentions: comment.mentions,
        isResolved: !comment.isResolved,
        metadata: comment.metadata,
      );

      allComments[commentIndex] = updatedComment;
      await _saveAllComments(allComments);
    }
  }

  // Delete a comment
  static Future<void> deleteComment(String commentId) async {
    final allComments = await _getAllComments();
    final updatedComments = allComments
        .where((c) => c.id != commentId && c.parentCommentId != commentId)
        .toList();
    
    await _saveAllComments(updatedComments);
  }

  // Get comments by author
  static Future<List<DocumentComment>> getCommentsByAuthor(String authorId) async {
    final allComments = await _getAllComments();
    return allComments
        .where((c) => c.authorId == authorId)
        .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)); // Newest first
  }

  // Get mentions for a user
  static Future<List<DocumentComment>> getMentionsForUser(String userId) async {
    final allComments = await _getAllComments();
    return allComments
        .where((c) => c.mentions.contains(userId))
        .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)); // Newest first
  }

  // Get comment statistics
  static Future<Map<String, dynamic>> getCommentStats(String documentId) async {
    final comments = await getDocumentComments(documentId);
    
    final totalComments = comments.length;
    final resolvedComments = comments.where((c) => c.isResolved).length;
    final pendingComments = totalComments - resolvedComments;
    final replies = comments.where((c) => c.isReply).length;
    final mainComments = totalComments - replies;
    
    final authors = comments.map((c) => c.authorId).toSet().length;
    final recentComments = comments.where((c) => 
        DateTime.now().difference(c.createdAt).inDays < 7).length;

    return {
      'totalComments': totalComments,
      'resolvedComments': resolvedComments,
      'pendingComments': pendingComments,
      'mainComments': mainComments,
      'replies': replies,
      'uniqueAuthors': authors,
      'recentComments': recentComments,
      'resolutionRate': totalComments > 0 
          ? (resolvedComments / totalComments * 100).toStringAsFixed(1)
          : '0.0',
    };
  }

  // Search comments
  static Future<List<DocumentComment>> searchComments(
    String documentId, 
    String query,
  ) async {
    final comments = await getDocumentComments(documentId);
    final lowercaseQuery = query.toLowerCase();
    
    return comments.where((c) => 
        c.comment.toLowerCase().contains(lowercaseQuery) ||
        c.authorName.toLowerCase().contains(lowercaseQuery)
    ).toList();
  }

  // Get all comments (private)
  static Future<List<DocumentComment>> _getAllComments() async {
    try {
      final jsonString = _getFromLocalStorage(_commentsKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        return jsonList.map((json) => DocumentComment.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error loading comments: $e');
    }
    
    return [];
  }

  // Save comment (private)
  static Future<void> _saveComment(DocumentComment comment) async {
    final allComments = await _getAllComments();
    allComments.add(comment);
    await _saveAllComments(allComments);
  }

  // Save all comments (private)
  static Future<void> _saveAllComments(List<DocumentComment> comments) async {
    final jsonString = jsonEncode(comments.map((c) => c.toJson()).toList());
    _saveToLocalStorage(_commentsKey, jsonString);
  }

  // Generate unique ID
  static String _generateId() {
    return DateTime.now().millisecondsSinceEpoch.toString() + 
           (DateTime.now().microsecond % 1000).toString();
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
