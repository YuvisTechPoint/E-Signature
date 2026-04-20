import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;

class RealtimeCollaborationService {
  static RealtimeCollaborationService? _instance;
  static RealtimeCollaborationService get instance => _instance ??= RealtimeCollaborationService._();
  
  RealtimeCollaborationService._();

  WebSocketChannel? _channel;
  StreamController<CollaborationEvent>? _eventController;
  StreamController<DocumentUpdate>? _documentUpdateController;
  StreamController<SignatureUpdate>? _signatureUpdateController;
  StreamController<CommentUpdate>? _commentUpdateController;
  StreamController<PresenceUpdate>? _presenceUpdateController;

  String? _currentDocumentId;
  String? _userId;
  String? _userName;
  bool _isConnected = false;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;

  // Getters for streams
  Stream<CollaborationEvent> get eventStream => _eventController?.stream ?? const Stream.empty();
  Stream<DocumentUpdate> get documentUpdateStream => _documentUpdateController?.stream ?? const Stream.empty();
  Stream<SignatureUpdate> get signatureUpdateStream => _signatureUpdateController?.stream ?? const Stream.empty();
  Stream<CommentUpdate> get commentUpdateStream => _commentUpdateController?.stream ?? const Stream.empty();
  Stream<PresenceUpdate> get presenceUpdateStream => _presenceUpdateController?.stream ?? const Stream.empty();

  bool get isConnected => _isConnected;

  /// Initialize the collaboration service
  Future<void> initialize({
    required String userId,
    required String userName,
    String? serverUrl,
  }) async {
    _userId = userId;
    _userName = userName;
    
    _eventController = StreamController<CollaborationEvent>.broadcast();
    _documentUpdateController = StreamController<DocumentUpdate>.broadcast();
    _signatureUpdateController = StreamController<SignatureUpdate>.broadcast();
    _commentUpdateController = StreamController<CommentUpdate>.broadcast();
    _presenceUpdateController = StreamController<PresenceUpdate>.broadcast();

    // For demo purposes, we'll simulate WebSocket connection
    // In a real app, you would connect to an actual WebSocket server
    await _simulateConnection();
  }

  /// Simulate WebSocket connection for demo purposes
  Future<void> _simulateConnection() async {
    _isConnected = true;
    _eventController?.add(CollaborationEvent(
      type: 'connected',
      data: {'message': 'Connected to collaboration server'},
      timestamp: DateTime.now(),
    ));

    // Start heartbeat
    _startHeartbeat();
  }

  /// Connect to a specific document
  Future<void> joinDocument(String documentId) async {
    if (_currentDocumentId == documentId) return;
    
    _currentDocumentId = documentId;
    
    // Simulate joining document
    _eventController?.add(CollaborationEvent(
      type: 'document_joined',
      data: {
        'documentId': documentId,
        'userId': _userId,
        'userName': _userName,
      },
      timestamp: DateTime.now(),
    ));

    // Simulate other users in the document
    _simulatePresenceUpdates();
  }

  /// Leave current document
  Future<void> leaveDocument() async {
    if (_currentDocumentId == null) return;
    
    final documentId = _currentDocumentId;
    _currentDocumentId = null;
    
    _eventController?.add(CollaborationEvent(
      type: 'document_left',
      data: {
        'documentId': documentId,
        'userId': _userId,
      },
      timestamp: DateTime.now(),
    ));
  }

  /// Send document update
  Future<void> sendDocumentUpdate(DocumentUpdate update) async {
    if (!_isConnected || _currentDocumentId == null) return;

    update = update.copyWith(
      documentId: _currentDocumentId!,
      userId: _userId!,
      userName: _userName!,
      timestamp: DateTime.now(),
    );

    _documentUpdateController?.add(update);
    
    // Simulate broadcasting to other users
    _simulateDocumentUpdateBroadcast(update);
  }

  /// Send signature update
  Future<void> sendSignatureUpdate(SignatureUpdate update) async {
    if (!_isConnected || _currentDocumentId == null) return;

    update = update.copyWith(
      documentId: _currentDocumentId!,
      userId: _userId!,
      userName: _userName!,
      timestamp: DateTime.now(),
    );

    _signatureUpdateController?.add(update);
    
    // Simulate broadcasting to other users
    _simulateSignatureUpdateBroadcast(update);
  }

