import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/document_provider.dart';
import '../services/image_processing_service.dart';
import 'scan_complete_screen.dart';

class ImagePreviewScreen extends StatefulWidget {
  final String imagePath;

  const ImagePreviewScreen({super.key, required this.imagePath});

  @override
  State<ImagePreviewScreen> createState() => _ImagePreviewScreenState();
}

class _ImagePreviewScreenState extends State<ImagePreviewScreen> {
  late String _currentImagePath;
  ImageFilter _selectedFilter = ImageFilter.none;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _currentImagePath = widget.imagePath;
  }

  Future<void> _applyFilter(ImageFilter filter) async {
    setState(() {
      _isProcessing = true;
      _selectedFilter = filter;
    });

    try {
      final processedPath = await ImageProcessingService.applyFilter(widget.imagePath, filter);
      setState(() {
        _currentImagePath = processedPath;
        _isProcessing = false;
      });
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error applying filter: $e')),
        );
      }
    }
  }

  Future<void> _rotateImage() async {
    setState(() {
      _isProcessing = true;
    });

    try {
      final rotatedPath = await ImageProcessingService.rotateImage(_currentImagePath, 90);
      setState(() {
        _currentImagePath = rotatedPath;
        _isProcessing = false;
      });
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  void _saveAndContinue() {
    Provider.of<DocumentProvider>(context, listen: false)
        .addImageToCurrentScan(_currentImagePath);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add more pages?'),
        content: const Text('Do you want to scan another page?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close preview
              Navigator.pop(context); // Close camera
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ScanCompleteScreen(),
                ),
              );
            },
            child: const Text('Done'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close preview - back to camera
            },
            child: const Text('Add More'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Preview & Edit'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _isProcessing ? null : _saveAndContinue,
          ),
        ],
      ),
      body: Column(
        children: [
          // Image preview
          Expanded(
            child: Center(
              child: _isProcessing
                  ? const CircularProgressIndicator()
                  : _buildImageWidget(_currentImagePath),
            ),
          ),
          
          // Filter options
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            color: Colors.grey[900],
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterOption('Original', ImageFilter.none),
                  _buildFilterOption('Grayscale', ImageFilter.grayscale),
                  _buildFilterOption('B&W', ImageFilter.blackAndWhite),
                ],
              ),
            ),
          ),
          
          // Action buttons
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.grey[850],
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildActionButton(Icons.rotate_right, 'Rotate', _rotateImage),
                _buildActionButton(
                  Icons.auto_awesome,
                  'Enhance',
                  () async {
                    setState(() => _isProcessing = true);
                    final enhanced = await ImageProcessingService.enhanceImageFromPath(_currentImagePath);
                    setState(() {
                      _currentImagePath = enhanced;
                      _isProcessing = false;
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterOption(String label, ImageFilter filter) {
    final isSelected = _selectedFilter == filter;
    return GestureDetector(
      onTap: () => _applyFilter(filter),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue : Colors.grey[800],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, VoidCallback onPressed) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(icon, color: Colors.white, size: 30),
          onPressed: _isProcessing ? null : onPressed,
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      ],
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
            child: Text('Error loading image', style: TextStyle(color: Colors.white)),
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
            child: Text('Error loading image', style: TextStyle(color: Colors.white)),
          );
        },
      );
    }
  }
}
