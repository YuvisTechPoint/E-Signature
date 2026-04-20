import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/document_tracker_service.dart';
import '../providers/document_provider.dart';

class DocumentTrackerScreen extends StatefulWidget {
  const DocumentTrackerScreen({super.key});

  @override
  State<DocumentTrackerScreen> createState() => _DocumentTrackerScreenState();
}

class _DocumentTrackerScreenState extends State<DocumentTrackerScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  List<DocumentStatus> _allDocuments = [];
  List<DocumentActivity> _recentActivities = [];
  Map<String, int> _analyticsData = {};
  bool _isLoading = true;
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final documents = await DocumentTrackerService.getAllDocumentStatuses();
      final activities = await DocumentTrackerService.getRecentActivities(limit: 50);
      final analytics = await DocumentTrackerService.getAnalytics();

      setState(() {
        _allDocuments = documents;
        _recentActivities = activities;
        _analyticsData = analytics;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
    }
  }

  List<DocumentStatus> get _filteredDocuments {
    if (_selectedFilter == 'all') return _allDocuments;
    return _allDocuments.where((doc) => doc.status == _selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Tracker'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Documents'),
            Tab(text: 'Activity'),
            Tab(text: 'Analytics'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(),
                _buildDocumentsTab(),
                _buildActivityTab(),
                _buildAnalyticsTab(),
              ],
            ),
    );
  }

  Widget _buildOverviewTab() {
    final totalDocs = _allDocuments.length;
    final completedDocs = _allDocuments.where((d) => d.status == 'completed').length;
    final pendingDocs = _allDocuments.where((d) => d.status == 'sent' || d.status == 'in_progress').length;
    final expiredDocs = _allDocuments.where((d) => d.status == 'expired').length;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Quick Stats Cards
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Total',
                  totalDocs.toString(),
                  Icons.description,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Completed',
                  completedDocs.toString(),
                  Icons.check_circle,
                  Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Pending',
                  pendingDocs.toString(),
                  Icons.pending,
                  Colors.orange,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Expired',
                  expiredDocs.toString(),
                  Icons.warning,
                  Colors.red,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Recent Activity Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Activity',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: () => _tabController.animateTo(2),
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (_recentActivities.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Text(
                  'No recent activity',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            ..._recentActivities.take(5).map((activity) {
              return _buildActivityItem(activity);
            }).toList(),

          const SizedBox(height: 24),

          // Documents Needing Attention
          const Text(
            'Needs Attention',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          ..._allDocuments
              .where((doc) => doc.status == 'sent' || doc.status == 'in_progress')
              .take(3)
              .map((doc) => _buildDocumentCard(doc))
              .toList(),

          if (_allDocuments.where((doc) => doc.status == 'sent' || doc.status == 'in_progress').isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Text(
                  'No documents need attention',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDocumentsTab() {
    return Column(
      children: [
        // Filter chips
        Container(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('All', 'all'),
                _buildFilterChip('Draft', 'draft'),
                _buildFilterChip('Sent', 'sent'),
                _buildFilterChip('In Progress', 'in_progress'),
                _buildFilterChip('Completed', 'completed'),
                _buildFilterChip('Expired', 'expired'),
                _buildFilterChip('Declined', 'declined'),
              ],
            ),
          ),
        ),

        // Documents list
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadData,
            child: _filteredDocuments.isEmpty
                ? const Center(
                    child: Text(
                      'No documents found',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _filteredDocuments.length,
                    itemBuilder: (context, index) {
                      return _buildDocumentCard(_filteredDocuments[index]);
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildActivityTab() {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: _recentActivities.isEmpty
          ? const Center(
              child: Text(
                'No activity yet',
                style: TextStyle(color: Colors.grey),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _recentActivities.length,
              itemBuilder: (context, index) {
                return _buildActivityItem(_recentActivities[index]);
              },
            ),
    );
  }

  Widget _buildAnalyticsTab() {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildAnalyticsCard(
            'Total Documents',
            _analyticsData['total']?.toString() ?? '0',
            Icons.description,
            Colors.blue,
          ),
          const SizedBox(height: 12),
          _buildAnalyticsCard(
            'Completed',
            _analyticsData['completed']?.toString() ?? '0',
            Icons.check_circle,
            Colors.green,
          ),
          const SizedBox(height: 12),
          _buildAnalyticsCard(
            'Pending Signatures',
            _analyticsData['pending']?.toString() ?? '0',
            Icons.pending,
            Colors.orange,
          ),
          const SizedBox(height: 12),
          _buildAnalyticsCard(
            'Average Completion Time',
            '${_analyticsData['avg_completion_hours']?.toString() ?? '0'}h',
            Icons.timer,
            Colors.purple,
          ),
          const SizedBox(height: 24),

          const Text(
            'Status Distribution',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),

          _buildStatusProgress('Completed', _analyticsData['completed'] ?? 0, Colors.green),
          _buildStatusProgress('In Progress', _analyticsData['in_progress'] ?? 0, Colors.orange),
          _buildStatusProgress('Sent', _analyticsData['sent'] ?? 0, Colors.blue),
          _buildStatusProgress('Declined', _analyticsData['declined'] ?? 0, Colors.red),
          _buildStatusProgress('Expired', _analyticsData['expired'] ?? 0, Colors.grey),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityItem(DocumentActivity activity) {
    IconData icon;
    Color color;

    switch (activity.action) {
      case 'created':
        icon = Icons.add_circle;
        color = Colors.blue;
        break;
      case 'sent':
        icon = Icons.send;
        color = Colors.purple;
        break;
      case 'opened':
        icon = Icons.visibility;
        color = Colors.orange;
        break;
      case 'signed':
        icon = Icons.edit;
        color = Colors.green;
        break;
      case 'declined':
        icon = Icons.cancel;
        color = Colors.red;
        break;
      case 'completed':
        icon = Icons.check_circle;
        color = Colors.green;
        break;
      default:
        icon = Icons.info;
        color = Colors.grey;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.1),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          activity.actorName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(activity.details ?? activity.action),
        trailing: Text(
          activity.formattedTimestamp,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ),
    );
  }

  Widget _buildDocumentCard(DocumentStatus doc) {
    Color statusColor;
    switch (doc.status) {
      case 'completed':
        statusColor = Colors.green;
        break;
      case 'in_progress':
        statusColor = Colors.orange;
        break;
      case 'expired':
        statusColor = Colors.red;
        break;
      case 'declined':
        statusColor = Colors.red;
        break;
      default:
        statusColor = Colors.blue;
    }

    final signedCount = doc.signers.where((s) => s.status == 'signed').length;
    final totalSigners = doc.signers.length;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          _showDocumentDetails(doc);
        },
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      doc.documentName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      doc.status.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.people, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    '$signedCount/$totalSigners signed',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    _formatDate(doc.createdAt),
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
              if (totalSigners > 0) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: signedCount / totalSigners,
                    backgroundColor: Colors.grey[200],
                    color: statusColor,
                    minHeight: 6,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedFilter = value;
          });
        },
        backgroundColor: Colors.grey[200],
        selectedColor: Colors.blue[100],
        labelStyle: TextStyle(
          color: isSelected ? Colors.blue[700] : Colors.grey[700],
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildAnalyticsCard(String label, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.1),
          child: Icon(icon, color: color),
        ),
        title: Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        subtitle: Text(label),
      ),
    );
  }

  Widget _buildStatusProgress(String label, int count, Color color) {
    final total = _analyticsData['total'] ?? 1;
    final percentage = (count / total * 100).toInt();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label),
              Text('$count ($percentage%)'),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: count / total,
              backgroundColor: Colors.grey[200],
              color: color,
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  void _showDocumentDetails(DocumentStatus doc) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  doc.documentName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                _buildDetailRow('Status', doc.status.toUpperCase()),
                _buildDetailRow('Created', _formatDate(doc.createdAt)),
                if (doc.sentAt != null)
                  _buildDetailRow('Sent', _formatDate(doc.sentAt!)),
                if (doc.completedAt != null)
                  _buildDetailRow('Completed', _formatDate(doc.completedAt!)),
                if (doc.expiresAt != null)
                  _buildDetailRow('Expires', _formatDate(doc.expiresAt!)),
                
                const SizedBox(height: 24),
                const Text(
                  'Signers',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ...doc.signers.map((signer) => _buildSignerItem(signer)).toList(),
                
                const SizedBox(height: 24),
                const Text(
                  'Activity History',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ...doc.activities.take(5).map((activity) => _buildActivityItem(activity)).toList(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey[600]),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildSignerItem(SignerStatus signer) {
    Color statusColor;
    IconData statusIcon;

    switch (signer.status) {
      case 'signed':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case 'opened':
        statusColor = Colors.orange;
        statusIcon = Icons.visibility;
        break;
      case 'declined':
        statusColor = Colors.red;
        statusIcon = Icons.cancel;
        break;
      default:
        statusColor = Colors.grey;
        statusIcon = Icons.pending;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: statusColor.withOpacity(0.1),
          child: Text(
            signer.name[0].toUpperCase(),
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text(signer.name),
        subtitle: Text(signer.email),
        trailing: Icon(statusIcon, color: statusColor, size: 20),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