  /// Send comment update
  Future<void> sendCommentUpdate(CommentUpdate update) async {
    if (!_isConnected || _currentDocumentId == null) return;

    update = update.copyWith(
      documentId: _currentDocumentId!,
      userId: _userId!,
      userName: _userName!,
      timestamp: DateTime.now(),
    );

    _commentUpdateController?.add(update);
    
    // Simulate broadcasting to other users
    _simulateCommentUpdateBroadcast(update);
  }

  /// Send presence update
  Future<void> sendPresenceUpdate(PresenceUpdate update) async {
    if (!_isConnected) return;

    update = update.copyWith(
      userId: _userId!,
      userName: _userName!,
      timestamp: DateTime.now(),
    );

    _presenceUpdateController?.add(update);
  }

  /// Start heartbeat to maintain connection
  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (_isConnected) {
        _eventController?.add(CollaborationEvent(
          type: 'heartbeat',
          data: {'timestamp': DateTime.now().toIso8601String()},
          timestamp: DateTime.now(),
        ));
      }
    });
  }

  /// Simulate presence updates for demo
  void _simulatePresenceUpdates() {
    if (_currentDocumentId == null) return;

    // Simulate other users joining/leaving
    Timer.periodic(const Duration(seconds: 10), (timer) {
      if (_currentDocumentId == null) {
        timer.cancel();
        return;
      }

      final randomUsers = [
        {'id': 'user1', 'name': 'Alice Johnson'},
        {'id': 'user2', 'name': 'Bob Smith'},
        {'id': 'user3', 'name': 'Carol Davis'},
      ];

      final randomUser = randomUsers[DateTime.now().millisecond % randomUsers.length];
      
      _presenceUpdateController?.add(PresenceUpdate(
        userId: randomUser['id']!,
        userName: randomUser['name']!,
        status: 'online',
        documentId: _currentDocumentId!,
        timestamp: DateTime.now(),
      ));
    });
  }

  /// Simulate document update broadcast
  void _simulateDocumentUpdateBroadcast(DocumentUpdate update) {
    // In a real app, this would be handled by the WebSocket server
    Timer(const Duration(milliseconds: 500), () {
      _eventController?.add(CollaborationEvent(
        type: 'document_updated',
        data: {
          'documentId': update.documentId,
          'updateType': update.updateType,
          'userId': update.userId,
          'userName': update.userName,
        },
        timestamp: DateTime.now(),
      ));
    });
  }

  /// Simulate signature update broadcast
  void _simulateSignatureUpdateBroadcast(SignatureUpdate update) {
    Timer(const Duration(milliseconds: 500), () {
      _eventController?.add(CollaborationEvent(
        type: 'signature_updated',
        data: {
          'documentId': update.documentId,
          'signatureId': update.signatureId,
          'action': update.action,
          'userId': update.userId,
          'userName': update.userName,
        },
        timestamp: DateTime.now(),
      ));
    });
  }

  /// Simulate comment update broadcast
  void _simulateCommentUpdateBroadcast(CommentUpdate update) {
    Timer(const Duration(milliseconds: 500), () {
      _eventController?.add(CollaborationEvent(
        type: 'comment_updated',
        data: {
          'documentId': update.documentId,
          'commentId': update.commentId,
          'action': update.action,
          'userId': update.userId,
          'userName': update.userName,
        },
        timestamp: DateTime.now(),
      ));
    });
  }

  /// Disconnect from collaboration service
  Future<void> disconnect() async {
    _heartbeatTimer?.cancel();
    _reconnectTimer?.cancel();
    
    await leaveDocument();
    
    _isConnected = false;
    _currentDocumentId = null;
    
    _eventController?.add(CollaborationEvent(
      type: 'disconnected',
      data: {'message': 'Disconnected from collaboration server'},
      timestamp: DateTime.now(),
    ));
  }

  /// Dispose of resources
  void dispose() {
    _heartbeatTimer?.cancel();
    _reconnectTimer?.cancel();
    _channel?.sink.close();
    _eventController?.close();
    _documentUpdateController?.close();
    _signatureUpdateController?.close();
    _commentUpdateController?.close();
    _presenceUpdateController?.close();
  }
}

// Data Models

class CollaborationEvent {
  final String type;
  final Map<String, dynamic> data;
  final DateTime timestamp;

