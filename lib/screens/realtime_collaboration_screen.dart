import 'package:flutter/material.dart';
import '../services/realtime_collaboration_service.dart';

class RealtimeCollaborationScreen extends StatefulWidget {
  final String documentId;
  final String documentName;

  const RealtimeCollaborationScreen({
    super.key,
    required this.documentId,
    required this.documentName,
  });

  @override
  State<RealtimeCollaborationScreen> createState() => _RealtimeCollaborationScreenState();
}

class _RealtimeCollaborationScreenState extends State<RealtimeCollaborationScreen>
    with TickerProviderStateMixin {
  final RealtimeCollaborationService _collaborationService = RealtimeCollaborationService.instance;
  
  late AnimationController _pulseController;
  late AnimationController _slideController;
  late Animation<double> _pulseAnimation;
  late Animation<Offset> _slideAnimation;

  List<CollaborationEvent> _events = [];
  List<PresenceUpdate> _onlineUsers = [];
  List<CommentUpdate> _comments = [];
  bool _isConnected = false;
  String _currentUserId = 'user_${DateTime.now().millisecondsSinceEpoch}';
  String _currentUserName = 'Current User';

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeCollaboration();
    _setupListeners();
  }

  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    _pulseController.repeat(reverse: true);
    _slideController.forward();
  }

  Future<void> _initializeCollaboration() async {
    await _collaborationService.initialize(
      userId: _currentUserId,
      userName: _currentUserName,
    );
    await _collaborationService.joinDocument(widget.documentId);
  }

  void _setupListeners() {
    _collaborationService.eventStream.listen((event) {
      setState(() {
        _events.insert(0, event);
        if (_events.length > 50) {
          _events = _events.take(50).toList();
        }
      });
    });

    _collaborationService.presenceUpdateStream.listen((presence) {
      setState(() {
        final existingIndex = _onlineUsers.indexWhere((u) => u.userId == presence.userId);
        if (existingIndex != -1) {
          _onlineUsers[existingIndex] = presence;
        } else {
          _onlineUsers.add(presence);
        }
        _onlineUsers.removeWhere((u) => u.status == 'offline');
      });
    });

    _collaborationService.commentUpdateStream.listen((comment) {
      setState(() {
        _comments.insert(0, comment);
        if (_comments.length > 20) {
          _comments = _comments.take(20).toList();
        }
      });
    });

    // Listen for connection status
    _collaborationService.eventStream.listen((event) {
      if (event.type == 'connected') {
        setState(() {
          _isConnected = true;
        });
      } else if (event.type == 'disconnected') {
        setState(() {
          _isConnected = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _slideController.dispose();
    _collaborationService.leaveDocument();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Collaborate: ${widget.documentName}'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          // Connection status indicator
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: Row(
              children: [
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _isConnected ? _pulseAnimation.value : 1.0,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isConnected ? Colors.green : Colors.red,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 8),
                Text(
                  _isConnected ? 'Connected' : 'Disconnected',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SlideTransition(
        position: _slideAnimation,
        child: Row(
          children: [
            // Main collaboration area
            Expanded(
              flex: 3,
              child: _buildMainArea(),
            ),
            // Sidebar with real-time updates
            Container(
              width: 300,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                border: Border(
                  left: BorderSide(color: Colors.grey[300]!),
                ),
              ),
              child: _buildSidebar(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Document preview area
          Expanded(
            flex: 2,
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.description,
                      size: 64,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.documentName,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Real-time collaboration enabled',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildActionButton(
                          icon: Icons.edit,
                          label: 'Edit Document',
                          onTap: () => _showEditDialog(),
                        ),
                        const SizedBox(width: 16),
                        _buildActionButton(
                          icon: Icons.comment,
                          label: 'Add Comment',
                          onTap: () => _showCommentDialog(),
                        ),
                        const SizedBox(width: 16),
                        _buildActionButton(
                          icon: Icons.draw,
                          label: 'Add Signature',
                          onTap: () => _showSignatureDialog(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Real-time activity feed
          Expanded(
            flex: 1,
            child: _buildActivityFeed(),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }

  Widget _buildActivityFeed() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.timeline, color: Colors.blue[700]),
                const SizedBox(width: 8),
                Text(
                  'Live Activity',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _events.length,
              itemBuilder: (context, index) {
                final event = _events[index];
                return _buildEventItem(event);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventItem(CollaborationEvent event) {
    IconData icon;
    Color color;
    
    switch (event.type) {
      case 'connected':
        icon = Icons.wifi;
        color = Colors.green;
        break;
      case 'disconnected':
        icon = Icons.wifi_off;
        color = Colors.red;
        break;
      case 'document_joined':
        icon = Icons.person_add;
        color = Colors.blue;
        break;
      case 'document_left':
        icon = Icons.person_remove;
        color = Colors.orange;
        break;
      case 'document_updated':
        icon = Icons.edit;
        color = Colors.purple;
        break;
      case 'signature_updated':
        icon = Icons.draw;
        color = Colors.teal;
        break;
      case 'comment_updated':
        icon = Icons.comment;
        color = Colors.indigo;
        break;
      default:
        icon = Icons.info;
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey[200]!),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.data['message'] ?? event.type.replaceAll('_', ' ').toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
                if (event.data['userName'] != null)
                  Text(
                    'by ${event.data['userName']}',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            _formatTime(event.timestamp),
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    return Column(
      children: [
        // Online users
        _buildOnlineUsersSection(),
        
        // Comments section
        _buildCommentsSection(),
      ],
    );
  }

  Widget _buildOnlineUsersSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey[300]!),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.people, color: Colors.blue[700]),
              const SizedBox(width: 8),
              Text(
                'Online Users (${_onlineUsers.length})',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[700],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ..._onlineUsers.map((user) => _buildUserItem(user)).toList(),
        ],
      ),
    );
  }

  Widget _buildUserItem(PresenceUpdate user) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: user.status == 'online' ? Colors.green : Colors.orange,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              user.userName,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentsSection() {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.comment, color: Colors.blue[700]),
                const SizedBox(width: 8),
                Text(
                  'Recent Comments',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue[700],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: _comments.length,
                itemBuilder: (context, index) {
                  final comment = _comments[index];
                  return _buildCommentItem(comment);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommentItem(CommentUpdate comment) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                comment.userName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Text(
                _formatTime(comment.timestamp),
                style: TextStyle(
                  color: Colors.grey[500],
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            comment.data['content'] ?? 'Comment',
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    
    if (difference.inMinutes < 1) {
      return 'now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  void _showEditDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Document'),
        content: const Text('Document editing functionality would be implemented here.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showCommentDialog() {
    final controller = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Comment'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Enter your comment...',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                _collaborationService.sendCommentUpdate(
                  CommentUpdate(
                    documentId: widget.documentId,
                    commentId: DateTime.now().millisecondsSinceEpoch.toString(),
                    action: 'added',
                    data: {'content': controller.text},
                    userId: _currentUserId,
                    userName: _currentUserName,
                    timestamp: DateTime.now(),
                  ),
                );
                Navigator.pop(context);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showSignatureDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Signature'),
        content: const Text('Signature functionality would be implemented here.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
