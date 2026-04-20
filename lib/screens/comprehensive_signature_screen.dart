import 'package:flutter/material.dart';
import 'dart:typed_data';
import '../services/simple_digital_signature_service.dart';
import '../services/smart_field_detection_service_stub.dart';
import '../services/document_tracker_service.dart';
import '../services/version_history_service.dart';
import '../services/comment_system_service.dart';

class ComprehensiveSignatureScreen extends StatefulWidget {
  final String documentId;
  final String documentName;
  final Uint8List documentData;

  const ComprehensiveSignatureScreen({
    super.key,
    required this.documentId,
    required this.documentName,
    required this.documentData,
  });

  @override
  State<ComprehensiveSignatureScreen> createState() => _ComprehensiveSignatureScreenState();
}

class _ComprehensiveSignatureScreenState extends State<ComprehensiveSignatureScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  
  List<DetectedField> _detectedFields = [];
  List<DocumentComment> _comments = [];
  bool _isDetectingFields = false;
  bool _isSigning = false;
  String _signerName = '';
  String _signerEmail = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Sign: ${widget.documentName}'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.comment),
            onPressed: _showComments,
          ),
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: _showVersionHistory,
          ),
          IconButton(
            icon: const Icon(Icons.track_changes),
            onPressed: _showDocumentTracker,
          ),
        ],
      ),
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) {
          setState(() {
            _currentPage = index;
          });
        },
        children: [
          _buildDocumentView(),
          _buildFieldDetectionView(),
          _buildSigningView(),
          _buildCompletionView(),
        ],
      ),
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  Widget _buildDocumentView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Document preview
          Container(
            height: 400,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Center(
              child: Icon(Icons.description, size: 64, color: Colors.grey),
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Quick actions
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _detectFields,
                  icon: _isDetectingFields 
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_fix_high),
                  label: Text(_isDetectingFields ? 'Detecting...' : 'Auto-Detect Fields'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _showVersionHistory,
                  icon: const Icon(Icons.history),
                  label: const Text('Version History'),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 20),
          
          // Document info
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Document Information',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  _buildInfoRow('Document ID', widget.documentId),
                  _buildInfoRow('Document Name', widget.documentName),
                  _buildInfoRow('File Size', '${widget.documentData.length} bytes'),
                  _buildInfoRow('Created', DateTime.now().toString().split('.')[0]),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldDetectionView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Detected Fields',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          
          if (_detectedFields.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Text(
                  'No fields detected yet. Tap "Auto-Detect Fields" to scan the document.',
                  style: TextStyle(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            ..._detectedFields.map((field) => _buildFieldCard(field)),
          
          const SizedBox(height: 20),
          
          // Auto-fill suggestions
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Auto-Fill Suggestions',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<Map<String, String>>(
                    future: SmartFieldDetectionService.getAutoFillSuggestions(),
                    builder: (context, snapshot) {
                      if (snapshot.hasData) {
                        final suggestions = snapshot.data!;
                        return Column(
                          children: [
                            _buildSuggestionField('Name', suggestions['name'] ?? ''),
                            _buildSuggestionField('Email', suggestions['email'] ?? ''),
                            _buildSuggestionField('Phone', suggestions['phone'] ?? ''),
                            _buildSuggestionField('Date', suggestions['date'] ?? ''),
                          ],
                        );
                      }
                      return const CircularProgressIndicator();
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSigningView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sign Document',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          
          // Signer information
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Signer Information',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Your Name',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _signerName = value;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Your Email',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _signerEmail = value;
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 20),
          
          // Signature area
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Digital Signature',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 200,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Center(
                      child: Text(
                        'Signature Canvas\n(Tap to draw your signature)',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _clearSignature,
                          icon: const Icon(Icons.clear),
                          label: const Text('Clear'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _signDocument,
                          icon: _isSigning 
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.check),
                          label: Text(_isSigning ? 'Signing...' : 'Sign Document'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle,
              size: 64,
              color: Colors.green,
            ),
            const SizedBox(height: 16),
            const Text(
              'Document Signed Successfully!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Your digital signature has been applied to "${widget.documentName}"',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _showVersionHistory,
                    icon: const Icon(Icons.history),
                    label: const Text('View History'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.home),
                    label: const Text('Go Home'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldCard(DetectedField field) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            Icon(
              _getFieldIcon(field.type),
              color: _getFieldColor(field.type),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    field.value,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  Text(
                    '${field.type.toUpperCase()} • ${(field.confidence * 100).toStringAsFixed(0)}% confidence',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => _editField(field),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionField(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Enter $label',
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              controller: TextEditingController(text: value),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: () => _applySuggestion(label, value),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return BottomNavigationBar(
      currentIndex: _currentPage,
      onTap: (index) {
        _pageController.animateToPage(
          index,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      },
      type: BottomNavigationBarType.fixed,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.description),
          label: 'Document',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.auto_fix_high),
          label: 'Fields',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.edit),
          label: 'Sign',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.check_circle),
          label: 'Complete',
        ),
      ],
    );
  }

  IconData _getFieldIcon(String type) {
    switch (type) {
      case 'signature':
        return Icons.edit;
      case 'date':
        return Icons.calendar_today;
      case 'name':
        return Icons.person;
      case 'email':
        return Icons.email;
      case 'phone':
        return Icons.phone;
      default:
        return Icons.text_fields;
    }
  }

  Color _getFieldColor(String type) {
    switch (type) {
      case 'signature':
        return Colors.blue;
      case 'date':
        return Colors.green;
      case 'name':
        return Colors.orange;
      case 'email':
        return Colors.purple;
      case 'phone':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  Future<void> _loadData() async {
    // Load comments
    final comments = await CommentSystemService.getDocumentComments(widget.documentId);
    setState(() {
      _comments = comments;
    });
  }

  Future<void> _detectFields() async {
    setState(() {
      _isDetectingFields = true;
    });

    try {
      final fields = await SmartFieldDetectionService.detectFields(widget.documentData);
      await SmartFieldDetectionService.updateDetectionStats(fields);
      
      setState(() {
        _detectedFields = fields;
        _isDetectingFields = false;
      });

      // Move to fields page
      _pageController.animateToPage(
        1,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } catch (e) {
      setState(() {
        _isDetectingFields = false;
      });
      _showSnackBar('Error detecting fields: $e');
    }
  }

  Future<void> _signDocument() async {
    if (_signerName.isEmpty || _signerEmail.isEmpty) {
      _showSnackBar('Please enter your name and email');
      return;
    }

    setState(() {
      _isSigning = true;
    });

    try {
      // Create mock signature data
      final signatureData = Uint8List.fromList('Mock signature data'.codeUnits);
      
      // Create digital signature
      final signature = await SimpleDigitalSignatureService.createSignature(
        signerName: _signerName,
        signerEmail: _signerEmail,
        documentId: widget.documentId,
        signatureImageData: signatureData,
        metadata: {
          'detectedFields': _detectedFields.map((f) => f.toJson()).toList(),
          'signingMethod': 'digital',
        },
      );

      // Create version history entry
      await VersionHistoryService.createVersion(
        documentId: widget.documentId,
        versionName: 'Signed by $_signerName',
        description: 'Document signed with digital signature',
        documentData: widget.documentData,
        createdBy: _signerName,
        action: 'signed',
      );

      // Update document tracker
      await DocumentTrackerService.updateSignerStatus(
        documentId: widget.documentId,
        signerId: _signerName.toLowerCase().replaceAll(' ', '_'),
        newStatus: 'signed',
        signatureId: signature.id,
      );

      setState(() {
        _isSigning = false;
      });

      // Move to completion page
      _pageController.animateToPage(
        3,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } catch (e) {
      setState(() {
        _isSigning = false;
      });
      _showSnackBar('Error signing document: $e');
    }
  }

  void _clearSignature() {
    // Clear signature canvas
    _showSnackBar('Signature cleared');
  }

  void _editField(DetectedField field) {
    // Edit field value
    _showSnackBar('Edit field: ${field.value}');
  }

  void _applySuggestion(String label, String value) {
    // Apply auto-fill suggestion
    _showSnackBar('Applied suggestion for $label: $value');
  }

  void _showComments() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Comments'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: _comments.isEmpty
              ? const Center(child: Text('No comments yet'))
              : ListView.builder(
                  itemCount: _comments.length,
                  itemBuilder: (context, index) {
                    final comment = _comments[index];
                    return ListTile(
                      title: Text(comment.authorName),
                      subtitle: Text(comment.comment),
                      trailing: Text(comment.timeAgo),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showVersionHistory() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Version History'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: FutureBuilder<List<DocumentVersion>>(
            future: VersionHistoryService.getDocumentVersions(widget.documentId),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                final versions = snapshot.data!;
                return ListView.builder(
                  itemCount: versions.length,
                  itemBuilder: (context, index) {
                    final version = versions[index];
                    return ListTile(
                      title: Text(version.versionName),
                      subtitle: Text(version.description),
                      trailing: Text(version.createdAt.toString().split('.')[0]),
                    );
                  },
                );
              }
              return const Center(child: CircularProgressIndicator());
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showDocumentTracker() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Document Tracker'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: FutureBuilder<DocumentStatus?>(
            future: DocumentTrackerService.getDocumentStatus(widget.documentId),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                final status = snapshot.data!;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Status: ${status.status}'),
                    Text('Progress: ${status.progressPercentage.toStringAsFixed(1)}%'),
                    const SizedBox(height: 16),
                    const Text('Signers:'),
                    ...status.signers.map((signer) => ListTile(
                      title: Text(signer.name),
                      subtitle: Text(signer.email),
                      trailing: Text(signer.status),
                    )),
                  ],
                );
              }
              return const Center(child: CircularProgressIndicator());
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }
}
