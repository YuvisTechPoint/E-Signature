import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:signature/signature.dart';
import 'package:image/image.dart' as img;
import 'package:provider/provider.dart';
import '../models/scanned_document.dart';
import '../providers/document_provider.dart';

class SignatureScreen extends StatefulWidget {
  final ScannedDocument document;

  const SignatureScreen({super.key, required this.document});

  @override
  State<SignatureScreen> createState() => _SignatureScreenState();
}

class _SignatureScreenState extends State<SignatureScreen> {
  final SignatureController _signatureController = SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.blue,
    exportBackgroundColor: Colors.transparent,
  );

  bool _isSaving = false;
  int _currentPageIndex = 0;

  @override
  void dispose() {
    _signatureController.dispose();
    super.dispose();
  }

  Future<void> _saveSignature() async {
    if (_signatureController.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a signature')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      // Get signature image
      final signatureBytes = await _signatureController.toPngBytes();
      if (signatureBytes == null) {
        throw Exception('Failed to capture signature');
      }

      // Load the current page image
      final pageBytes = await _getBytesFromPath(widget.document.imagePaths[_currentPageIndex]);
      img.Image? pageImage = img.decodeImage(pageBytes);

      if (pageImage == null) {
        throw Exception('Failed to load page image');
      }

      // Decode signature image
      img.Image? signatureImage = img.decodeImage(signatureBytes);
      if (signatureImage == null) {
        throw Exception('Failed to decode signature');
      }

      // Resize signature (make it smaller)
      signatureImage = img.copyResize(
        signatureImage,
        width: (pageImage.width * 0.3).toInt(),
      );

      // Composite signature onto page (bottom right)
      final x = pageImage.width - signatureImage.width - 20;
      final y = pageImage.height - signatureImage.height - 20;

      img.compositeImage(pageImage, signatureImage, dstX: x, dstY: y);

      // Save the modified image
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final processedBytes = img.encodeJpg(pageImage, quality: 95);
      
      // For web, return as data URL
      final base64 = _bytesToBase64(processedBytes);
      final signedImagePath = 'data:image/jpeg;base64,$base64';

      // Update the document with signed image
      widget.document.imagePaths[_currentPageIndex] = signedImagePath;

      // Update the document in the provider
      final documentProvider = Provider.of<DocumentProvider>(context, listen: false);
      documentProvider.updateDocument(widget.document);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Signature added successfully')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding signature: $e')),
        );
      }
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }

  Future<Uint8List> _getBytesFromPath(String path) async {
    if (path.startsWith('data:')) {
      // Handle data URL
      final base64 = path.split(',')[1];
      final bytes = base64Decode(base64);
      return Uint8List.fromList(bytes);
    } else {
      // Handle file path (for mobile)
      throw UnimplementedError('File path handling not implemented for mobile in web context');
    }
  }

  String _bytesToBase64(List<int> bytes) {
    return base64Encode(bytes);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Signature'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              _signatureController.clear();
            },
            tooltip: 'Clear',
          ),
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _isSaving ? null : _saveSignature,
            tooltip: 'Save',
          ),
        ],
      ),
      body: _isSaving
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Page selector
                if (widget.document.imagePaths.length > 1)
                  Container(
                    padding: const EdgeInsets.all(12),
                    color: Colors.grey[200],
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Page: '),
                        DropdownButton<int>(
                          value: _currentPageIndex,
                          items: List.generate(
                            widget.document.imagePaths.length,
                            (index) => DropdownMenuItem(
                              value: index,
                              child: Text('${index + 1}'),
                            ),
                          ),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _currentPageIndex = value;
                              });
                            }
                          },
                        ),
                        Text(' of ${widget.document.imagePaths.length}'),
                      ],
                    ),
                  ),
                
                // Document preview
                Expanded(
                  flex: 2,
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: _buildImageWidget(widget.document.imagePaths[_currentPageIndex]),
                    ),
                  ),
                ),
                
                // Signature pad
                Expanded(
                  flex: 1,
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.blue, width: 2),
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.white,
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            'Sign here',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Signature(
                            controller: _signatureController,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                
                // Info
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Draw your signature above. It will be added to the bottom right of the page.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildImageWidget(String imagePath) {
    if (imagePath.startsWith('data:')) {
      // Handle data URL for web
      return Image.network(
        imagePath,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return const Center(
            child: Text('Error loading image'),
          );
        },
      );
    } else {
      // Handle file path for mobile
      return Image.asset(
        imagePath,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return const Center(
            child: Text('Error loading image'),
          );
        },
      );
    }
  }
}
