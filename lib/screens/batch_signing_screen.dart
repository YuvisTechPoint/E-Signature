import 'package:flutter/material.dart';
import 'dart:typed_data';
import '../services/signature_service.dart';
import '../services/pdf_service.dart';
import '../services/simple_digital_signature_service.dart';
import '../services/document_tracker_service.dart';
import '../models/signature.dart';

class BatchSigningScreen extends StatefulWidget {
  const BatchSigningScreen({super.key});

  @override
  State<BatchSigningScreen> createState() => _BatchSigningScreenState();
}

class _BatchSigningScreenState extends State<BatchSigningScreen> {
  final List<BatchDocument> _selectedDocuments = [];
  final List<BatchDocument> _availableDocuments = [];
  bool _isProcessing = false;
  double _progress = 0.0;
  String _currentStatus = '';
  Signature? _selectedSignature;
  String _signerName = '';
  String _signerEmail = '';

  @override
  void initState() {
    super.initState();
    _loadAvailableDocuments();
    _loadUserSignature();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Batch Signing'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_selectedDocuments.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_all),
              onPressed: _clearSelection,
              tooltip: 'Clear Selection',
            ),
        ],
      ),
      body: Column(
        children: [
          _buildSignatureSelector(),
          _buildDocumentList(),
          if (_isProcessing) _buildProgressIndicator(),
          _buildActionButtons(),
        ],
      ),
    );
  }

  Widget _buildSignatureSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(
          bottom: BorderSide(color: Colors.grey[300]!),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Signature',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _selectedSignature != null
                    ? _buildSelectedSignatureCard()
                    : _buildNoSignatureCard(),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: _selectSignature,
                icon: const Icon(Icons.edit),
                label: Text(_selectedSignature != null ? 'Change' : 'Select'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          if (_selectedSignature == null) ...[
            const SizedBox(height: 8),
            Text(
              'Please select a signature to proceed with batch signing',
              style: TextStyle(
                color: Colors.orange[700],
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSelectedSignatureCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.green[100],
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(
              Icons.check,
              color: Colors.green,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedSignature!.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  _selectedSignature!.type.toString().split('.').last.toUpperCase(),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoSignatureCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              Icons.edit,
              color: Colors.grey[600],
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'No signature selected',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentList() {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Documents (${_selectedDocuments.length}/${_availableDocuments.length})',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_availableDocuments.isNotEmpty)
                  TextButton.icon(
                    onPressed: _toggleSelectAll,
                    icon: Icon(
                      _selectedDocuments.length == _availableDocuments.length
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                    ),
                    label: Text(
                      _selectedDocuments.length == _availableDocuments.length
                          ? 'Deselect All'
                          : 'Select All',
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _availableDocuments.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _availableDocuments.length,
                    itemBuilder: (context, index) {
                      final document = _availableDocuments[index];
                      final isSelected = _selectedDocuments.contains(document);
                      
                      return _buildDocumentCard(document, isSelected, index);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.description_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No documents available',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Import documents to start batch signing',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _importDocuments,
            icon: const Icon(Icons.add),
            label: const Text('Import Documents'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentCard(BatchDocument document, bool isSelected, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: CheckboxListTile(
        value: isSelected,
        onChanged: (value) => _toggleDocumentSelection(document),
        title: Text(
          document.name,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Size: ${_formatFileSize(document.size)}'),
            Text('Pages: ${document.pageCount}'),
            if (document.lastModified != null)
              Text('Modified: ${_formatDate(document.lastModified!)}'),
          ],
        ),
        secondary: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isSelected ? Colors.blue[100] : Colors.grey[100],
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            Icons.description,
            color: isSelected ? Colors.blue : Colors.grey[600],
            size: 20,
          ),
        ),
        controlAffinity: ListTileControlAffinity.leading,
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        border: Border(
          top: BorderSide(color: Colors.blue[200]!),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _currentStatus,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                '${(_progress * 100).toInt()}%',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: _progress,
            backgroundColor: Colors.blue[100],
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey[300]!),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _importDocuments,
              icon: const Icon(Icons.add),
              label: const Text('Import More'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: _canStartBatchSigning() ? _startBatchSigning : null,
              icon: const Icon(Icons.edit_document),
              label: Text('Sign ${_selectedDocuments.length} Documents'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _loadAvailableDocuments() {
    // Mock data - in real app, load from document provider
    setState(() {
      _availableDocuments.addAll([
        BatchDocument(
          id: '1',
          name: 'Contract_2024.pdf',
          size: 1024000,
          pageCount: 5,
          lastModified: DateTime.now().subtract(const Duration(hours: 2)),
          data: Uint8List(0), // Mock data
        ),
        BatchDocument(
          id: '2',
          name: 'Invoice_001.pdf',
          size: 512000,
          pageCount: 2,
          lastModified: DateTime.now().subtract(const Duration(days: 1)),
          data: Uint8List(0), // Mock data
        ),
        BatchDocument(
          id: '3',
          name: 'Agreement_Draft.pdf',
          size: 2048000,
          pageCount: 8,
          lastModified: DateTime.now().subtract(const Duration(hours: 6)),
          data: Uint8List(0), // Mock data
        ),
      ]);
    });
  }

  void _loadUserSignature() async {
    final library = await SignatureService.getSignatureLibrary();
    if (library.signatures.isNotEmpty) {
      setState(() {
        _selectedSignature = library.signatures.first;
      });
    }
  }

  void _selectSignature() async {
    // Navigate to signature selection screen
    final result = await Navigator.pushNamed(context, '/signature-library');
    if (result != null && result is Signature) {
      setState(() {
        _selectedSignature = result;
      });
    }
  }

  void _toggleDocumentSelection(BatchDocument document) {
    setState(() {
      if (_selectedDocuments.contains(document)) {
        _selectedDocuments.remove(document);
      } else {
        _selectedDocuments.add(document);
      }
    });
  }

  void _toggleSelectAll() {
    setState(() {
      if (_selectedDocuments.length == _availableDocuments.length) {
        _selectedDocuments.clear();
      } else {
        _selectedDocuments.clear();
        _selectedDocuments.addAll(_availableDocuments);
      }
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedDocuments.clear();
    });
  }

  void _importDocuments() {
    // Navigate to gallery import screen
    Navigator.pushNamed(context, '/gallery-import');
  }

  bool _canStartBatchSigning() {
    return _selectedDocuments.isNotEmpty && _selectedSignature != null;
  }

  Future<void> _startBatchSigning() async {
    if (!_canStartBatchSigning()) return;

    setState(() {
      _isProcessing = true;
      _progress = 0.0;
      _currentStatus = 'Preparing batch signing...';
    });

    try {
      final totalDocuments = _selectedDocuments.length;
      
      for (int i = 0; i < totalDocuments; i++) {
        final document = _selectedDocuments[i];
        
        setState(() {
          _currentStatus = 'Signing ${document.name} (${i + 1}/$totalDocuments)';
          _progress = (i + 1) / totalDocuments;
        });

        // Process each document
        await _processDocument(document);
        
        // Small delay to show progress
        await Future.delayed(const Duration(milliseconds: 500));
      }

      setState(() {
        _currentStatus = 'Batch signing completed successfully!';
        _progress = 1.0;
      });

      // Show success dialog
      _showSuccessDialog();

    } catch (e) {
      setState(() {
        _currentStatus = 'Error: $e';
        _isProcessing = false;
      });
      
      _showErrorDialog(e.toString());
    }
  }

  Future<void> _processDocument(BatchDocument document) async {
    try {
      // Create digital signature
      final signature = await SimpleDigitalSignatureService.createSignature(
        signerName: _signerName.isNotEmpty ? _signerName : 'Unknown',
        signerEmail: _signerEmail.isNotEmpty ? _signerEmail : 'unknown@example.com',
        documentId: document.id,
        signatureImageData: Uint8List.fromList(_selectedSignature!.dataUrl.codeUnits),
        metadata: {
          'batchSigning': true,
          'originalDocument': document.name,
        },
      );

      // Create PDF with signature
      final pdfBytes = await PdfService.createPdfFromImages(
        imageDataList: [document.data], // In real app, convert PDF to images
        signatures: [
          {
            'imageData': _selectedSignature!.dataUrl.codeUnits,
            'x': 100.0,
            'y': 200.0,
            'width': 200.0,
            'height': 50.0,
            'pageIndex': 0,
          }
        ],
        metadata: PdfMetadata(
          title: document.name,
          author: _signerName.isNotEmpty ? _signerName : 'Unknown',
        ),
      );

      // Save signed document
      // In real app, save to file system or cloud storage
      
    } catch (e) {
      print('Error processing document ${document.name}: $e');
      rethrow;
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 8),
            Text('Success'),
          ],
        ),
        content: Text(
          'Successfully signed ${_selectedDocuments.length} documents.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _isProcessing = false;
                _selectedDocuments.clear();
              });
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String error) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.error, color: Colors.red),
            SizedBox(width: 8),
            Text('Error'),
          ],
        ),
        content: Text(error),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _isProcessing = false;
              });
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class BatchDocument {
  final String id;
  final String name;
  final int size;
  final int pageCount;
  final DateTime? lastModified;
  final Uint8List data;

  BatchDocument({
    required this.id,
    required this.name,
    required this.size,
    required this.pageCount,
    this.lastModified,
    required this.data,
  });
}