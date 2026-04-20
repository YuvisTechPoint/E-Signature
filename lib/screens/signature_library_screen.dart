import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:signature/signature.dart' as sig;
import '../models/signature.dart';
import '../services/signature_service.dart';

class SignatureLibraryScreen extends StatefulWidget {
  const SignatureLibraryScreen({super.key});

  @override
  State<SignatureLibraryScreen> createState() => _SignatureLibraryScreenState();
}

class _SignatureLibraryScreenState extends State<SignatureLibraryScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  SignatureLibrary? _signatureLibrary;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadSignatureLibrary();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadSignatureLibrary() async {
    setState(() => _isLoading = true);
    try {
      final library = await SignatureService.getSignatureLibrary();
      setState(() {
        _signatureLibrary = library;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading signatures: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Signatures'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Personal', icon: Icon(Icons.person)),
            Tab(text: 'Business', icon: Icon(Icons.business)),
            Tab(text: 'Initials', icon: Icon(Icons.text_fields)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            onPressed: _showAISignatureDialog,
            tooltip: 'AI Signature Suggestions',
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showCreateSignatureDialog,
            tooltip: 'Create New Signature',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildSignatureList(SignatureType.personal),
                _buildSignatureList(SignatureType.business),
                _buildSignatureList(SignatureType.initials),
              ],
            ),
    );
  }

  Widget _buildSignatureList(SignatureType type) {
    final signatures = _signatureLibrary?.getByType(type) ?? [];
    
    if (signatures.isEmpty) {
      return _buildEmptyState(type);
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.2,
      ),
      itemCount: signatures.length,
      itemBuilder: (context, index) {
        final signature = signatures[index];
        return _buildSignatureCard(signature);
      },
    );
  }

  Widget _buildEmptyState(SignatureType type) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _getTypeIcon(type),
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No ${type.name} signatures yet',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap + to create your first ${type.name} signature',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showCreateSignatureDialog,
            icon: const Icon(Icons.add),
            label: Text('Create ${type.name} Signature'),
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

  Widget _buildSignatureCard(Signature signature) {
    final isDefault = _signatureLibrary?.defaultSignatureId == signature.id;
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isDefault 
            ? const BorderSide(color: Colors.blue, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: () => _showSignaturePreview(signature),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Signature preview
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      signature.dataUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Icon(Icons.broken_image, size: 32),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              
              // Signature name
              Text(
                signature.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              
              // Default badge
              if (isDefault)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'DEFAULT',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              
              // Last used
              Text(
                'Last used: ${_formatDate(signature.lastUsed)}',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCreateSignatureDialog() {
    showDialog(
      context: context,
      builder: (context) => CreateSignatureDialog(
        onSignatureCreated: () {
          _loadSignatureLibrary();
        },
      ),
    );
  }

  void _showAISignatureDialog() {
    showDialog(
      context: context,
      builder: (context) => AISignatureDialog(
        onSignatureCreated: () {
          _loadSignatureLibrary();
        },
      ),
    );
  }

  void _showSignaturePreview(Signature signature) {
    showDialog(
      context: context,
      builder: (context) => SignaturePreviewDialog(
        signature: signature,
        onSetDefault: () async {
          await SignatureService.setDefaultSignature(signature.id);
          _loadSignatureLibrary();
        },
        onDelete: () async {
          await SignatureService.deleteSignature(signature.id);
          _loadSignatureLibrary();
        },
      ),
    );
  }

  IconData _getTypeIcon(SignatureType type) {
    switch (type) {
      case SignatureType.personal:
        return Icons.person;
      case SignatureType.business:
        return Icons.business;
      case SignatureType.initials:
        return Icons.text_fields;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}

class CreateSignatureDialog extends StatefulWidget {
  final VoidCallback onSignatureCreated;

  const CreateSignatureDialog({
    super.key,
    required this.onSignatureCreated,
  });

  @override
  State<CreateSignatureDialog> createState() => _CreateSignatureDialogState();
}

class _CreateSignatureDialogState extends State<CreateSignatureDialog> {
  final sig.SignatureController _signatureController = sig.SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.blue,
    exportBackgroundColor: Colors.transparent,
  );
  
  final _nameController = TextEditingController();
  SignatureType _selectedType = SignatureType.personal;
  bool _isSaving = false;

  @override
  void dispose() {
    _signatureController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Create Signature',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(),
            
            // Signature type selector
            Row(
              children: SignatureType.values.map((type) {
                return Expanded(
                  child: RadioListTile<SignatureType>(
                    title: Text(type.name.toUpperCase()),
                    value: type,
                    groupValue: _selectedType,
                    onChanged: (value) {
                      setState(() {
                        _selectedType = value!;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
            
            // Name input
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Signature Name',
                border: OutlineInputBorder(),
                hintText: 'e.g., John Doe - Personal',
              ),
            ),
            const SizedBox(height: 16),
            
            // Signature pad
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.blue, width: 2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: sig.Signature(
                  controller: _signatureController,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isSaving ? null : _clearSignature,
                    icon: const Icon(Icons.clear),
                    label: const Text('Clear'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveSignature,
                    icon: _isSaving 
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: Text(_isSaving ? 'Saving...' : 'Save'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _clearSignature() {
    _signatureController.clear();
  }

  Future<void> _saveSignature() async {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a signature name')),
      );
      return;
    }

    if (_signatureController.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please draw a signature')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final signatureBytes = await _signatureController.toPngBytes();
      if (signatureBytes == null) {
        throw Exception('Failed to capture signature');
      }

      await SignatureService.createSignatureFromCanvas(
        name: _nameController.text,
        type: _selectedType,
        imageData: signatureBytes,
      );

      widget.onSignatureCreated();
      Navigator.pop(context);
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signature saved successfully!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving signature: $e')),
      );
    } finally {
      setState(() => _isSaving = false);
    }
  }
}

class SignaturePreviewDialog extends StatelessWidget {
  final Signature signature;
  final VoidCallback onSetDefault;
  final VoidCallback onDelete;

  const SignaturePreviewDialog({
    super.key,
    required this.signature,
    required this.onSetDefault,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.8,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  signature.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(),
            
            // Signature preview
            Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  signature.dataUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Icon(Icons.broken_image, size: 64),
                    );
                  },
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onSetDefault();
                    },
                    icon: const Icon(Icons.star),
                    label: const Text('Set as Default'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onDelete();
                    },
                    icon: const Icon(Icons.delete),
                    label: const Text('Delete'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AISignatureDialog extends StatefulWidget {
  final VoidCallback onSignatureCreated;

  const AISignatureDialog({
    super.key,
    required this.onSignatureCreated,
  });

  @override
  State<AISignatureDialog> createState() => _AISignatureDialogState();
}

class _AISignatureDialogState extends State<AISignatureDialog> {
  final _nameController = TextEditingController();
  SignatureType _selectedType = SignatureType.personal;
  bool _isGenerating = false;
  List<String> _suggestedSignatures = [];

  @override
  void initState() {
    super.initState();
    _generateSuggestions();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _generateSuggestions() async {
    setState(() => _isGenerating = true);
    
    try {
      // Simulate AI signature generation
      await Future.delayed(const Duration(seconds: 2));
      
      setState(() {
        _suggestedSignatures = [
          'data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iMjAwIiBoZWlnaHQ9IjEwMCIgeG1sbnM9Imh0dHA6Ly93d3cudzMub3JnLzIwMDAvc3ZnIj48dGV4dCB4PSIxMCIgeT0iNTAiIGZvbnQtZmFtaWx5PSJBcmlhbCIgZm9udC1zaXplPSIyNCIgZmlsbD0iIzAwMCI+Sm9obiBEb2U8L3RleHQ+PC9zdmc+',
          'data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iMjAwIiBoZWlnaHQ9IjEwMCIgeG1sbnM9Imh0dHA6Ly93d3cudzMub3JnLzIwMDAvc3ZnIj48dGV4dCB4PSIxMCIgeT0iNTAiIGZvbnQtZmFtaWx5PSJzY3JpcHQiIGZvbnQtc2l6ZT0iMzAiIGZpbGw9IiMwMDAiPkpvaG4gRC48L3RleHQ+PC9zdmc+',
          'data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iMjAwIiBoZWlnaHQ9IjEwMCIgeG1sbnM9Imh0dHA6Ly93d3cudzMub3JnLzIwMDAvc3ZnIj48dGV4dCB4PSIxMCIgeT0iNTAiIGZvbnQtZmFtaWx5PSJjdXJzaXZlIiBmb250LXNpemU9IjI4IiBmaWxsPSIjMDAwIj5Kb2huIERvZTwvdGV4dD48L3N2Zz4=',
        ];
        _isGenerating = false;
      });
    } catch (e) {
      setState(() => _isGenerating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error generating suggestions: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'AI Signature Suggestions',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(),
            
            // Signature type selector
            Row(
              children: SignatureType.values.map((type) {
                return Expanded(
                  child: RadioListTile<SignatureType>(
                    title: Text(type.name.toUpperCase()),
                    value: type,
                    groupValue: _selectedType,
                    onChanged: (value) {
                      setState(() {
                        _selectedType = value!;
                      });
                      _generateSuggestions();
                    },
                  ),
                );
              }).toList(),
            ),
            
            // Name input
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Signature Name',
                border: OutlineInputBorder(),
                hintText: 'e.g., John Doe - Personal',
              ),
            ),
            const SizedBox(height: 16),
            
            // AI suggestions
            Expanded(
              child: _isGenerating
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Generating AI suggestions...'),
                        ],
                      ),
                    )
                  : GridView.builder(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 2,
                      ),
                      itemCount: _suggestedSignatures.length,
                      itemBuilder: (context, index) {
                        return _buildSuggestionCard(_suggestedSignatures[index], index);
                      },
                    ),
            ),
            
            const SizedBox(height: 16),
            
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isGenerating ? null : _generateSuggestions,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Generate More'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isGenerating ? null : _showCreateManualDialog,
                    icon: const Icon(Icons.edit),
                    label: const Text('Create Manually'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionCard(String signatureData, int index) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: () => _selectSignature(signatureData),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Image.network(
                      signatureData,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Icon(Icons.broken_image, size: 24),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Style ${index + 1}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _selectSignature(String signatureData) async {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a signature name')),
      );
      return;
    }

    try {
      // Convert data URL to bytes
      final base64String = signatureData.split(',')[1];
      final bytes = base64Decode(base64String);
      
      await SignatureService.createSignatureFromCanvas(
        name: _nameController.text,
        type: _selectedType,
        imageData: bytes,
      );

      widget.onSignatureCreated();
      Navigator.pop(context);
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AI signature saved successfully!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving signature: $e')),
      );
    }
  }

  void _showCreateManualDialog() {
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (context) => CreateSignatureDialog(
        onSignatureCreated: widget.onSignatureCreated,
      ),
    );
  }
}
