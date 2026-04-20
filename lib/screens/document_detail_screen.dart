import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/scanned_document.dart';
import '../services/share_service.dart';
import 'ocr_screen.dart';
import 'signature_screen.dart';

class DocumentDetailScreen extends StatelessWidget {
  final ScannedDocument document;

  const DocumentDetailScreen({super.key, required this.document});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(document.name),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _showShareSheet(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Image gallery
          Expanded(
            child: PageView.builder(
              itemCount: document.imagePaths.length,
              itemBuilder: (context, index) {
                return Container(
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _buildImageWidget(document.imagePaths[index]),
                  ),
                );
              },
            ),
          ),
          
          // Action buttons
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => OcrScreen(
                                imagePaths: document.imagePaths,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.text_fields),
                        label: const Text('OCR'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => SignatureScreen(
                                document: document,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('Sign'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (document.pdfPath != null)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('PDF saved at: ${document.pdfPath}'),
                            action: SnackBarAction(
                              label: 'Copy',
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: document.pdfPath!),
                                );
                              },
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.picture_as_pdf),
                      label: const Text('View PDF Location'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showShareSheet(BuildContext context) {
    if (document.pdfPath == null || document.pdfPath!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please export/save as PDF before sharing.')),
      );
      return;
    }
    final pdfPath = document.pdfPath!;
    final methods = ShareService.getAvailableShareMethods();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              const Text('Share Document', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              const Divider(),
              ...methods.map((m) => ListTile(
                    leading: Icon(m.icon, color: Colors.blue),
                    title: Text(m.name),
                    onTap: () async {
                      Navigator.pop(ctx);
                      await ShareService.shareDocument(
                        documentPath: pdfPath,
                        documentName: document.name,
                        shareMethod: m.id,
                      );
                    },
                  )),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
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
