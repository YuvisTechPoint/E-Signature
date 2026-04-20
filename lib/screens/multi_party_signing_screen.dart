import 'package:flutter/material.dart';
import '../models/multi_party_document.dart';
import '../services/multi_party_service.dart';

class MultiPartySigningScreen extends StatefulWidget {
  const MultiPartySigningScreen({super.key});

  @override
  State<MultiPartySigningScreen> createState() => _MultiPartySigningScreenState();
}

class _MultiPartySigningScreenState extends State<MultiPartySigningScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  List<MultiPartyDocument> _documents = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadDocuments();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadDocuments() async {
    setState(() => _isLoading = true);
    try {
      final documents = await MultiPartyService.getAllDocuments();
      setState(() {
        _documents = documents;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading documents: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Multi-Party Signing'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'My Documents', icon: Icon(Icons.folder)),
            Tab(text: 'Pending Signatures', icon: Icon(Icons.pending)),
            Tab(text: 'Completed', icon: Icon(Icons.check_circle)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showCreateDocumentDialog,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildMyDocumentsTab(),
                _buildPendingSignaturesTab(),
                _buildCompletedTab(),
              ],
            ),
    );
  }

  Widget _buildMyDocumentsTab() {
    final myDocuments = _documents.where((doc) => 
        doc.status == DocumentStatus.draft || doc.status == DocumentStatus.sent).toList();
    
    if (myDocuments.isEmpty) {
      return _buildEmptyState(
        'No documents yet',
        'Create a new multi-party document to get started',
        Icons.description_outlined,
        () => _showCreateDocumentDialog(),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: myDocuments.length,
      itemBuilder: (context, index) {
        final doc = myDocuments[index];
        return _buildDocumentCard(doc);
      },
    );
  }

  Widget _buildPendingSignaturesTab() {
    final pendingDocs = _documents.where((doc) => 
        doc.status == DocumentStatus.inProgress).toList();
    
    if (pendingDocs.isEmpty) {
      return _buildEmptyState(
        'No pending signatures',
        'All documents are up to date',
        Icons.check_circle_outline,
        null,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: pendingDocs.length,
      itemBuilder: (context, index) {
        final doc = pendingDocs[index];
        return _buildDocumentCard(doc);
      },
    );
  }

  Widget _buildCompletedTab() {
    final completedDocs = _documents.where((doc) => 
        doc.status == DocumentStatus.completed).toList();
    
    if (completedDocs.isEmpty) {
      return _buildEmptyState(
        'No completed documents',
        'Documents will appear here once all parties have signed',
        Icons.done_all,
        null,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: completedDocs.length,
      itemBuilder: (context, index) {
        final doc = completedDocs[index];
        return _buildDocumentCard(doc);
      },
    );
  }

  Widget _buildEmptyState(String title, String subtitle, IconData icon, VoidCallback? onTap) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
          if (onTap != null) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onTap,
              icon: const Icon(Icons.add),
              label: const Text('Create Document'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDocumentCard(MultiPartyDocument doc) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => _showDocumentDetail(doc),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _getStatusColor(doc.status).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _getStatusIcon(doc.status),
                      color: _getStatusColor(doc.status),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doc.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Owner: ${doc.ownerName}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildStatusChip(doc.status),
                ],
              ),
              
              const SizedBox(height: 12),
              
              // Progress
              if (doc.status != DocumentStatus.draft) ...[
                Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value: doc.progressPercentage,
                        backgroundColor: Colors.grey[200],
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _getStatusColor(doc.status),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${(doc.progressPercentage * 100).toInt()}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              
              // Signers
              _buildSignersList(doc.signers),
              
              const SizedBox(height: 12),
              
              // Footer
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Created: ${_formatDate(doc.createdAt)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                  if (doc.expiresAt != null)
                    Text(
                      'Expires: ${_formatDate(doc.expiresAt!)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange[600],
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

  Widget _buildStatusChip(DocumentStatus status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _getStatusColor(status).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.name.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: _getStatusColor(status),
        ),
      ),
    );
  }

  Widget _buildSignersList(List<Signer> signers) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Signers (${signers.length})',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: signers.take(3).map((signer) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _getSignerStatusColor(signer.status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _getSignerStatusColor(signer.status).withOpacity(0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _getSignerStatusIcon(signer.status),
                    size: 12,
                    color: _getSignerStatusColor(signer.status),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    signer.name,
                    style: TextStyle(
                      fontSize: 10,
                      color: _getSignerStatusColor(signer.status),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
        if (signers.length > 3)
          Text(
            '+${signers.length - 3} more',
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[600],
            ),
          ),
      ],
    );
  }

  void _showCreateDocumentDialog() {
    showDialog(
      context: context,
      builder: (context) => CreateDocumentDialog(
        onDocumentCreated: () {
          _loadDocuments();
        },
      ),
    );
  }

  void _showDocumentDetail(MultiPartyDocument doc) {
    showDialog(
      context: context,
      builder: (context) => DocumentDetailDialog(
        document: doc,
        onDocumentUpdated: () {
          _loadDocuments();
        },
      ),
    );
  }

  Color _getStatusColor(DocumentStatus status) {
    switch (status) {
      case DocumentStatus.draft:
        return Colors.grey;
      case DocumentStatus.sent:
        return Colors.blue;
      case DocumentStatus.inProgress:
        return Colors.orange;
      case DocumentStatus.completed:
        return Colors.green;
      case DocumentStatus.expired:
        return Colors.red;
      case DocumentStatus.rejected:
        return Colors.red;
    }
  }

  IconData _getStatusIcon(DocumentStatus status) {
    switch (status) {
      case DocumentStatus.draft:
        return Icons.edit;
      case DocumentStatus.sent:
        return Icons.send;
      case DocumentStatus.inProgress:
        return Icons.hourglass_empty;
      case DocumentStatus.completed:
        return Icons.check_circle;
      case DocumentStatus.expired:
        return Icons.schedule;
      case DocumentStatus.rejected:
        return Icons.cancel;
    }
  }

  Color _getSignerStatusColor(SigningStatus status) {
    switch (status) {
      case SigningStatus.pending:
        return Colors.grey;
      case SigningStatus.inProgress:
        return Colors.orange;
      case SigningStatus.completed:
        return Colors.green;
      case SigningStatus.rejected:
        return Colors.red;
    }
  }

  IconData _getSignerStatusIcon(SigningStatus status) {
    switch (status) {
      case SigningStatus.pending:
        return Icons.schedule;
      case SigningStatus.inProgress:
        return Icons.hourglass_empty;
      case SigningStatus.completed:
        return Icons.check_circle;
      case SigningStatus.rejected:
        return Icons.cancel;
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

class CreateDocumentDialog extends StatefulWidget {
  final VoidCallback onDocumentCreated;

  const CreateDocumentDialog({
    super.key,
    required this.onDocumentCreated,
  });

  @override
  State<CreateDocumentDialog> createState() => _CreateDocumentDialogState();
}

class _CreateDocumentDialogState extends State<CreateDocumentDialog> {
  final _nameController = TextEditingController();
  final _messageController = TextEditingController();
  final List<Signer> _signers = [];
  DateTime? _expiryDate;
  bool _isCreating = false;

  @override
  void dispose() {
    _nameController.dispose();
    _messageController.dispose();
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
                  'Create Multi-Party Document',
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
            
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Document name
                    TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Document Name',
                        border: OutlineInputBorder(),
                        hintText: 'e.g., Contract Agreement',
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Message
                    TextField(
                      controller: _messageController,
                      decoration: const InputDecoration(
                        labelText: 'Message to Signers',
                        border: OutlineInputBorder(),
                        hintText: 'Optional message for signers',
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                    
                    // Expiry date
                    ListTile(
                      title: const Text('Expiry Date (Optional)'),
                      subtitle: Text(_expiryDate != null 
                          ? '${_expiryDate!.day}/${_expiryDate!.month}/${_expiryDate!.year}'
                          : 'No expiry date set'),
                      trailing: IconButton(
                        icon: const Icon(Icons.calendar_today),
                        onPressed: _selectExpiryDate,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Signers section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Signers',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: _addSigner,
                          icon: const Icon(Icons.add),
                          label: const Text('Add Signer'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    
                    // Signers list
                    if (_signers.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey[300]!),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Center(
                          child: Text(
                            'No signers added yet',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      )
                    else
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _signers.length,
                        itemBuilder: (context, index) {
                          final signer = _signers[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.blue.withOpacity(0.1),
                                child: Text(
                                  signer.name[0].toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.blue,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              title: Text(signer.name),
                              subtitle: Text(signer.email),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Order: ${signer.order}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () => _removeSigner(index),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
            
            const Divider(),
            
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isCreating ? null : _createDocument,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                    child: _isCreating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Create Document'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _addSigner() {
    showDialog(
      context: context,
      builder: (context) => AddSignerDialog(
        onSignerAdded: (signer) {
          setState(() {
            _signers.add(signer);
          });
        },
      ),
    );
  }

  void _removeSigner(int index) {
    setState(() {
      _signers.removeAt(index);
    });
  }

  void _selectExpiryDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    
    if (date != null) {
      setState(() {
        _expiryDate = date;
      });
    }
  }

  Future<void> _createDocument() async {
    if (_nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a document name')),
      );
      return;
    }

    if (_signers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one signer')),
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      await MultiPartyService.createDocument(
        name: _nameController.text,
        documentPath: 'placeholder_document_path', // In real app, this would be the actual document
        ownerId: 'current_user_id', // In real app, get from auth service
        ownerName: 'Current User', // In real app, get from user profile
        signers: _signers,
        message: _messageController.text.isNotEmpty ? _messageController.text : null,
        expiresAt: _expiryDate,
      );

      widget.onDocumentCreated();
      Navigator.pop(context);
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document created successfully!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creating document: $e')),
      );
    } finally {
      setState(() => _isCreating = false);
    }
  }
}

class AddSignerDialog extends StatefulWidget {
  final Function(Signer) onSignerAdded;

  const AddSignerDialog({
    super.key,
    required this.onSignerAdded,
  });

  @override
  State<AddSignerDialog> createState() => _AddSignerDialogState();
}

class _AddSignerDialogState extends State<AddSignerDialog> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  int _order = 1;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Signer'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'Email',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text('Signing Order: '),
              Expanded(
                child: Slider(
                  value: _order.toDouble(),
                  min: 1,
                  max: 10,
                  divisions: 9,
                  label: _order.toString(),
                  onChanged: (value) {
                    setState(() {
                      _order = value.round();
                    });
                  },
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _addSigner,
          child: const Text('Add'),
        ),
      ],
    );
  }

  void _addSigner() {
    if (_nameController.text.isEmpty || _emailController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    final signer = Signer(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text,
      email: _emailController.text,
      status: SigningStatus.pending,
      order: _order,
    );

    widget.onSignerAdded(signer);
    Navigator.pop(context);
  }
}

class DocumentDetailDialog extends StatelessWidget {
  final MultiPartyDocument document;
  final VoidCallback onDocumentUpdated;

  const DocumentDetailDialog({
    super.key,
    required this.document,
    required this.onDocumentUpdated,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.8,
        height: MediaQuery.of(context).size.height * 0.8,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  document.name,
                  style: const TextStyle(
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
            
            // Content
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Document info
                    _buildInfoRow('Status', document.status.name),
                    _buildInfoRow('Owner', document.ownerName),
                    _buildInfoRow('Created', _formatDate(document.createdAt)),
                    if (document.expiresAt != null)
                      _buildInfoRow('Expires', _formatDate(document.expiresAt!)),
                    if (document.message != null)
                      _buildInfoRow('Message', document.message!),
                    
                    const SizedBox(height: 20),
                    
                    // Signers
                    const Text(
                      'Signers',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    
                    ...document.signers.map((signer) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _getSignerStatusColor(signer.status).withOpacity(0.1),
                          child: Icon(
                            _getSignerStatusIcon(signer.status),
                            color: _getSignerStatusColor(signer.status),
                          ),
                        ),
                        title: Text(signer.name),
                        subtitle: Text(signer.email),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Order: ${signer.order}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            Text(
                              signer.status.name,
                              style: TextStyle(
                                fontSize: 10,
                                color: _getSignerStatusColor(signer.status),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )),
                  ],
                ),
              ),
            ),
            
            const Divider(),
            
            // Actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      // Send invites
                    },
                    icon: const Icon(Icons.send),
                    label: const Text('Send Invites'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      // View document
                    },
                    icon: const Icon(Icons.visibility),
                    label: const Text('View Document'),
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

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  Color _getSignerStatusColor(SigningStatus status) {
    switch (status) {
      case SigningStatus.pending:
        return Colors.grey;
      case SigningStatus.inProgress:
        return Colors.orange;
      case SigningStatus.completed:
        return Colors.green;
      case SigningStatus.rejected:
        return Colors.red;
    }
  }

  IconData _getSignerStatusIcon(SigningStatus status) {
    switch (status) {
      case SigningStatus.pending:
        return Icons.schedule;
      case SigningStatus.inProgress:
        return Icons.hourglass_empty;
      case SigningStatus.completed:
        return Icons.check_circle;
      case SigningStatus.rejected:
        return Icons.cancel;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
