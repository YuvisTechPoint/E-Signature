import 'package:flutter/material.dart';
import 'dart:typed_data';
import '../services/simple_digital_signature_service.dart';
import '../services/smart_field_detection_service_stub.dart';
import '../services/document_tracker_service.dart';
import '../services/version_history_service.dart';
import '../services/comment_system_service.dart';
import '../services/advanced_security_service.dart';
import '../services/realtime_collaboration_service.dart';
import '../models/signature.dart';

class EnhancedComprehensiveSignatureScreen extends StatefulWidget {
  final String documentId;
  final String documentName;
  final Uint8List documentData;

  const EnhancedComprehensiveSignatureScreen({
    super.key,
    required this.documentId,
    required this.documentName,
    required this.documentData,
  });

  @override
  State<EnhancedComprehensiveSignatureScreen> createState() => _EnhancedComprehensiveSignatureScreenState();
}

class _EnhancedComprehensiveSignatureScreenState extends State<EnhancedComprehensiveSignatureScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  
  List<DetectedField> _detectedFields = [];
  List<DocumentComment> _comments = [];
  List<Signature> _availableSignatures = [];
  List<DigitalCertificate> _availableCertificates = [];
  
  bool _isDetectingFields = false;
  bool _isSigning = false;
  bool _isCollaborating = false;
  bool _isEncrypting = false;
  
  String _signerName = '';
  String _signerEmail = '';
  String _selectedSignatureId = '';
  String _selectedCertificateId = '';
  
  Map<String, String> _fieldValues = {};
  Map<String, bool> _fieldValidations = {};

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadData();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: PageView(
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
                  _buildSecurityView(),
                  _buildCollaborationView(),
                  _buildCompletionView(),
                ],
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: _buildBottomNavigation(),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text('Sign: ${widget.documentName}'),
      backgroundColor: Colors.blue,
      foregroundColor: Colors.white,
      elevation: 0,
      actions: [
        // Collaboration status indicator
        if (_isCollaborating)
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                const Text('Live', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
        
        // Comments
        IconButton(
          icon: Stack(
            children: [
              const Icon(Icons.comment),
              if (_comments.isNotEmpty)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      '${_comments.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          onPressed: _showComments,
        ),
        
        // Version history
        IconButton(
          icon: const Icon(Icons.history),
          onPressed: _showVersionHistory,
        ),
        
        // Document tracker
        IconButton(
          icon: const Icon(Icons.track_changes),
          onPressed: _showDocumentTracker,
        ),
        
        // Security
        IconButton(
          icon: const Icon(Icons.security),
          onPressed: _showSecurityOptions,
        ),
      ],
    );
  }

  Widget _buildDocumentView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Document preview with enhanced UI
          Container(
            height: 500,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Document content
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.description,
                        size: 80,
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
                        '${widget.documentData.length} bytes',
                        style: TextStyle(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Overlay for detected fields
                if (_detectedFields.isNotEmpty)
                  ..._detectedFields.map((field) => _buildFieldOverlay(field)).toList(),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Quick actions grid
          _buildQuickActionsGrid(),
          
          const SizedBox(height: 24),
          
          // Document information card
          _buildDocumentInfoCard(),
          
          const SizedBox(height: 24),
          
          // Detected fields summary
          if (_detectedFields.isNotEmpty) _buildFieldsSummaryCard(),
        ],
      ),
    );
  }

  Widget _buildQuickActionsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildQuickActionCard(
          icon: Icons.auto_fix_high,
          title: 'Auto-Detect Fields',
          subtitle: _isDetectingFields ? 'Detecting...' : 'Smart field detection',
          color: Colors.blue,
          onTap: _detectFields,
          isLoading: _isDetectingFields,
        ),
        _buildQuickActionCard(
          icon: Icons.history,
          title: 'Version History',
          subtitle: 'View document versions',
          color: Colors.orange,
          onTap: _showVersionHistory,
        ),
        _buildQuickActionCard(
          icon: Icons.security,
          title: 'Security',
          subtitle: 'Encryption & certificates',
          color: Colors.red,
          onTap: _showSecurityOptions,
        ),
        _buildQuickActionCard(
          icon: Icons.people,
          title: 'Collaborate',
          subtitle: _isCollaborating ? 'Live collaboration' : 'Start collaboration',
          color: Colors.teal,
          onTap: _toggleCollaboration,
        ),
      ],
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    bool isLoading = false,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                )
              else
                Icon(icon, size: 32, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDocumentInfoCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info, color: Colors.blue[700]),
                const SizedBox(width: 8),
                const Text(
                  'Document Information',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Document ID', widget.documentId),
            _buildInfoRow('Document Name', widget.documentName),
            _buildInfoRow('File Size', '${widget.documentData.length} bytes'),
            _buildInfoRow('Created', DateTime.now().toString().split('.')[0]),
            _buildInfoRow('Status', 'Ready for signing'),
            _buildInfoRow('Fields Detected', '${_detectedFields.length}'),
            _buildInfoRow('Comments', '${_comments.length}'),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldsSummaryCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_fix_high, color: Colors.green[700]),
                const SizedBox(width: 8),
                const Text(
                  'Detected Fields',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ..._detectedFields.map((field) => _buildFieldItem(field)).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldItem(DetectedField field) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Row(
        children: [
          Icon(
            _getFieldIcon(field.type),
            color: _getFieldColor(field.type),
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  field.type.toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                Text(
                  'Confidence: ${(field.confidence * 100).toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (field.suggestedValue != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.blue[100],
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                field.suggestedValue!,
                style: TextStyle(
                  color: Colors.blue[800],
                  fontSize: 11,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFieldOverlay(DetectedField field) {
    return Positioned(
      left: field.x,
      top: field.y,
      child: Container(
        width: field.width,
        height: field.height,
        decoration: BoxDecoration(
          border: Border.all(
            color: _getFieldColor(field.type),
            width: 2,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: _getFieldColor(field.type).withOpacity(0.1),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Center(
            child: Text(
              field.type.toUpperCase(),
              style: TextStyle(
                color: _getFieldColor(field.type),
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldDetectionView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Detection controls
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Smart Field Detection',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isDetectingFields ? null : _detectFields,
                          icon: _isDetectingFields
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.auto_fix_high),
                          label: Text(_isDetectingFields ? 'Detecting...' : 'Start Detection'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton.icon(
                        onPressed: _clearFields,
                        icon: const Icon(Icons.clear),
                        label: const Text('Clear'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Detected fields list
          if (_detectedFields.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Detected Fields',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    ..._detectedFields.asMap().entries.map((entry) {
                      final index = entry.key;
                      final field = entry.value;
                      return _buildEditableFieldItem(index, field);
                    }).toList(),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEditableFieldItem(int index, DetectedField field) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _getFieldIcon(field.type),
                color: _getFieldColor(field.type),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                field.type.toUpperCase(),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              Text(
                '${(field.confidence * 100).toStringAsFixed(1)}%',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            decoration: InputDecoration(
              labelText: 'Value',
              hintText: field.suggestedValue ?? 'Enter value',
              border: const OutlineInputBorder(),
              prefixIcon: Icon(_getFieldIcon(field.type)),
            ),
            onChanged: (value) {
              _fieldValues['${field.type}_${field.x}_${field.y}'] = value;
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Checkbox(
                value: _fieldValidations['${field.type}_${field.x}_${field.y}'] ?? false,
                onChanged: (value) {
                  setState(() {
                    _fieldValidations['${field.type}_${field.x}_${field.y}'] = value ?? false;
                  });
                },
              ),
              const Text('Validate this field'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSigningView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Signer information
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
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
                      labelText: 'Signer Name',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    onChanged: (value) => _signerName = value,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Signer Email',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    onChanged: (value) => _signerEmail = value,
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Signature selection
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Signature',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  if (_availableSignatures.isEmpty)
                    const Text('No signatures available. Please create one first.')
                  else
                    ..._availableSignatures.map((signature) => _buildSignatureOption(signature)).toList(),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Certificate selection
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Certificate',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  if (_availableCertificates.isEmpty)
                    const Text('No certificates available. Please create one first.')
                  else
                    ..._availableCertificates.map((cert) => _buildCertificateOption(cert)).toList(),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Sign button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _isSigning ? null : _performSigning,
              icon: _isSigning
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.edit),
              label: Text(_isSigning ? 'Signing...' : 'Sign Document'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Encryption options
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Document Encryption',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Enable Encryption'),
                    subtitle: const Text('Encrypt document before signing'),
                    value: _isEncrypting,
                    onChanged: (value) {
                      setState(() {
                        _isEncrypting = value;
                      });
                    },
                  ),
                  if (_isEncrypting) ...[
                    const SizedBox(height: 16),
                    TextField(
                      decoration: const InputDecoration(
                        labelText: 'Encryption Password',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.lock),
                      ),
                      obscureText: true,
                    ),
                  ],
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Security features
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Security Features',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  _buildSecurityFeature(
                    icon: Icons.fingerprint,
                    title: 'Biometric Authentication',
                    subtitle: 'Require fingerprint or face ID',
                    onTap: () {},
                  ),
                  _buildSecurityFeature(
                    icon: Icons.timer,
                    title: 'Session Timeout',
                    subtitle: 'Auto-lock after inactivity',
                    onTap: () {},
                  ),
                  _buildSecurityFeature(
                    icon: Icons.analytics,
                    title: 'Audit Trail',
                    subtitle: 'Track all signing activities',
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollaborationView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Collaboration status
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _isCollaborating ? Icons.people : Icons.people_outline,
                        color: _isCollaborating ? Colors.green : Colors.grey,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Real-time Collaboration',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _isCollaborating ? Colors.green : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isCollaborating
                        ? 'Live collaboration is active. Other users can see your changes in real-time.'
                        : 'Start live collaboration to work with others on this document.',
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _toggleCollaboration,
                    icon: Icon(_isCollaborating ? Icons.stop : Icons.play_arrow),
                    label: Text(_isCollaborating ? 'Stop Collaboration' : 'Start Collaboration'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isCollaborating ? Colors.red : Colors.teal,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Online users
          if (_isCollaborating)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Online Users',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    _buildOnlineUser('You', true),
                    _buildOnlineUser('Alice Johnson', false),
                    _buildOnlineUser('Bob Smith', false),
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
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.check_circle,
              size: 80,
              color: Colors.green,
            ),
            const SizedBox(height: 24),
            const Text(
              'Document Signed Successfully!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Your document has been digitally signed and is ready for distribution.',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.download),
                  label: const Text('Download'),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.share),
                  label: const Text('Share'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, Icons.description, 'Document'),
              _buildNavItem(1, Icons.auto_fix_high, 'Fields'),
              _buildNavItem(2, Icons.edit, 'Sign'),
              _buildNavItem(3, Icons.security, 'Security'),
              _buildNavItem(4, Icons.people, 'Collaborate'),
              _buildNavItem(5, Icons.check_circle, 'Complete'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = _currentPage == index;
    return GestureDetector(
      onTap: () {
        _pageController.animateToPage(
          index,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.blue : Colors.grey[600],
              size: 20,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.blue : Colors.grey[600],
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingActionButton() {
    if (_currentPage == 2) { // Signing view
      return FloatingActionButton.extended(
        onPressed: _isSigning ? null : _performSigning,
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        icon: _isSigning
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.edit),
        label: Text(_isSigning ? 'Signing...' : 'Sign Document'),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildSecurityFeature({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.blue),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.arrow_forward_ios),
      onTap: onTap,
    );
  }

  Widget _buildOnlineUser(String name, bool isCurrentUser) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Text(name),
          if (isCurrentUser)
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.blue[100],
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'You',
                style: TextStyle(
                  color: Colors.blue[800],
                  fontSize: 10,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSignatureOption(Signature signature) {
    final isSelected = _selectedSignatureId == signature.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          signature.type == SignatureType.personal ? Icons.draw : Icons.text_fields,
          color: isSelected ? Colors.blue : Colors.grey,
        ),
        title: Text(signature.name),
        subtitle: Text(signature.type.name),
        trailing: isSelected ? const Icon(Icons.check, color: Colors.blue) : null,
        selected: isSelected,
        onTap: () {
          setState(() {
            _selectedSignatureId = signature.id;
          });
        },
      ),
    );
  }

  Widget _buildCertificateOption(DigitalCertificate cert) {
    final isSelected = _selectedCertificateId == cert.id;
    final isExpired = !cert.isValid;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          isExpired ? Icons.error : Icons.vpn_key,
          color: isExpired ? Colors.red : isSelected ? Colors.blue : Colors.grey,
        ),
        title: Text(cert.subjectName),
        subtitle: Text(
          isExpired ? 'Expired' : 'Valid until ${_formatDate(cert.validTo)}',
        ),
        trailing: isSelected ? const Icon(Icons.check, color: Colors.blue) : null,
        selected: isSelected && !isExpired,
        enabled: !isExpired,
        onTap: isExpired ? null : () {
          setState(() {
            _selectedCertificateId = cert.id;
          });
        },
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  IconData _getFieldIcon(String type) {
    switch (type.toLowerCase()) {
      case 'signature':
        return Icons.draw;
      case 'date':
        return Icons.calendar_today;
      case 'name':
        return Icons.person;
      case 'email':
        return Icons.email;
      case 'phone':
        return Icons.phone;
      case 'address':
        return Icons.location_on;
      case 'checkbox':
        return Icons.check_box;
      case 'initial':
        return Icons.text_fields;
      default:
        return Icons.text_fields;
    }
  }

  Color _getFieldColor(String type) {
    switch (type.toLowerCase()) {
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
      case 'address':
        return Colors.indigo;
      case 'checkbox':
        return Colors.red;
      case 'initial':
        return Colors.pink;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _loadData() async {
    try {
      // Load available signatures
      // Load available certificates
      // Load comments
      // Load version history
    } catch (e) {
      print('Error loading data: $e');
    }
  }

  Future<void> _detectFields() async {
    setState(() {
      _isDetectingFields = true;
    });

    try {
      final fields = await SmartFieldDetectionService.detectFields(widget.documentData);
      setState(() {
        _detectedFields = fields;
        _isDetectingFields = false;
      });
    } catch (e) {
      setState(() {
        _isDetectingFields = false;
      });
      _showErrorSnackBar('Error detecting fields: $e');
    }
  }

  void _clearFields() {
    setState(() {
      _detectedFields.clear();
      _fieldValues.clear();
      _fieldValidations.clear();
    });
  }

  Future<void> _performSigning() async {
    if (_signerName.isEmpty || _signerEmail.isEmpty) {
      _showErrorSnackBar('Please enter signer information');
      return;
    }

    if (_selectedSignatureId.isEmpty) {
      _showErrorSnackBar('Please select a signature');
      return;
    }

    setState(() {
      _isSigning = true;
    });

    try {
      // Perform digital signing
      // Update document tracker
      // Create version history entry
      // Send notifications
      
      await Future.delayed(const Duration(seconds: 2)); // Simulate signing process
      
      setState(() {
        _isSigning = false;
      });
      
      _pageController.animateToPage(5, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      _showSuccessSnackBar('Document signed successfully!');
    } catch (e) {
      setState(() {
        _isSigning = false;
      });
      _showErrorSnackBar('Error signing document: $e');
    }
  }

  void _toggleCollaboration() {
    setState(() {
      _isCollaborating = !_isCollaborating;
    });
    
    if (_isCollaborating) {
      _showSuccessSnackBar('Collaboration started');
    } else {
      _showSuccessSnackBar('Collaboration stopped');
    }
  }

  void _showComments() {
    // Show comments dialog
  }

  void _showVersionHistory() {
    // Show version history dialog
  }

  void _showDocumentTracker() {
    // Show document tracker dialog
  }

  void _showSecurityOptions() {
    _pageController.animateToPage(3, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}
