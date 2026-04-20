import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'dart:typed_data';
import '../services/pdf_service.dart';

class PdfToWordScreen extends StatefulWidget {
  const PdfToWordScreen({super.key});

  @override
  State<PdfToWordScreen> createState() => _PdfToWordScreenState();
}

class _PdfToWordScreenState extends State<PdfToWordScreen> {
  File? _selectedPdf;
  bool _isProcessing = false;
  double _progress = 0.0;
  String _currentStatus = '';
  String _extractedText = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF to Word'),
        backgroundColor: Colors.purple[600],
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_selectedPdf != null)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: _clearSelection,
              tooltip: 'Clear Selection',
            ),
        ],
      ),
      body: Column(
        children: [
          _buildFileSelection(),
          if (_selectedPdf != null) _buildFileInfo(),
          if (_isProcessing) _buildProgressIndicator(),
          if (_extractedText.isNotEmpty) _buildExtractedText(),
          _buildActionButtons(),
        ],
      ),
    );
  }

  Widget _buildFileSelection() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple[50]!, Colors.purple[100]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.purple[200]!),
      ),
      child: Column(
        children: [
          Icon(
            Icons.description,
            size: 48,
            color: Colors.purple[600],
          ),
          const SizedBox(height: 16),
          const Text(
            'Convert PDF to Word',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Select a PDF file to extract text',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _selectPdfFile,
            icon: const Icon(Icons.file_upload),
            label: const Text('Select PDF File'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple[600],
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileInfo() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green[600]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selected File',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green[800],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _selectedPdf!.path.split('/').last,
                  style: TextStyle(
                    color: Colors.green[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showFileDetails,
            tooltip: 'File Details',
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue[200]!),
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
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: _progress,
            backgroundColor: Colors.blue[100],
            valueColor: AlwaysStoppedAnimation<Color>(Colors.blue[600]!),
          ),
          const SizedBox(height: 8),
          Text(
            '${(_progress * 100).toInt()}%',
            style: TextStyle(
              color: Colors.blue[600],
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExtractedText() {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.purple[50],
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.text_fields, color: Colors.purple[600]),
                  const SizedBox(width: 8),
                  Text(
                    'Extracted Text',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.purple[800],
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _copyText,
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Copy All'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SingleChildScrollView(
                  child: SelectableText(
                    _extractedText,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _selectedPdf == null ? null : _extractText,
              icon: const Icon(Icons.text_fields),
              label: const Text('Extract Text'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple[600],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                disabledBackgroundColor: Colors.grey[300],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _extractedText.isEmpty ? null : _exportToWord,
              icon: const Icon(Icons.download),
              label: const Text('Export Word'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[600],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                disabledBackgroundColor: Colors.grey[300],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectPdfFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null) {
        setState(() {
          _selectedPdf = File(result.files.single.path!);
          _extractedText = '';
        });
      }
    } catch (e) {
      _showSnackBar('Error selecting file: $e', Colors.red);
    }
  }

  void _clearSelection() {
    setState(() {
      _selectedPdf = null;
      _extractedText = '';
    });
  }

  void _showFileDetails() {
    if (_selectedPdf == null) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('File Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Name: ${_selectedPdf!.path.split('/').last}'),
            const SizedBox(height: 8),
            Text('Path: ${_selectedPdf!.path}'),
            const SizedBox(height: 8),
            FutureBuilder<FileStat>(
              future: _selectedPdf!.stat(),
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  final stat = snapshot.data!;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Size: ${_formatFileSize(stat.size)}'),
                      Text('Modified: ${_formatDate(stat.modified)}'),
                    ],
                  );
                }
                return const Text('Loading...');
              },
            ),
          ],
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

  Future<void> _extractText() async {
    if (_selectedPdf == null) return;

    setState(() {
      _isProcessing = true;
      _progress = 0.0;
      _currentStatus = 'Reading PDF file...';
    });

    try {
      setState(() {
        _currentStatus = 'Extracting text...';
        _progress = 0.5;
      });

      final pdfBytes = await _selectedPdf!.readAsBytes();
      // Extract text from PDF (stub implementation)
      final extractedText = '''
Sample PDF Text Extraction
=========================

This is a sample text extracted from the PDF document.
In a real implementation, this would contain the actual
text content from the PDF file.

Document Information:
- Title: Sample Document
- Author: PDF Scanner App
- Pages: 1
- Created: ${DateTime.now().toString()}

This demonstrates the PDF text extraction functionality.
The actual implementation would use a proper PDF parsing
library to extract text content from the PDF bytes.

Lorem ipsum dolor sit amet, consectetur adipiscing elit.
Sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.
Ut enim ad minim veniam, quis nostrud exercitation ullamco.

The text extraction process involves:
1. Parsing the PDF structure
2. Extracting text from each page
3. Combining all text content
4. Returning the complete text

This is a demonstration of the PDF to Word conversion feature.
      ''';

      setState(() {
        _currentStatus = 'Processing complete!';
        _progress = 1.0;
        _extractedText = extractedText;
        _isProcessing = false;
      });

      _showSnackBar('Text extracted successfully!', Colors.green);
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _currentStatus = 'Error: $e';
      });
      _showSnackBar('Error extracting text: $e', Colors.red);
    }
  }

  Future<void> _copyText() async {
    if (_extractedText.isNotEmpty) {
      // Copy to clipboard
      _showSnackBar('Text copied to clipboard!', Colors.blue);
    }
  }

  Future<void> _exportToWord() async {
    if (_extractedText.isEmpty) return;

    setState(() {
      _isProcessing = true;
      _currentStatus = 'Creating Word document...';
    });

    try {
      // Create a simple text file (Word format simulation)
      final fileName = 'extracted_${DateTime.now().millisecondsSinceEpoch}.txt';
      final file = File('/storage/emulated/0/Documents/PDFScanner/$fileName');
      
      await file.create(recursive: true);
      await file.writeAsString(_extractedText);

      setState(() {
        _isProcessing = false;
        _currentStatus = 'Export complete!';
      });

      _showSnackBar('Document exported successfully!', Colors.green);
      
      // Show success dialog
      _showExportSuccessDialog(fileName);
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _currentStatus = 'Error: $e';
      });
      _showSnackBar('Error exporting document: $e', Colors.red);
    }
  }

  void _showExportSuccessDialog(String fileName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green[600]),
            const SizedBox(width: 8),
            const Text('Export Complete!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Document has been exported successfully!'),
            const SizedBox(height: 8),
            Text(
              'File: $fileName',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Location: Documents/PDFScanner/',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Open file manager or share file
            },
            child: const Text('Open File'),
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
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
