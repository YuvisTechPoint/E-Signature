import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../services/local_storage_service.dart';
import '../services/backup_reminder_service.dart';
import '../services/storage_monitor_service.dart';
import '../providers/theme_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _darkMode = false;
  bool _autoEnhance = false;
  bool _autoBackupReminder = false;
  String _storageUsed = "266.8 KB";
  String _defaultFilter = "Original";
  String _imageQuality = "95%";
  String _defaultSaveFormat = "PDF";
  int _imageQualityValue = 95;
  String _appVersion = "1.0.0";
  String _deviceModel = "Unknown";
  bool _isOnline = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _loadDeviceInfo();
    _checkConnectivity();
    _setupStorageMonitoring();
  }

  void _setupStorageMonitoring() {
    StorageMonitorService.addListener((String storageUsage) {
      if (mounted) {
        setState(() {
          _storageUsed = storageUsage;
        });
      }
    });
  }

  @override
  void dispose() {
    StorageMonitorService.removeListener((String storageUsage) {
      if (mounted) {
        setState(() {
          _storageUsed = storageUsage;
        });
      }
    });
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final storageUsage = await LocalStorageService.getStorageUsage();
    setState(() {
      _darkMode = prefs.getBool('dark_mode') ?? false;
      _autoEnhance = prefs.getBool('auto_enhance') ?? false;
      _autoBackupReminder = prefs.getBool('auto_backup_reminder') ?? false;
      _storageUsed = storageUsage;
      _defaultFilter = prefs.getString('default_filter') ?? "Original";
      _imageQualityValue = prefs.getInt('image_quality_value') ?? 95;
      _imageQuality = "${_imageQualityValue}%";
      _defaultSaveFormat = prefs.getString('default_save_format') ?? "PDF";
      _isLoading = false;
    });
  }

  Future<void> _loadDeviceInfo() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      setState(() {
        _appVersion = packageInfo.version;
      });
      
      try {
        final deviceInfo = DeviceInfoPlugin();
        
        if (Platform.isAndroid) {
          final androidInfo = await deviceInfo.androidInfo;
          setState(() {
            _deviceModel = androidInfo.model;
          });
        } else if (Platform.isIOS) {
          final iosInfo = await deviceInfo.iosInfo;
          setState(() {
            _deviceModel = iosInfo.model;
          });
        } else {
          // Web platform
          setState(() {
            _deviceModel = 'Web Browser';
          });
        }
      } catch (platformError) {
        // Fallback for web or unsupported platforms
        setState(() {
          _deviceModel = 'Web Browser';
        });
      }
    } catch (e) {
      print('Error loading device info: $e');
      setState(() {
        _deviceModel = 'Unknown';
        _appVersion = '1.0.0';
      });
    }
  }

  Future<void> _checkConnectivity() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      setState(() {
        _isOnline = !connectivityResult.contains(ConnectivityResult.none);
      });
    } catch (e) {
      print('Error checking connectivity: $e');
    }
  }

  Future<void> _saveSetting(String key, dynamic value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is bool) {
      await prefs.setBool(key, value);
    } else if (value is String) {
      await prefs.setString(key, value);
    } else if (value is int) {
      await prefs.setInt(key, value);
    }
  }

  void _applyTheme() {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    themeProvider.setTheme(_darkMode);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_darkMode ? 'Dark mode enabled' : 'Light mode enabled'),
        backgroundColor: _darkMode ? Colors.grey[800] : Colors.blue,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _applyAutoEnhance() {
    // Auto-enhance setting is now saved and will be used by image processing
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_autoEnhance ? 'Auto-enhance enabled - Images will be automatically enhanced' : 'Auto-enhance disabled'),
        backgroundColor: _autoEnhance ? Colors.green : Colors.orange,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _applyBackupReminder() {
    BackupReminderService.setEnabled(_autoBackupReminder);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_autoBackupReminder ? 'Auto-backup reminders enabled' : 'Auto-backup reminders disabled'),
        backgroundColor: _autoBackupReminder ? Colors.green : Colors.grey,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 768;
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.primary.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: IconButton(
            icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Column(
          children: [
            Text(
              'Settings',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onBackground,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              'Customize your experience',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onBackground.withOpacity(0.7),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.primaryContainer,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Done',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(isMobile ? 12.0 : 16.0),
              child: Column(
                children: [
                  // App Info Card
                  _buildAppInfoCard(isMobile),
                  
                  const SizedBox(height: 16),
                  
                  // Display Settings
                  _buildSectionCard(
                    'Display Settings',
                    [
                      _buildToggleSetting(
                        icon: Icons.dark_mode,
                        title: 'Dark mode',
                        value: _darkMode,
                        onChanged: (value) {
                          setState(() {
                            _darkMode = value;
                          });
                          _saveSetting('dark_mode', value);
                          _applyTheme();
                        },
                      ),
                    ],
                    isMobile,
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Storage Settings
                  _buildSectionCard(
                    'Storage',
                    [
                      _buildStorageSetting(
                        icon: Icons.storage,
                        title: 'Storage Used',
                        value: _storageUsed,
                        onRefresh: () async {
                          final storageUsage = await LocalStorageService.getStorageUsage();
                          setState(() {
                            _storageUsed = storageUsage;
                          });
                        },
                      ),
                      _buildNavigationSetting(
                        icon: Icons.delete_outline,
                        title: 'Clear Cache',
                        onTap: _clearCache,
                      ),
                      _buildNavigationSetting(
                        icon: Icons.cleaning_services,
                        title: 'Optimize Storage',
                        onTap: _optimizeStorage,
                      ),
                    ],
                    isMobile,
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Image Settings
                  _buildSectionCard(
                    'Image Settings',
                    [
                      _buildNavigationSetting(
                        icon: Icons.tune,
                        title: 'Default Filter',
                        value: _defaultFilter,
                        onTap: _selectDefaultFilter,
                      ),
                      _buildToggleSetting(
                        icon: Icons.auto_fix_high,
                        title: 'Auto-enhance',
                        value: _autoEnhance,
                        onChanged: (value) {
                          setState(() {
                            _autoEnhance = value;
                          });
                          _saveSetting('auto_enhance', value);
                          _applyAutoEnhance();
                        },
                      ),
                      _buildNavigationSetting(
                        icon: Icons.high_quality,
                        title: 'Image Quality',
                        value: _imageQuality,
                        onTap: _selectImageQuality,
                      ),
                      _buildNavigationSetting(
                        icon: Icons.picture_as_pdf,
                        title: 'Default Save Format',
                        value: _defaultSaveFormat,
                        onTap: _selectSaveFormat,
                      ),
                    ],
                    isMobile,
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Backup Settings
                  _buildSectionCard(
                    'Backup & Sync',
                    [
                      _buildToggleSetting(
                        icon: Icons.cloud_upload,
                        title: 'Auto-backup Reminder',
                        value: _autoBackupReminder,
                        onChanged: (value) {
                          setState(() {
                            _autoBackupReminder = value;
                          });
                          _saveSetting('auto_backup_reminder', value);
                          _applyBackupReminder();
                        },
                      ),
                      _buildInfoSetting(
                        icon: Icons.wifi,
                        title: 'Connection Status',
                        value: _isOnline ? 'Online' : 'Offline',
                        valueColor: _isOnline ? Colors.green : Colors.red,
                      ),
                      _buildNavigationSetting(
                        icon: Icons.backup,
                        title: 'Export Data',
                        onTap: _exportData,
                      ),
                      _buildNavigationSetting(
                        icon: Icons.restore,
                        title: 'Import Data',
                        onTap: _importData,
                      ),
                    ],
                    isMobile,
                  ),
                  
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  Widget _buildAppInfoCard(bool isMobile) {
    final theme = Theme.of(context);
    
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 24 : 32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.primaryContainer,
            theme.colorScheme.secondary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.6, 1.0],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.4),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.2),
            blurRadius: 60,
            offset: const Offset(0, 30),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: const Icon(
              Icons.auto_awesome,
              size: 48,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'E-Signature Pro',
            style: theme.textTheme.displaySmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Professional Digital Signature Suite',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: Colors.white.withOpacity(0.9),
              fontWeight: FontWeight.w500,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withOpacity(0.2),
                width: 1,
              ),
            ),
            child: isMobile 
              ? Column(
                  children: [
                    _buildInfoItem('Version', _appVersion),
                    const SizedBox(height: 16),
                    _buildInfoItem('Device', _deviceModel),
                    const SizedBox(height: 16),
                    _buildInfoItem('Status', _isOnline ? 'Online' : 'Offline'),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildInfoItem('Version', _appVersion),
                    _buildInfoItem('Device', _deviceModel),
                    _buildInfoItem('Status', _isOnline ? 'Online' : 'Offline'),
                  ],
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    final theme = Theme.of(context);
    
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: Colors.white.withOpacity(0.8),
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionCard(String title, List<Widget> children, bool isMobile) {
    final theme = Theme.of(context);
    
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              isMobile ? 20 : 24, 
              isMobile ? 20 : 24, 
              isMobile ? 20 : 24, 
              isMobile ? 12 : 16
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary,
                        theme.colorScheme.primaryContainer,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.primary.withOpacity(0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(
                    _getSectionIcon(title),
                    color: Colors.white,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),
          ...children,
        ],
      ),
    );
  }

  IconData _getSectionIcon(String title) {
    switch (title) {
      case 'Display Settings':
        return Icons.palette_outlined;
      case 'Storage':
        return Icons.storage_outlined;
      case 'Image Settings':
        return Icons.tune_outlined;
      case 'Backup & Sync':
        return Icons.cloud_sync_outlined;
      default:
        return Icons.settings_outlined;
    }
  }

  Widget _buildToggleSetting({
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final theme = Theme.of(context);
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary.withOpacity(0.1),
                  theme.colorScheme.primaryContainer.withOpacity(0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.primary.withOpacity(0.2),
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              color: theme.colorScheme.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
                letterSpacing: -0.2,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: theme.colorScheme.primary,
            activeTrackColor: theme.colorScheme.primary.withOpacity(0.3),
            inactiveThumbColor: theme.colorScheme.outline,
            inactiveTrackColor: theme.colorScheme.outline.withOpacity(0.3),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSetting({
    required IconData icon,
    required String title,
    required String value,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: Colors.blue,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    color: valueColor ?? Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStorageSetting({
    required IconData icon,
    required String title,
    required String value,
    required VoidCallback onRefresh,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: Colors.blue,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Storage',
            iconSize: 20,
            color: Colors.blue,
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationSetting({
    required IconData icon,
    required String title,
    String? value,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        theme.colorScheme.primary.withOpacity(0.1),
                        theme.colorScheme.primaryContainer.withOpacity(0.05),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.primary.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    icon,
                    color: theme.colorScheme.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                          letterSpacing: -0.2,
                        ),
                      ),
                      if (value != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          value,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: theme.colorScheme.primary.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _clearCache() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Cache'),
        content: const Text('This will clear all cached data. Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _performClearCache();
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _performClearCache() async {
    try {
      await LocalStorageService.clearCache();
      
      final storageUsage = await LocalStorageService.getStorageUsage();
      setState(() {
        _storageUsed = storageUsage;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cache cleared successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error clearing cache: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _optimizeStorage() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Optimize Storage'),
        content: const Text('This will optimize your storage by removing unnecessary files. Continue?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _performOptimizeStorage();
            },
            child: const Text('Optimize'),
          ),
        ],
      ),
    );
  }

  void _performOptimizeStorage() async {
    try {
      await LocalStorageService.optimizeStorage();
      
      final storageUsage = await LocalStorageService.getStorageUsage();
      setState(() {
        _storageUsed = storageUsage;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Storage optimized successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error optimizing storage: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _exportData() async {
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      final data = await LocalStorageService.exportData();
      final jsonString = const JsonEncoder.withIndent('  ').convert(data);
      final bytes = Uint8List.fromList(utf8.encode(jsonString));
      
      // Get the documents directory
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'pdf_scanner_backup_$timestamp.json';
      final file = File('${directory.path}/$fileName');
      
      // Write the file
      await file.writeAsBytes(bytes);
      
      // Close loading dialog
      Navigator.of(context).pop();
      
      // Show success message with file path
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Data exported successfully to: $fileName'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Open Folder',
            onPressed: () {
              // In a real app, you would open the file manager
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('File saved to Documents folder')),
              );
            },
          ),
        ),
      );
    } catch (e) {
      // Close loading dialog if open
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error exporting data: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _importData() async {
    try {
      // Show file picker
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        allowMultiple: false,
      );

      if (result != null && result.files.isNotEmpty) {
        // Show loading dialog
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: CircularProgressIndicator(),
          ),
        );

        final file = result.files.first;
        final bytes = file.bytes;
        
        if (bytes != null) {
          // Parse JSON data
          final jsonString = utf8.decode(bytes);
          final data = jsonDecode(jsonString) as Map<String, dynamic>;
          
          // Import data using LocalStorageService
          await LocalStorageService.importData(data);
          
          // Close loading dialog
          Navigator.of(context).pop();
          
          // Refresh storage usage
          final storageUsage = await LocalStorageService.getStorageUsage();
          setState(() {
            _storageUsed = storageUsage;
          });
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Data imported successfully'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          // Close loading dialog
          Navigator.of(context).pop();
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error reading file'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      // Close loading dialog if open
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error importing data: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _selectDefaultFilter() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Select Default Filter',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...['Original', 'Grayscale', 'Black & White', 'Enhanced'].map((filter) =>
              ListTile(
                title: Text(filter),
                trailing: _defaultFilter == filter ? const Icon(Icons.check, color: Colors.blue) : null,
                onTap: () {
                  setState(() {
                    _defaultFilter = filter;
                  });
                  _saveSetting('default_filter', filter);
                  Navigator.pop(context);
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Default filter set to: $filter'),
                      backgroundColor: Colors.blue,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _selectImageQuality() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Select Image Quality',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...['75%', '85%', '95%', '100%'].map((quality) =>
              ListTile(
                title: Text(quality),
                trailing: _imageQuality == quality ? const Icon(Icons.check, color: Colors.blue) : null,
                onTap: () {
                  final qualityValue = int.parse(quality.replaceAll('%', ''));
                  setState(() {
                    _imageQuality = quality;
                    _imageQualityValue = qualityValue;
                  });
                  _saveSetting('image_quality', quality);
                  _saveSetting('image_quality_value', qualityValue);
                  Navigator.pop(context);
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Image quality set to: $quality'),
                      backgroundColor: Colors.blue,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _selectSaveFormat() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Select Save Format',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...['PDF', 'JPG', 'PNG'].map((format) =>
              ListTile(
                title: Text(format),
                trailing: _defaultSaveFormat == format ? const Icon(Icons.check, color: Colors.blue) : null,
                onTap: () {
                  setState(() {
                    _defaultSaveFormat = format;
                  });
                  _saveSetting('default_save_format', format);
                  Navigator.pop(context);
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Default save format set to: $format'),
                      backgroundColor: Colors.blue,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}