  CollaborationEvent({
    required this.type,
    required this.data,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'data': data,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory CollaborationEvent.fromJson(Map<String, dynamic> json) {
    return CollaborationEvent(
      type: json['type'],
      data: Map<String, dynamic>.from(json['data']),
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

class DocumentUpdate {
  final String documentId;
  final String updateType; // 'content', 'metadata', 'permissions'
  final Map<String, dynamic> data;
  final String userId;
  final String userName;
  final DateTime timestamp;

  DocumentUpdate({
    required this.documentId,
    required this.updateType,
    required this.data,
    required this.userId,
    required this.userName,
    required this.timestamp,
  });

  DocumentUpdate copyWith({
    String? documentId,
    String? updateType,
    Map<String, dynamic>? data,
    String? userId,
    String? userName,
    DateTime? timestamp,
  }) {
    return DocumentUpdate(
      documentId: documentId ?? this.documentId,
      updateType: updateType ?? this.updateType,
      data: data ?? this.data,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'documentId': documentId,
      'updateType': updateType,
      'data': data,
      'userId': userId,
      'userName': userName,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory DocumentUpdate.fromJson(Map<String, dynamic> json) {
    return DocumentUpdate(
      documentId: json['documentId'],
      updateType: json['updateType'],
      data: Map<String, dynamic>.from(json['data']),
      userId: json['userId'],
      userName: json['userName'],
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

class SignatureUpdate {
  final String documentId;
  final String signatureId;
  final String action; // 'added', 'updated', 'deleted', 'moved'
  final Map<String, dynamic> data;
  final String userId;
  final String userName;
  final DateTime timestamp;

  SignatureUpdate({
    required this.documentId,
    required this.signatureId,
    required this.action,
    required this.data,
    required this.userId,
    required this.userName,
    required this.timestamp,
  });

  SignatureUpdate copyWith({
    String? documentId,
    String? signatureId,
    String? action,
    Map<String, dynamic>? data,
    String? userId,
    String? userName,
    DateTime? timestamp,
  }) {
    return SignatureUpdate(
      documentId: documentId ?? this.documentId,
      signatureId: signatureId ?? this.signatureId,
      action: action ?? this.action,
      data: data ?? this.data,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'documentId': documentId,
      'signatureId': signatureId,
      'action': action,
      'data': data,
      'userId': userId,
      'userName': userName,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory SignatureUpdate.fromJson(Map<String, dynamic> json) {
    return SignatureUpdate(
      documentId: json['documentId'],
      signatureId: json['signatureId'],
      action: json['action'],
      data: Map<String, dynamic>.from(json['data']),
      userId: json['userId'],
      userName: json['userName'],
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

class CommentUpdate {
  final String documentId;
  final String commentId;
  final String action; // 'added', 'updated', 'deleted', 'resolved'
  final Map<String, dynamic> data;
  final String userId;
  final String userName;
  final DateTime timestamp;

  CommentUpdate({
    required this.documentId,
    required this.commentId,
    required this.action,
    required this.data,
    required this.userId,
    required this.userName,
    required this.timestamp,
  });

  CommentUpdate copyWith({
    String? documentId,
    String? commentId,
    String? action,
    Map<String, dynamic>? data,
    String? userId,
    String? userName,
    DateTime? timestamp,
  }) {
    return CommentUpdate(
      documentId: documentId ?? this.documentId,
      commentId: commentId ?? this.commentId,
      action: action ?? this.action,
      data: data ?? this.data,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'documentId': documentId,
      'commentId': commentId,
      'action': action,
      'data': data,
      'userId': userId,
      'userName': userName,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory CommentUpdate.fromJson(Map<String, dynamic> json) {
    return CommentUpdate(
      documentId: json['documentId'],
      commentId: json['commentId'],
      action: json['action'],
      data: Map<String, dynamic>.from(json['data']),
      userId: json['userId'],
      userName: json['userName'],
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}

class PresenceUpdate {
  final String userId;
  final String userName;
  final String status; // 'online', 'away', 'offline'
  final String? documentId;
  final DateTime timestamp;

  PresenceUpdate({
    required this.userId,
    required this.userName,
    required this.status,
    this.documentId,
    required this.timestamp,
  });

  PresenceUpdate copyWith({
    String? userId,
    String? userName,
    String? status,
    String? documentId,
    DateTime? timestamp,
  }) {
    return PresenceUpdate(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      status: status ?? this.status,
      documentId: documentId ?? this.documentId,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'userName': userName,
      'status': status,
      'documentId': documentId,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory PresenceUpdate.fromJson(Map<String, dynamic> json) {
    return PresenceUpdate(
      userId: json['userId'],
      userName: json['userName'],
      status: json['status'],
      documentId: json['documentId'],
      timestamp: DateTime.parse(json['timestamp']),
    );
  }
}
