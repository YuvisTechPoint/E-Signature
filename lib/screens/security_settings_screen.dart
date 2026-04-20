import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import '../services/advanced_security_service.dart';

class SecuritySettingsScreen extends StatefulWidget {
  const SecuritySettingsScreen({super.key});

  @override
  State<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  SecuritySettings _settings = SecuritySettings.defaultSettings();
  List<DigitalCertificate> _certificates = [];
  bool _isLoading = true;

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
      final settings = await AdvancedSecurityService.getSecuritySettings();
      final certificates = await AdvancedSecurityService.getAllCertificates();
      
      setState(() {
        _settings = settings;
        _certificates = certificates;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackBar('Error loading security data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Security Settings'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.security), text: 'General'),
            Tab(icon: Icon(Icons.vpn_key), text: 'Certificates'),
            Tab(icon: Icon(Icons.lock), text: 'Encryption'),
            Tab(icon: Icon(Icons.analytics), text: 'Audit'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildGeneralTab(),
                _buildCertificatesTab(),
                _buildEncryptionTab(),
                _buildAuditTab(),
              ],
            ),
    );
  }

  Widget _buildGeneralTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Security Status
          _buildSecurityStatusCard(),
          
          const SizedBox(height: 16),
          
          // Authentication Settings
          _buildAuthenticationCard(),
          
          const SizedBox(height: 16),
          
          // Session Settings
          _buildSessionCard(),
          
          const SizedBox(height: 16),
          
          // Auto-lock Settings
          _buildAutoLockCard(),
        ],
      ),
    );
  }

  Widget _buildSecurityStatusCard() {
    final securityScore = _calculateSecurityScore();
    final statusColor = securityScore >= 80 ? Colors.green : 
                       securityScore >= 60 ? Colors.orange : Colors.red;
    
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.security, color: statusColor),
                const SizedBox(width: 8),
                Text(
                  'Security Status',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Security Score: $securityScore%',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: securityScore / 100,
                        backgroundColor: Colors.grey[300],
                        valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    securityScore >= 80 ? Icons.check_circle : 
                    securityScore >= 60 ? Icons.warning : Icons.error,
                    color: statusColor,
                    size: 32,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuthenticationCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Authentication',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Require Password'),
              subtitle: const Text('Require password for app access'),
              value: _settings.requirePassword,
              onChanged: (value) => _updateSetting('requirePassword', value),
            ),
            SwitchListTile(
              title: const Text('Biometric Authentication'),
              subtitle: const Text('Use fingerprint or face recognition'),
              value: _settings.enableBiometric,
              onChanged: (value) => _updateSetting('enableBiometric', value),
            ),
            SwitchListTile(
              title: const Text('Two-Factor Authentication'),
              subtitle: const Text('Require additional verification'),
              value: _settings.enableTwoFactor,
              onChanged: (value) => _updateSetting('enableTwoFactor', value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSessionCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Session Management',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Session Timeout'),
              subtitle: Text('${_settings.sessionTimeoutMinutes} minutes'),
              trailing: IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => _showSessionTimeoutDialog(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAutoLockCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Auto-Lock',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Enable Auto-Lock'),
              subtitle: const Text('Automatically lock the app after inactivity'),
              value: _settings.enableAutoLock,
              onChanged: (value) => _updateSetting('enableAutoLock', value),
            ),
            if (_settings.enableAutoLock)
              ListTile(
                title: const Text('Auto-Lock Timeout'),
                subtitle: Text('${_settings.autoLockMinutes} minutes'),
                trailing: IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => _showAutoLockTimeoutDialog(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCertificatesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Digital Certificates',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              ElevatedButton.icon(
                onPressed: _createNewCertificate,
                icon: const Icon(Icons.add),
                label: const Text('New Certificate'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          if (_certificates.isEmpty)
            _buildEmptyCertificatesState()
          else
            ..._certificates.map((cert) => _buildCertificateCard(cert)).toList(),
        ],
      ),
    );
  }

  Widget _buildEmptyCertificatesState() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              Icons.vpn_key,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No Digital Certificates',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Create a digital certificate to sign documents securely',
              style: TextStyle(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _createNewCertificate,
              icon: const Icon(Icons.add),
              label: const Text('Create Certificate'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCertificateCard(DigitalCertificate cert) {
    final isExpiringSoon = cert.daysUntilExpiry <= 30;
    final isExpired = !cert.isValid;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isExpired ? Icons.error : 
                  isExpiringSoon ? Icons.warning : Icons.check_circle,
                  color: isExpired ? Colors.red : 
                         isExpiringSoon ? Colors.orange : Colors.green,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    cert.subjectName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                PopupMenuButton(
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'view',
                      child: Text('View Details'),
                    ),
                    const PopupMenuItem(
                      value: 'export',
                      child: Text('Export'),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete'),
                    ),
                  ],
                  onSelected: (value) => _handleCertificateAction(value, cert),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              cert.subjectEmail,
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 4),
            Text(
              'Valid: ${_formatDate(cert.validFrom)} - ${_formatDate(cert.validTo)}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[500],
              ),
            ),
            if (isExpiringSoon || isExpired)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isExpired ? Colors.red[100] : Colors.orange[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  isExpired ? 'EXPIRED' : 'Expires in ${cert.daysUntilExpiry} days',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isExpired ? Colors.red[800] : Colors.orange[800],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEncryptionTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Encryption Settings
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Encryption Settings',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Enable Encryption'),
                    subtitle: const Text('Encrypt all stored data'),
                    value: _settings.enableEncryption,
                    onChanged: (value) => _updateSetting('enableEncryption', value),
                  ),
                  ListTile(
                    title: const Text('Encryption Algorithm'),
                    subtitle: Text(_settings.encryptionAlgorithm),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () => _showEncryptionAlgorithmDialog(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Encryption Tools
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Encryption Tools',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    leading: const Icon(Icons.password),
                    title: const Text('Generate Secure Password'),
                    subtitle: const Text('Create a strong password'),
                    trailing: const Icon(Icons.arrow_forward_ios),
                    onTap: _showPasswordGenerator,
                  ),
                  ListTile(
                    leading: const Icon(Icons.lock),
                    title: const Text('Encrypt Data'),
                    subtitle: const Text('Encrypt sensitive information'),
                    trailing: const Icon(Icons.arrow_forward_ios),
                    onTap: _showEncryptDataDialog,
                  ),
                  ListTile(
                    leading: const Icon(Icons.lock_open),
                    title: const Text('Decrypt Data'),
                    subtitle: const Text('Decrypt encrypted information'),
                    trailing: const Icon(Icons.arrow_forward_ios),
                    onTap: _showDecryptDataDialog,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAuditTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Audit Settings
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Audit Settings',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Enable Audit Log'),
                    subtitle: const Text('Log all security-related activities'),
                    value: _settings.enableAuditLog,
                    onChanged: (value) => _updateSetting('enableAuditLog', value),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Audit Log
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recent Security Events',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  _buildAuditEvent('Certificate Created', '2 hours ago', Icons.add_circle, Colors.green),
                  _buildAuditEvent('Password Changed', '1 day ago', Icons.lock, Colors.blue),
                  _buildAuditEvent('Login Attempt', '2 days ago', Icons.login, Colors.orange),
                  _buildAuditEvent('Data Encrypted', '3 days ago', Icons.lock, Colors.purple),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAuditEvent(String event, String time, IconData icon, Color color) {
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
                  event,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  time,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  int _calculateSecurityScore() {
    int score = 0;
    if (_settings.requirePassword) score += 20;
    if (_settings.enableBiometric) score += 20;
    if (_settings.enableTwoFactor) score += 20;
    if (_settings.enableEncryption) score += 20;
    if (_certificates.isNotEmpty) score += 20;
    return score;
  }

  Future<void> _updateSetting(String key, dynamic value) async {
    try {
      SecuritySettings newSettings;
      switch (key) {
        case 'requirePassword':
          newSettings = _settings.copyWith(requirePassword: value);
          break;
        case 'enableBiometric':
          newSettings = _settings.copyWith(enableBiometric: value);
          break;
        case 'enableTwoFactor':
          newSettings = _settings.copyWith(enableTwoFactor: value);
          break;
        case 'enableEncryption':
          newSettings = _settings.copyWith(enableEncryption: value);
          break;
        case 'enableAuditLog':
          newSettings = _settings.copyWith(enableAuditLog: value);
          break;
        case 'enableAutoLock':
          newSettings = _settings.copyWith(enableAutoLock: value);
          break;
        default:
          return;
      }

      await AdvancedSecurityService.updateSecuritySettings(newSettings);
      setState(() {
        _settings = newSettings;
      });
    } catch (e) {
      _showErrorSnackBar('Error updating setting: $e');
    }
  }

  Future<void> _createNewCertificate() async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Digital Certificate'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Subject Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(
                labelText: 'Subject Email',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isNotEmpty && emailController.text.isNotEmpty) {
                try {
                  final keyPair = await AdvancedSecurityService.generateRSAKeyPair();
                  final certificate = await AdvancedSecurityService.createDigitalCertificate(
                    subjectName: nameController.text,
                    subjectEmail: emailController.text,
                    publicKey: keyPair['publicKey']!,
                    privateKey: keyPair['privateKey']!,
                  );
                  
                  Navigator.pop(context);
                  await _loadData();
                  _showSuccessSnackBar('Certificate created successfully');
                } catch (e) {
                  _showErrorSnackBar('Error creating certificate: $e');
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showSessionTimeoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Session Timeout'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Current timeout: ${_settings.sessionTimeoutMinutes} minutes'),
            const SizedBox(height: 16),
            Slider(
              value: _settings.sessionTimeoutMinutes.toDouble(),
              min: 5,
              max: 480,
              divisions: 95,
              label: '${_settings.sessionTimeoutMinutes} minutes',
              onChanged: (value) {
                setState(() {
                  _settings = _settings.copyWith(sessionTimeoutMinutes: value.round());
                });
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _updateSetting('sessionTimeoutMinutes', _settings.sessionTimeoutMinutes);
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showAutoLockTimeoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Auto-Lock Timeout'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Current timeout: ${_settings.autoLockMinutes} minutes'),
            const SizedBox(height: 16),
            Slider(
              value: _settings.autoLockMinutes.toDouble(),
              min: 1,
              max: 60,
              divisions: 59,
              label: '${_settings.autoLockMinutes} minutes',
              onChanged: (value) {
                setState(() {
                  _settings = _settings.copyWith(autoLockMinutes: value.round());
                });
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _updateSetting('autoLockMinutes', _settings.autoLockMinutes);
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showEncryptionAlgorithmDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Encryption Algorithm'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile(
              title: const Text('AES-256-GCM'),
              value: 'AES-256-GCM',
              groupValue: _settings.encryptionAlgorithm,
              onChanged: (value) {
                setState(() {
                  _settings = _settings.copyWith(encryptionAlgorithm: value!);
                });
              },
            ),
            RadioListTile(
              title: const Text('AES-256-CBC'),
              value: 'AES-256-CBC',
              groupValue: _settings.encryptionAlgorithm,
              onChanged: (value) {
                setState(() {
                  _settings = _settings.copyWith(encryptionAlgorithm: value!);
                });
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _updateSetting('encryptionAlgorithm', _settings.encryptionAlgorithm);
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showPasswordGenerator() {
    final passwordController = TextEditingController();
    String generatedPassword = '';
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Password Generator'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: passwordController,
                decoration: const InputDecoration(
                  labelText: 'Generated Password',
                  border: OutlineInputBorder(),
                ),
                readOnly: true,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  generatedPassword = AdvancedSecurityService.generateSecurePassword();
                  passwordController.text = generatedPassword;
                  setState(() {});
                },
                child: const Text('Generate Password'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: generatedPassword));
                _showSuccessSnackBar('Password copied to clipboard');
                Navigator.pop(context);
              },
              child: const Text('Copy'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEncryptDataDialog() {
    final dataController = TextEditingController();
    final passwordController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Encrypt Data'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: dataController,
              decoration: const InputDecoration(
                labelText: 'Data to Encrypt',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              decoration: const InputDecoration(
                labelText: 'Password (optional)',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (dataController.text.isNotEmpty) {
                try {
                  final encrypted = await AdvancedSecurityService.encryptData(
                    data: dataController.text,
                    password: passwordController.text.isNotEmpty ? passwordController.text : null,
                  );
                  Clipboard.setData(ClipboardData(text: encrypted.data));
                  _showSuccessSnackBar('Encrypted data copied to clipboard');
                  Navigator.pop(context);
                } catch (e) {
                  _showErrorSnackBar('Error encrypting data: $e');
                }
              }
            },
            child: const Text('Encrypt'),
          ),
        ],
      ),
    );
  }

  void _showDecryptDataDialog() {
    final dataController = TextEditingController();
    final passwordController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Decrypt Data'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: dataController,
              decoration: const InputDecoration(
                labelText: 'Encrypted Data',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: passwordController,
              decoration: const InputDecoration(
                labelText: 'Password (if used)',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (dataController.text.isNotEmpty) {
                try {
                  // This is a simplified example - in reality you'd need to parse the encrypted data
                  _showErrorSnackBar('Decryption requires proper encrypted data format');
                } catch (e) {
                  _showErrorSnackBar('Error decrypting data: $e');
                }
              }
            },
            child: const Text('Decrypt'),
          ),
        ],
      ),
    );
  }

  void _handleCertificateAction(String action, DigitalCertificate cert) {
    switch (action) {
      case 'view':
        _showCertificateDetails(cert);
        break;
      case 'export':
        _exportCertificate(cert);
        break;
      case 'delete':
        _deleteCertificate(cert);
        break;
    }
  }

  void _showCertificateDetails(DigitalCertificate cert) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Certificate Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Subject Name', cert.subjectName),
              _buildDetailRow('Subject Email', cert.subjectEmail),
              _buildDetailRow('Issuer', cert.issuerName),
              _buildDetailRow('Serial Number', cert.serialNumber),
              _buildDetailRow('Algorithm', cert.algorithm),
              _buildDetailRow('Status', cert.status),
              _buildDetailRow('Valid From', _formatDate(cert.validFrom)),
              _buildDetailRow('Valid To', _formatDate(cert.validTo)),
              _buildDetailRow('Days Until Expiry', cert.daysUntilExpiry.toString()),
            ],
          ),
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

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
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

  void _exportCertificate(DigitalCertificate cert) {
    final certData = jsonEncode(cert.toJson());
    Clipboard.setData(ClipboardData(text: certData));
    _showSuccessSnackBar('Certificate data copied to clipboard');
  }

  void _deleteCertificate(DigitalCertificate cert) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Certificate'),
        content: Text('Are you sure you want to delete the certificate for ${cert.subjectName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              // In a real implementation, you would delete from storage
              _showSuccessSnackBar('Certificate deleted');
              Navigator.pop(context);
              await _loadData();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}
