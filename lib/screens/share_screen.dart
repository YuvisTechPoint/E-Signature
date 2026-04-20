import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/share_service.dart';
import '../services/qr_code_service.dart';
import '../models/scanned_document.dart';

class ShareScreen extends StatefulWidget {
  final ScannedDocument document;
  final List<ScannedDocument>? multipleDocuments;

  const ShareScreen({
    super.key,
    required this.document,
    this.multipleDocuments,
  });

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _messageController = TextEditingController();
  String _selectedShareMethod = 'system';
  bool _isSharing = false;
  Map<String, dynamic> _shareStats = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadShareStats();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadShareStats() async {
    try {
      final stats = await ShareService.getShareStatistics();
      setState(() {
        _shareStats = stats;
      });
    } catch (e) {
      print('Error loading share stats: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.multipleDocuments != null
              ? 'Share Documents (${widget.multipleDocuments!.length})'
              : 'Share Document',
        ),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.share), text: 'Share'),
            Tab(icon: Icon(Icons.qr_code), text: 'QR Code'),
            Tab(icon: Icon(Icons.analytics), text: 'Stats'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildShareTab(),
          _buildQRCodeTab(),
          _buildStatsTab(),
        ],
      ),
    );
  }

  Widget _buildShareTab() {
    final shareMethods = ShareService.getAvailableShareMethods();
    final isMultiple = widget.multipleDocuments != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Document preview
          _buildDocumentPreview(),

          const SizedBox(height: 24),

          // Message input
          Text(
            'Add a message (optional)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _messageController,
            decoration: const InputDecoration(
              hintText: 'Enter a message to include with the share...',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.message),
            ),
            maxLines: 3,
          ),

          const SizedBox(height: 24),

          // Share methods
          Text(
            'Choose how to share',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),

          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.2,
            ),
            itemCount: shareMethods.length,
            itemBuilder: (context, index) {
              final method = shareMethods[index];
              final isSelected = _selectedShareMethod == method.id;

              return Card(
                elevation: isSelected ? 4 : 1,
                color: isSelected ? method.color.withOpacity(0.1) : null,
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _selectedShareMethod = method.id;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          method.icon,
                          size: 32,
                          color: isSelected ? method.color : Colors.grey[600],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          method.name,
                          style: TextStyle(
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            color: isSelected ? method.color : Colors.grey[700],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          method.description,
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[500],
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
            },
          ),

          const SizedBox(height: 24),

          // Share button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _isSharing ? null : _shareDocument,
              icon: _isSharing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(
                _isSharing
                    ? 'Sharing...'
                    : isMultiple
                        ? 'Share ${widget.multipleDocuments!.length} Documents'
                        : 'Share Document',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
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

  Widget _buildQRCodeTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // QR Code preview
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  spreadRadius: 2,
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                QRCodeService.generateQRCodeWidget(
                  data: 'https://yourapp.com/document/${widget.document.id}',
                  size: 200,
                  foregroundColor: Colors.black,
                  backgroundColor: Colors.white,
                ),
                const SizedBox(height: 16),
                Text(
                  'Document: ${widget.document.name}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Scan this QR code to access the document',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // QR Code actions
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _saveQRCode,
                  icon: const Icon(Icons.download),
                  label: const Text('Save QR Code'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _shareQRCode,
                  icon: const Icon(Icons.share),
                  label: const Text('Share QR Code'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // QR Code types
          Text(
            'Generate different QR codes',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),

          _buildQRCodeTypeCard(
            title: 'Document Link',
            description: 'Direct link to the document',
            icon: Icons.link,
            onTap: _generateDocumentQRCode,
          ),

          _buildQRCodeTypeCard(
            title: 'Contact Info',
            description: 'Share your contact information',
            icon: Icons.person,
            onTap: _generateContactQRCode,
          ),

          _buildQRCodeTypeCard(
            title: 'WiFi Access',
            description: 'Share WiFi credentials',
            icon: Icons.wifi,
            onTap: _generateWiFiQRCode,
          ),
        ],
      ),
    );
  }

  Widget _buildStatsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Share statistics
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Share Statistics',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  _buildStatRow(
                    'Total Shares',
                    '${_shareStats['totalShares'] ?? 0}',
                    Icons.share,
                    Colors.blue,
                  ),
                  _buildStatRow(
                    'Email Shares',
                    '${_shareStats['emailShares'] ?? 0}',
                    Icons.email,
                    Colors.red,
                  ),
                  _buildStatRow(
                    'WhatsApp Shares',
                    '${_shareStats['whatsappShares'] ?? 0}',
                    Icons.chat,
                    Colors.green,
                  ),
                  _buildStatRow(
                    'QR Code Generations',
                    '${_shareStats['qrCodeGenerations'] ?? 0}',
                    Icons.qr_code,
                    Colors.purple,
                  ),
                  _buildStatRow(
                    'Link Shares',
                    '${_shareStats['linkShares'] ?? 0}',
                    Icons.link,
                    Colors.teal,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Recent shares
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recent Shares',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  _buildRecentShareItem(
                    'Document.pdf',
                    'Email',
                    '2 hours ago',
                    Icons.email,
                    Colors.red,
                  ),
                  _buildRecentShareItem(
                    'Contract.pdf',
                    'WhatsApp',
                    '1 day ago',
                    Icons.chat,
                    Colors.green,
                  ),
                  _buildRecentShareItem(
                    'Invoice.pdf',
                    'QR Code',
                    '3 days ago',
                    Icons.qr_code,
                    Colors.purple,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentPreview() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.picture_as_pdf,
                color: Colors.blue,
                size: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.document.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Created: ${_formatDate(widget.document.createdAt)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  Text(
                    'Size: ${_formatFileSize(widget.document.fileSize)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQRCodeTypeCard({
    required String title,
    required String description,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue.withOpacity(0.1),
          child: Icon(icon, color: Colors.blue),
        ),
        title: Text(title),
        subtitle: Text(description),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: onTap,
      ),
    );
  }

  Widget _buildStatRow(String label, String value, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentShareItem(
    String documentName,
    String method,
    String time,
    IconData icon,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  documentName,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  'Shared via $method',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Text(
            time,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _shareDocument() async {
    setState(() {
      _isSharing = true;
    });

    try {
      if (widget.multipleDocuments != null) {
        await ShareService.shareMultipleDocuments(
          documentPaths: widget.multipleDocuments!
              .map((doc) => doc.filePath)
              .toList(),
          title: 'Documents',
          message: _messageController.text.isNotEmpty
              ? _messageController.text
              : null,
        );
      } else {
        await ShareService.shareDocument(
          documentPath: widget.document.filePath,
          documentName: widget.document.name,
          shareMethod: _selectedShareMethod,
          message: _messageController.text.isNotEmpty
              ? _messageController.text
              : null,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.multipleDocuments != null
                  ? 'Documents shared successfully!'
                  : 'Document shared successfully!',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sharing document: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() {
        _isSharing = false;
      });
    }
  }

  Future<void> _saveQRCode() async {
    try {
      final qrData = await QRCodeService.generateDocumentQRCode(
        documentId: widget.document.id,
        documentName: widget.document.name,
        customMessage: _messageController.text.isNotEmpty
            ? _messageController.text
            : null,
      );

      final filePath = await QRCodeService.saveQRCodeToFile(
        data: qrData,
        fileName: '${widget.document.name}_qr.png',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('QR code saved to: $filePath'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving QR code: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _shareQRCode() async {
    try {
      final qrData = await QRCodeService.generateDocumentQRCode(
        documentId: widget.document.id,
        documentName: widget.document.name,
        customMessage: _messageController.text.isNotEmpty
            ? _messageController.text
            : null,
      );

      final filePath = await QRCodeService.saveQRCodeToFile(
        data: qrData,
        fileName: '${widget.document.name}_qr.png',
      );

      await ShareService.shareDocument(
        documentPath: filePath,
        documentName: '${widget.document.name}_qr.png',
        shareMethod: 'system',
        message: 'QR code for ${widget.document.name}',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error sharing QR code: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _generateDocumentQRCode() {
    // Show dialog for document QR code generation
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Document QR Code'),
        content: const Text('This will generate a QR code that links directly to this document.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _saveQRCode();
            },
            child: const Text('Generate'),
          ),
        ],
      ),
    );
  }

  void _generateContactQRCode() {
    // Show dialog for contact QR code generation
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Contact QR Code'),
        content: const Text('This will generate a QR code with your contact information.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // In a real implementation, you would collect contact info
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Contact QR code generation not implemented yet')),
              );
            },
            child: const Text('Generate'),
          ),
        ],
      ),
    );
  }

  void _generateWiFiQRCode() {
    // Show dialog for WiFi QR code generation
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('WiFi QR Code'),
        content: const Text('This will generate a QR code with WiFi credentials.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // In a real implementation, you would collect WiFi credentials
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('WiFi QR code generation not implemented yet')),
              );
            },
            child: const Text('Generate'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
