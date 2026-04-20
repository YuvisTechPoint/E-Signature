import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'dart:io';
import 'dart:typed_data';
import '../services/pdf_service.dart';
import '../services/image_processing_service.dart';

class ImageToPdfScreen extends StatefulWidget {
  const ImageToPdfScreen({super.key});

  @override
  State<ImageToPdfScreen> createState() => _ImageToPdfScreenState();
}

class _ImageToPdfScreenState extends State<ImageToPdfScreen> {
  final List<File> _selectedImages = [];
  final ImagePicker _picker = ImagePicker();
  bool _isProcessing = false;
  double _progress = 0.0;
  String _currentStatus = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Image to PDF'),
        backgroundColor: Colors.green[600],
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_selectedImages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_all),
              onPressed: _clearAllImages,
              tooltip: 'Clear All',
            ),
        ],
      ),
      body: Column(
        children: [
          _buildImageSelection(),
          if (_selectedImages.isNotEmpty) _buildImageList(),
          if (_isProcessing) _buildProgressIndicator(),
          _buildActionButtons(),
        ],
      ),
    );
  }

  Widget _buildImageSelection() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.green[50]!, Colors.green[100]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.green[200]!),
      ),
      child: Column(
        children: [
          Icon(
            Icons.image,
            size: 48,
            color: Colors.green[600],
          ),
          const SizedBox(height: 16),
          const Text(
            'Convert Images to PDF',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Select images from gallery or camera',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _pickImagesFromGallery,
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[600],
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _pickImageFromCamera,
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Camera'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue[600],
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImageList() {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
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
                color: Colors.green[50],
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.image, color: Colors.green[600]),
                  const SizedBox(width: 8),
                  Text(
                    'Selected Images (${_selectedImages.length})',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green[800],
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _reorderImages,
                    child: const Text('Reorder'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: _selectedImages.length,
                itemBuilder: (context, index) {
                  return _buildImageItem(index);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageItem(int index) {
    final image = _selectedImages[index];
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.file(
            image,
            width: 60,
            height: 60,
            fit: BoxFit.cover,
          ),
        ),
        title: Text(
          'Image ${index + 1}',
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Text(
          '${image.path.split('/').last}',
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (index > 0)
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_up),
                onPressed: () => _moveImageUp(index),
                tooltip: 'Move Up',
              ),
            if (index < _selectedImages.length - 1)
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_down),
                onPressed: () => _moveImageDown(index),
                tooltip: 'Move Down',
              ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _removeImage(index),
              tooltip: 'Remove',
            ),
          ],
        ),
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

  Widget _buildActionButtons() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _selectedImages.isEmpty ? null : _convertToPdf,
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('Convert to PDF'),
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

  Future<void> _pickImagesFromGallery() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage();
      setState(() {
        _selectedImages.addAll(images.map((xFile) => File(xFile.path)));
      });
    } catch (e) {
      _showSnackBar('Error picking images: $e', Colors.red);
    }
  }

  Future<void> _pickImageFromCamera() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.camera);
      if (image != null) {
        setState(() {
          _selectedImages.add(File(image.path));
        });
      }
    } catch (e) {
      _showSnackBar('Error taking photo: $e', Colors.red);
    }
  }

  void _clearAllImages() {
    setState(() {
      _selectedImages.clear();
    });
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  void _moveImageUp(int index) {
    if (index > 0) {
      setState(() {
        final image = _selectedImages.removeAt(index);
        _selectedImages.insert(index - 1, image);
      });
    }
  }

  void _moveImageDown(int index) {
    if (index < _selectedImages.length - 1) {
      setState(() {
        final image = _selectedImages.removeAt(index);
        _selectedImages.insert(index + 1, image);
      });
    }
  }

  void _reorderImages() {
    // Show reorder dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reorder Images'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: ReorderableListView.builder(
            itemCount: _selectedImages.length,
            onReorder: (oldIndex, newIndex) {
              setState(() {
                if (oldIndex < newIndex) {
                  newIndex -= 1;
                }
                final image = _selectedImages.removeAt(oldIndex);
                _selectedImages.insert(newIndex, image);
              });
            },
            itemBuilder: (context, index) {
              return ListTile(
                key: ValueKey(index),
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Image.file(
                    _selectedImages[index],
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                  ),
                ),
                title: Text('Image ${index + 1}'),
                trailing: const Icon(Icons.drag_handle),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _convertToPdf() async {
    if (_selectedImages.isEmpty) return;

    setState(() {
      _isProcessing = true;
      _progress = 0.0;
      _currentStatus = 'Preparing images...';
    });

    try {
      final pdf = pw.Document();
      
      for (int i = 0; i < _selectedImages.length; i++) {
        setState(() {
          _currentStatus = 'Processing image ${i + 1} of ${_selectedImages.length}...';
          _progress = (i + 1) / _selectedImages.length;
        });

        final imageFile = _selectedImages[i];
        final imageBytes = await imageFile.readAsBytes();
        
        // Process image if needed
        final processedBytes = await ImageProcessingService.enhanceImage(imageBytes);
        
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            build: (pw.Context context) {
              return pw.Center(
                child: pw.Image(
                  pw.MemoryImage(processedBytes),
                  fit: pw.BoxFit.contain,
                ),
              );
            },
          ),
        );
      }

      setState(() {
        _currentStatus = 'Saving PDF...';
      });

      // Save PDF
      final pdfBytes = await pdf.save();
      final fileName = 'converted_${DateTime.now().millisecondsSinceEpoch}.pdf';
      
      // Save PDF using the existing PDF service
      final directory = Directory('/storage/emulated/0/Documents/PDFScanner');
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(pdfBytes);
      
      setState(() {
        _isProcessing = false;
        _currentStatus = 'PDF created successfully!';
      });

      _showSnackBar('PDF saved successfully!', Colors.green);
      
      // Show success dialog
      _showSuccessDialog(fileName);
      
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _currentStatus = 'Error: $e';
      });
      _showSnackBar('Error converting to PDF: $e', Colors.red);
    }
  }

  void _showSuccessDialog(String fileName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green[600]),
            const SizedBox(width: 8),
            const Text('Success!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('PDF has been created successfully!'),
            const SizedBox(height: 8),
            Text(
              'File: $fileName',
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
              // Navigate to document list or open PDF
            },
            child: const Text('View PDF'),
          ),
        ],
      ),
    );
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
