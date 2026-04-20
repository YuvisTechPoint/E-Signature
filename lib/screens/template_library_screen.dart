import 'package:flutter/material.dart';
import '../models/document_template.dart';
import '../services/template_service.dart';

class TemplateLibraryScreen extends StatefulWidget {
  const TemplateLibraryScreen({super.key});

  @override
  State<TemplateLibraryScreen> createState() => _TemplateLibraryScreenState();
}

class _TemplateLibraryScreenState extends State<TemplateLibraryScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  List<DocumentTemplate> _templates = [];
  List<DocumentTemplate> _filteredTemplates = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedCategory = 'All';

  final List<String> _categories = [
    'All',
    'Legal',
    'Business',
    'Personal',
    'Medical',
    'Education',
    'Real Estate',
    'Employment',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadTemplates();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadTemplates() async {
    setState(() => _isLoading = true);
    try {
      final templates = await TemplateService.getAllTemplates();
      setState(() {
        _templates = templates;
        _filteredTemplates = templates;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading templates: $e')),
      );
    }
  }

  void _filterTemplates() {
    setState(() {
      _filteredTemplates = _templates.where((template) {
        final matchesSearch = _searchQuery.isEmpty ||
            template.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            template.description.toLowerCase().contains(_searchQuery.toLowerCase());
        
        final matchesCategory = _selectedCategory == 'All' ||
            template.category.toLowerCase() == _selectedCategory.toLowerCase();
        
        return matchesSearch && matchesCategory;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Templates'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Browse Templates', icon: Icon(Icons.grid_view)),
            Tab(text: 'My Templates', icon: Icon(Icons.folder)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: _showSearchDialog,
            tooltip: 'Search Templates',
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showCreateTemplateDialog,
            tooltip: 'Create Template',
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildBrowseTemplatesTab(),
          _buildMyTemplatesTab(),
        ],
      ),
    );
  }

  Widget _buildBrowseTemplatesTab() {
    return Column(
      children: [
        // Category filter
        Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length,
            itemBuilder: (context, index) {
              final category = _categories[index];
              final isSelected = _selectedCategory == category;
              
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: Text(category),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      _selectedCategory = category;
                    });
                    _filterTemplates();
                  },
                  selectedColor: Colors.blue[100],
                  checkmarkColor: Colors.blue[700],
                ),
              );
            },
          ),
        ),
        
        // Templates grid
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _filteredTemplates.isEmpty
                  ? _buildEmptyState()
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.8,
                      ),
                      itemCount: _filteredTemplates.length,
                      itemBuilder: (context, index) {
                        return _buildTemplateCard(_filteredTemplates[index]);
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildMyTemplatesTab() {
    final myTemplates = _templates.where((t) => t.isCustom).toList();
    
    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : myTemplates.isEmpty
            ? _buildEmptyMyTemplatesState()
            : GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.8,
                ),
                itemCount: myTemplates.length,
                itemBuilder: (context, index) {
                  return _buildTemplateCard(myTemplates[index]);
                },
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
            'No templates found',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your search or category filter',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showCreateTemplateDialog,
            icon: const Icon(Icons.add),
            label: const Text('Create Template'),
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

  Widget _buildEmptyMyTemplatesState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.folder_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No custom templates yet',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first custom template',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showCreateTemplateDialog,
            icon: const Icon(Icons.add),
            label: const Text('Create Template'),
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

  Widget _buildTemplateCard(DocumentTemplate template) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _showTemplatePreview(template),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Template preview
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: template.previewImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            template.previewImage!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return _buildTemplateIcon(template);
                            },
                          ),
                        )
                      : _buildTemplateIcon(template),
                ),
              ),
              const SizedBox(height: 8),
              
              // Template name
              Text(
                template.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              
              // Category badge
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _getCategoryColor(template.category.name).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _getCategoryColor(template.category.name).withOpacity(0.3),
                  ),
                ),
                child: Text(
                  template.category.toUpperCase(),
                  style: TextStyle(
                    color: _getCategoryColor(template.category.name),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              
              // Rating and downloads
              Row(
                children: [
                  Icon(
                    Icons.star,
                    size: 14,
                    color: Colors.amber[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    template.rating.toStringAsFixed(1),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.download,
                    size: 14,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${template.downloadCount}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTemplateIcon(DocumentTemplate template) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _getTemplateIcon(template.category.name),
            size: 32,
            color: _getCategoryColor(template.category.name),
          ),
          const SizedBox(height: 8),
          Text(
            template.name,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  IconData _getTemplateIcon(String category) {
    switch (category.toLowerCase()) {
      case 'legal':
        return Icons.gavel;
      case 'business':
        return Icons.business;
      case 'personal':
        return Icons.person;
      case 'medical':
        return Icons.medical_services;
      case 'education':
        return Icons.school;
      case 'real estate':
        return Icons.home;
      case 'employment':
        return Icons.work;
      default:
        return Icons.description;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'legal':
        return Colors.purple;
      case 'business':
        return Colors.blue;
      case 'personal':
        return Colors.green;
      case 'medical':
        return Colors.red;
      case 'education':
        return Colors.orange;
      case 'real estate':
        return Colors.brown;
      case 'employment':
        return Colors.indigo;
      default:
        return Colors.grey;
    }
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Search Templates'),
        content: TextField(
          decoration: const InputDecoration(
            hintText: 'Enter template name or description...',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (value) {
            setState(() {
              _searchQuery = value;
            });
            _filterTemplates();
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _searchQuery = '';
              });
              _filterTemplates();
              Navigator.pop(context);
            },
            child: const Text('Clear'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showCreateTemplateDialog() {
    showDialog(
      context: context,
      builder: (context) => CreateTemplateDialog(
        onTemplateCreated: () {
          _loadTemplates();
        },
      ),
    );
  }

  void _showTemplatePreview(DocumentTemplate template) {
    showDialog(
      context: context,
      builder: (context) => TemplatePreviewDialog(
        template: template,
        onUseTemplate: () {
          Navigator.pop(context);
          _useTemplate(template);
        },
        onEditTemplate: template.isCustom ? () {
          Navigator.pop(context);
          _editTemplate(template);
        } : null,
        onDeleteTemplate: template.isCustom ? () {
          Navigator.pop(context);
          _deleteTemplate(template);
        } : null,
      ),
    );
  }

  void _useTemplate(DocumentTemplate template) {
    // Navigate to template editor or document creation
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Using template: ${template.name}')),
    );
  }

  void _editTemplate(DocumentTemplate template) {
    // Navigate to template editor
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Editing template: ${template.name}')),
    );
  }

  void _deleteTemplate(DocumentTemplate template) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Template'),
        content: Text('Are you sure you want to delete "${template.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await TemplateService.deleteTemplate(template.id);
        _loadTemplates();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Template deleted successfully')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting template: $e')),
        );
      }
    }
  }
}

