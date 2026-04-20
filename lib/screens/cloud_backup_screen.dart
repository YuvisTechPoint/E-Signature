import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/cloud_storage_service.dart';
import '../providers/document_provider.dart';

class CloudBackupScreen extends StatefulWidget {
  const CloudBackupScreen({super.key});

  @override
  State<CloudBackupScreen> createState() => _CloudBackupScreenState();
}

class _CloudBackupScreenState extends State<CloudBackupScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  CloudProvider? _selectedProvider;
  bool _isLoading = false;
  bool _isSyncing = false;
  Map<String, dynamic> _syncStatus = {};
  Map<String, dynamic> _storageInfo = {};
  List<Map<String, dynamic>> _cloudDocuments = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadSyncStatus();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadSyncStatus() async {
    setState(() => _isLoading = true);
    try {
      final status = await CloudStorageService.getSyncStatus();
      setState(() {
        _syncStatus = status;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading sync status: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cloud Backup & Sync'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.cloud_upload), text: 'Backup'),
            Tab(icon: Icon(Icons.sync), text: 'Sync'),
            Tab(icon: Icon(Icons.analytics), text: 'Status'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildBackupTab(),
          _buildSyncTab(),
          _buildStatusTab(),
        ],
      ),
    );
  }

  Widget _buildBackupTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cloud providers
          Text(
            'Select Cloud Provider',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),

          _buildProviderCard(CloudProvider.googleDrive),
          _buildProviderCard(CloudProvider.iCloud),
          _buildProviderCard(CloudProvider.dropbox),
          _buildProviderCard(CloudProvider.oneDrive),

          const SizedBox(height: 24),

          // Backup options
          Text(
            'Backup Options',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),

          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Auto Backup'),
                  subtitle: const Text('Automatically backup documents'),
                  value: _syncStatus['autoSyncEnabled'] ?? false,
                  onChanged: (value) async {
                    if (_selectedProvider != null) {
                      if (value) {
                        await CloudStorageService.enableAutoSync(
                          provider: _selectedProvider!,
                        );
                      } else {
                        await CloudStorageService.disableAutoSync();
                      }
                      await _loadSyncStatus();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please select a cloud provider first'),
                        ),
                      );
                    }
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.schedule),
                  title: const Text('Backup Frequency'),
                  subtitle: const Text('Every 1 hour'),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    _showFrequencyDialog();
                  },
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.folder),
                  title: const Text('Backup Folder'),
                  subtitle: const Text('/Documents'),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    _showFolderDialog();
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Backup button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _selectedProvider != null && !_isSyncing
                  ? _backupNow
                  : null,
              icon: _isSyncing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_upload),
              label: Text(_isSyncing ? 'Backing up...' : 'Backup Now'),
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

  Widget _buildSyncTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sync status
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sync Status',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  _buildSyncStatusRow(
                    'Last Sync',
                    _syncStatus['lastSync'] != null
                        ? _formatDate(_syncStatus['lastSync'])
                        : 'Never',
                    Icons.access_time,
                    Colors.blue,
                  ),
                  _buildSyncStatusRow(
                    'Documents Uploaded',
                    '${_syncStatus['documentsUploaded'] ?? 0}',
                    Icons.cloud_upload,
                    Colors.green,
                  ),
                  _buildSyncStatusRow(
                    'Documents Downloaded',
                    '${_syncStatus['documentsDownloaded'] ?? 0}',
                    Icons.cloud_download,
                    Colors.orange,
                  ),
                  _buildSyncStatusRow(
                    'Sync Errors',
                    '${_syncStatus['syncErrors'] ?? 0}',
                    Icons.error,
                    Colors.red,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Cloud documents
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Cloud Documents',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadCloudDocuments,
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_cloudDocuments.isEmpty)
            Center(
              child: Column(
                children: [
                  const SizedBox(height: 32),
                  Icon(
                    Icons.cloud_off,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No cloud documents',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            )
          else
            ..._cloudDocuments.map((doc) => _buildCloudDocumentCard(doc)).toList(),

          const SizedBox(height: 24),

          // Sync button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _selectedProvider != null && !_isSyncing
                  ? _syncNow
                  : null,
              icon: _isSyncing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync),
              label: Text(_isSyncing ? 'Syncing...' : 'Sync Now'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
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

  Widget _buildStatusTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Storage info
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Storage Information',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  
                  if (_storageInfo.isNotEmpty) ...[
                    LinearProgressIndicator(
                      value: (_storageInfo['percentage'] ?? 0) / 100,
                      backgroundColor: Colors.grey[300],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _getStorageColor((_storageInfo['percentage'] ?? 0).toDouble()),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildStorageRow(
                      'Total',
                      _formatBytes(_storageInfo['total'] ?? 0),
                      Icons.storage,
                      Colors.blue,
                    ),
                    _buildStorageRow(
                      'Used',
                      _formatBytes(_storageInfo['used'] ?? 0),
                      Icons.folder,
                      Colors.orange,
                    ),
                    _buildStorageRow(
                      'Available',
                      _formatBytes(_storageInfo['available'] ?? 0),
                      Icons.cloud,
                      Colors.green,
                    ),
                  ] else
                    const Center(
                      child: Text('Select a cloud provider to view storage info'),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Connection status
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Connection Status',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    leading: Icon(
                      _selectedProvider != null
                          ? Icons.cloud_done
                          : Icons.cloud_off,
                      color: _selectedProvider != null
                          ? Colors.green
                          : Colors.grey,
                    ),
                    title: Text(
                      _selectedProvider != null
                          ? 'Connected to ${CloudStorageService.getProviderName(_selectedProvider!)}'
                          : 'Not connected',
                    ),
                    subtitle: Text(
                      _selectedProvider != null
                          ? 'Ready to sync'
                          : 'Select a cloud provider to connect',
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Recent activity
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recent Activity',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  _buildActivityItem(
                    'Document.pdf',
                    'Uploaded to cloud',
                    '2 hours ago',
                    Icons.cloud_upload,
                    Colors.green,
                  ),
                  _buildActivityItem(
                    'Contract.pdf',
                    'Synced successfully',
                    '1 day ago',
                    Icons.sync,
                    Colors.blue,
                  ),
                  _buildActivityItem(
                    'Invoice.pdf',
                    'Downloaded from cloud',
                    '3 days ago',
                    Icons.cloud_download,
                    Colors.orange,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProviderCard(CloudProvider provider) {
    final isSelected = _selectedProvider == provider;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: isSelected ? 4 : 1,
      color: isSelected
          ? CloudStorageService.getProviderColor(provider).withOpacity(0.1)
          : null,
      child: ListTile(
        leading: Icon(
          CloudStorageService.getProviderIcon(provider),
          color: CloudStorageService.getProviderColor(provider),
          size: 32,
        ),
        title: Text(
          CloudStorageService.getProviderName(provider),
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        subtitle: Text(
          isSelected ? 'Connected' : 'Tap to connect',
          style: TextStyle(
            color: isSelected ? Colors.green : Colors.grey[600],
          ),
        ),
        trailing: isSelected
            ? const Icon(Icons.check_circle, color: Colors.green)
            : null,
        onTap: () async {
          setState(() => _isLoading = true);
          try {
            final authenticated = await CloudStorageService.authenticate(provider);
            if (authenticated) {
              setState(() {
                _selectedProvider = provider;
              });
              
              // Load storage info
              final storageInfo = await CloudStorageService.getStorageInfo(provider);
              setState(() {
                _storageInfo = storageInfo;
              });
              
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Connected to ${CloudStorageService.getProviderName(provider)}',
                    ),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error: $e')),
              );
            }
          } finally {
            setState(() => _isLoading = false);
          }
        },
      ),
    );
  }

  Widget _buildSyncStatusRow(String label, String value, IconData icon, Color color) {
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

  Widget _buildStorageRow(String label, String value, IconData icon, Color color) {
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

  Widget _buildCloudDocumentCard(Map<String, dynamic> doc) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
        title: Text(doc['name'] ?? 'Unknown'),
        subtitle: Text(
          'Modified: ${_formatDate(doc['modified'])} • ${_formatBytes(doc['size'] ?? 0)}',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        trailing: Icon(
          doc['synced'] ? Icons.cloud_done : Icons.cloud_queue,
          color: doc['synced'] ? Colors.green : Colors.orange,
        ),
      ),
    );
  }

  Widget _buildActivityItem(
    String documentName,
    String action,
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
                  action,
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

  Future<void> _backupNow() async {
    if (_selectedProvider == null) return;

    setState(() => _isSyncing = true);
    try {
      final documentProvider = Provider.of<DocumentProvider>(context, listen: false);
      await CloudStorageService.syncDocuments(
        localDocuments: documentProvider.documents,
        provider: _selectedProvider!,
      );

      await _loadSyncStatus();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Backup completed successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isSyncing = false);
    }
  }

  Future<void> _syncNow() async {
    if (_selectedProvider == null) return;

    setState(() => _isSyncing = true);
    try {
      final documentProvider = Provider.of<DocumentProvider>(context, listen: false);
      await CloudStorageService.syncDocuments(
        localDocuments: documentProvider.documents,
        provider: _selectedProvider!,
      );

      await _loadSyncStatus();
      await _loadCloudDocuments();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sync completed successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Sync failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isSyncing = false);
    }
  }

  Future<void> _loadCloudDocuments() async {
    if (_selectedProvider == null) return;

    try {
      final docs = await CloudStorageService.listCloudDocuments(
        provider: _selectedProvider!,
      );
      setState(() {
        _cloudDocuments = docs;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _showFrequencyDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Backup Frequency'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Every 15 minutes'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              title: const Text('Every 1 hour'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              title: const Text('Every 6 hours'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              title: const Text('Daily'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showFolderDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Backup Folder'),
        content: const Text('Select folder location for backups'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Color _getStorageColor(double percentage) {
    if (percentage < 50) return Colors.green;
    if (percentage < 80) return Colors.orange;
    return Colors.red;
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}