class CreateTemplateDialog extends StatefulWidget {
  final VoidCallback onTemplateCreated;

  const CreateTemplateDialog({
    super.key,
    required this.onTemplateCreated,
  });

  @override
  State<CreateTemplateDialog> createState() => _CreateTemplateDialogState();
}

class _CreateTemplateDialogState extends State<CreateTemplateDialog> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _contentController = TextEditingController();
  String _selectedCategory = 'Personal';
  bool _isCreating = false;

  final List<String> _categories = [
    'Personal',
    'Business',
    'Legal',
    'Medical',
    'Education',
    'Real Estate',
    'Employment',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Create Template',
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
            
            // Form fields
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Template Name',
                        border: OutlineInputBorder(),
                        hintText: 'e.g., Employment Contract',
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(),
                      ),
                      items: _categories.map((category) {
                        return DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedCategory = value!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    TextField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        border: OutlineInputBorder(),
                        hintText: 'Brief description of the template...',
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                    
                    const Text(
                      'Template Content',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _contentController,
                      maxLines: 12,
                      decoration: InputDecoration(
                        hintText: 'Write your template content here...\nUse {{field_name}} for placeholders.\nExample: "I, {{name}}, agree to the terms."',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isCreating ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isCreating ? null : _createTemplate,
                    child: _isCreating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Create Template'),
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

  Future<void> _createTemplate() async {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a template name')),
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      final template = await TemplateService.createTemplate(
        name: _nameController.text,
        description: _descriptionController.text,
        category: TemplateCategory.values.firstWhere(
          (e) => e.name.toLowerCase() == _selectedCategory.toLowerCase(),
          orElse: () => TemplateCategory.personal,
        ),
        content: _contentController.text.trim().isEmpty
            ? 'Template content'
            : _contentController.text.trim(),
        fields: [], // In real app, define template fields
        signaturePlaceholders: [], // In real app, define signature placeholders
      );
      widget.onTemplateCreated();
      Navigator.pop(context);
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Template created successfully!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creating template: $e')),
      );
    } finally {
      setState(() => _isCreating = false);
    }
  }
}

class TemplatePreviewDialog extends StatelessWidget {
  final DocumentTemplate template;
  final VoidCallback onUseTemplate;
  final VoidCallback? onEditTemplate;
  final VoidCallback? onDeleteTemplate;

  const TemplatePreviewDialog({
    super.key,
    required this.template,
    required this.onUseTemplate,
    this.onEditTemplate,
    this.onDeleteTemplate,
  });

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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        template.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        template.category.name,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(),
            
            // Template preview
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: template.previewImage != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          template.previewImage!,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return _buildTemplatePreview();
                          },
                        ),
                      )
                    : _buildTemplatePreview(),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Template info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Description',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    template.description,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.star, size: 16, color: Colors.amber[600]),
                      const SizedBox(width: 4),
                      Text(
                        '${template.rating.toStringAsFixed(1)} rating',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(width: 16),
                      Icon(Icons.download, size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        '${template.downloadCount} downloads',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Action buttons
            Row(
              children: [
                if (onEditTemplate != null) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onEditTemplate,
                      icon: const Icon(Icons.edit),
                      label: const Text('Edit'),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (onDeleteTemplate != null) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onDeleteTemplate,
                      icon: const Icon(Icons.delete),
                      label: const Text('Delete'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: onUseTemplate,
                    icon: const Icon(Icons.add),
                    label: const Text('Use Template'),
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

  Widget _buildTemplatePreview() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.description,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            template.name,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            template.description,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'legal':
        return Colors.red;
      case 'business':
        return Colors.blue;
      case 'personal':
        return Colors.green;
      case 'real estate':
        return Colors.orange;
      case 'employment':
        return Colors.purple;
      case 'medical':
        return Colors.teal;
      case 'financial':
        return Colors.indigo;
      default:
        return Colors.grey;
    }
  }

  IconData _getTemplateIcon(String category) {
    switch (category.toLowerCase()) {
      case 'legal':
        return Icons.gavel;
      case 'business':
        return Icons.business;
      case 'personal':
        return Icons.person;
      case 'real estate':
        return Icons.home;
      case 'employment':
        return Icons.work;
      case 'medical':
        return Icons.medical_services;
      case 'financial':
        return Icons.account_balance;
      default:
        return Icons.description;
    }
  }
}