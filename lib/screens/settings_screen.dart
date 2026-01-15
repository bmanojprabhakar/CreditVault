import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_container.dart';
import '../services/platform_cloud_backup_service.dart';
import 'usage_categories_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _biometricEnabled = true;
  bool _notificationsEnabled = true;
  bool _autoLockEnabled = true;
  bool _isBackupLoading = false;
  bool _isSignedIn = false;
  late PlatformCloudBackupService _backupService;

  @override
  void initState() {
    super.initState();
    _backupService = GetIt.instance<PlatformCloudBackupService>();
    _checkSignInStatus();
  }

  Future<void> _checkSignInStatus() async {
    final isSignedIn = await _backupService.isSignedIn();
    if (mounted) {
      setState(() {
        _isSignedIn = isSignedIn;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            _buildHeader(context),
            const SizedBox(height: 32),
            _buildSection(
              'Security',
              [
                _buildSwitchTile(
                  'Biometric Authentication',
                  'Use fingerprint or face ID to access your cards',
                  Icons.fingerprint,
                  _biometricEnabled,
                  (value) => setState(() => _biometricEnabled = value),
                ),
                _buildSwitchTile(
                  'Auto Lock',
                  'Automatically lock the app after 5 minutes',
                  Icons.lock_clock,
                  _autoLockEnabled,
                  (value) => setState(() => _autoLockEnabled = value),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildSection(
              'Notifications',
              [
                _buildSwitchTile(
                  'Push Notifications',
                  'Receive important security alerts',
                  Icons.notifications,
                  _notificationsEnabled,
                  (value) => setState(() => _notificationsEnabled = value),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildSection(
              'Card Management',
              [
                _buildActionTile(
                  'Manage Usage Categories',
                  'Add, edit, or delete card usage categories',
                  Icons.category,
                  () => _showUsageCategoriesScreen(),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildSection(
              'Cloud Backup',
              [
                _buildBackupStatusTile(),
                if (_isSignedIn) ...[
                  _buildActionTile(
                    'Create Backup',
                    'Backup your cards to ${_backupService.serviceName}',
                    Icons.backup,
                    _isBackupLoading ? () {} : () => _createBackup(),
                  ),
                  _buildActionTile(
                    'Restore Backup',
                    'Restore cards from ${_backupService.serviceName}',
                    Icons.restore,
                    _isBackupLoading ? () {} : () => _restoreBackup(),
                  ),
                  _buildActionTile(
                    'Manage Backups',
                    'View and delete existing backups',
                    Icons.cloud_done,
                    _isBackupLoading ? () {} : () => _manageBackups(),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24),
            _buildSection(
              'Data',
              [
                _buildActionTile(
                  'Export Data',
                  'Export your card data securely',
                  Icons.download,
                  () => _exportData(),
                ),
                _buildActionTile(
                  'Import Data',
                  'Import cards from backup file',
                  Icons.upload,
                  () => _importData(),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.primaryBlue,
                AppTheme.accentBlue,
              ],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.settings,
            color: Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Settings',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              Text(
                'Customize your SafePocket experience',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 16),
        GlassContainer(
          padding: const EdgeInsets.all(16),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildSwitchTile(
    String title,
    String subtitle,
    IconData icon,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.primaryBlue.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppTheme.lightGray,
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showUsageCategoriesScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const UsageCategoriesScreen(),
      ),
    );
  }

  Widget _buildBackupStatusTile() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: InkWell(
        onTap: _isSignedIn ? _signOut : _signIn,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (_isSignedIn ? AppTheme.success : AppTheme.mediumGray).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _isSignedIn ? Icons.cloud_done : Icons.cloud_off,
                  color: _isSignedIn ? AppTheme.success : AppTheme.mediumGray,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isSignedIn ? '${_backupService.serviceName} Connected' : 'Connect ${_backupService.serviceName}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    Text(
                      _isSignedIn
                          ? 'Tap to disconnect from ${_backupService.serviceName}'
                          : 'Tap to connect and enable cloud backup',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.7),
                          ),
                    ),
                  ],
                ),
              ),
              if (_isBackupLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              else
                Icon(
                  Icons.chevron_right,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _signIn() async {
    setState(() => _isBackupLoading = true);
    try {
      final success = await _backupService.signIn();
      if (success && mounted) {
        setState(() => _isSignedIn = true);
        _showMessage('Successfully connected to ${_backupService.serviceName}', isSuccess: true);
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Failed to connect to ${_backupService.serviceName}: ${e.toString()}', isSuccess: false);
      }
    } finally {
      if (mounted) {
        setState(() => _isBackupLoading = false);
      }
    }
  }

  Future<void> _signOut() async {
    setState(() => _isBackupLoading = true);
    try {
      await _backupService.signOut();
      if (mounted) {
        setState(() => _isSignedIn = false);
        _showMessage('Disconnected from ${_backupService.serviceName}', isSuccess: true);
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Failed to disconnect: ${e.toString()}', isSuccess: false);
      }
    } finally {
      if (mounted) {
        setState(() => _isBackupLoading = false);
      }
    }
  }

  Future<void> _createBackup() async {
    setState(() => _isBackupLoading = true);
    try {
      await _backupService.createBackup();
      if (mounted) {
        _showMessage('Backup created successfully', isSuccess: true);
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Failed to create backup: ${e.toString()}', isSuccess: false);
      }
    } finally {
      if (mounted) {
        setState(() => _isBackupLoading = false);
      }
    }
  }

  Future<void> _restoreBackup() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Restore Backup', style: TextStyle(color: Colors.white)),
        content: Text(
          'This will replace all your current cards with data from the backup. This action cannot be undone.',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: AppTheme.mediumGray)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              setState(() => _isBackupLoading = true);
              try {
                await _backupService.restoreFromBackup();
                if (mounted) {
                  _showMessage('Backup restored successfully', isSuccess: true);
                }
              } catch (e) {
                if (mounted) {
                  _showMessage('Failed to restore backup: ${e.toString()}', isSuccess: false);
                }
              } finally {
                if (mounted) {
                  setState(() => _isBackupLoading = false);
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }

  Future<void> _manageBackups() async {
    try {
      final backups = await _backupService.listBackups();
      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppTheme.surfaceLight,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Manage Backups', style: TextStyle(color: Colors.white)),
          content: SizedBox(
            width: double.maxFinite,
            child: backups.isEmpty
                ? Text(
                    'No backups found in ${_backupService.serviceName}',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: backups.length,
                    itemBuilder: (context, index) {
                      final backup = backups[index];
                      return ListTile(
                        title: Text(
                          backup['name'] as String,
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                        ),
                        subtitle: Text(
                          'Created: ${backup['createdTime'] ?? 'Unknown'}',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: AppTheme.error),
                          onPressed: () => _deleteBackup(backup['id'] as String, backup['name'] as String),
                        ),
                      );
                    },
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
    } catch (e) {
      if (mounted) {
        _showMessage('Failed to load backups: ${e.toString()}', isSuccess: false);
      }
    }
  }

  Future<void> _deleteBackup(String fileId, String fileName) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Backup', style: TextStyle(color: Colors.white)),
        content: Text(
          'Are you sure you want to delete "$fileName"?',
          style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: AppTheme.mediumGray)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              Navigator.pop(context); // Close manage backups dialog
              try {
                await _backupService.deleteBackup(fileId);
                if (mounted) {
                  _showMessage('Backup deleted successfully', isSuccess: true);
                }
              } catch (e) {
                if (mounted) {
                  _showMessage('Failed to delete backup: ${e.toString()}', isSuccess: false);
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportData() async {
    try {
      setState(() => _isBackupLoading = true);

      // Export data using the unified backup format
      final backupData = await _backupService.exportData();
      final backupJson = json.encode(backupData.toJson());

      // Save to Downloads or Documents directory
      final directory = Platform.isAndroid
          ? Directory('/storage/emulated/0/Download')
          : await getApplicationDocumentsDirectory();

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final exportFile = File('${directory.path}/creditvault_export_$timestamp.cvb');
      await exportFile.writeAsString(backupJson);

      if (mounted) {
        // Show success dialog with file location
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: AppTheme.surfaceLight,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Export Successful', style: TextStyle(color: Colors.white)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Data exported successfully to:',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
                ),
                const SizedBox(height: 8),
                SelectableText(
                  exportFile.path,
                  style: const TextStyle(color: Colors.white, fontFamily: 'monospace'),
                ),
                const SizedBox(height: 16),
                Text(
                  'You can copy this file to another device and import it.',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  // Copy file path to clipboard
                  Clipboard.setData(ClipboardData(text: exportFile.path));
                  Navigator.pop(context);
                  _showMessage('File path copied to clipboard', isSuccess: true);
                },
                child: const Text('Copy Path'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentTeal,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Done'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Failed to export data: ${e.toString()}', isSuccess: false);
      }
    } finally {
      if (mounted) {
        setState(() => _isBackupLoading = false);
      }
    }
  }

  Future<void> _importData() async {
    try {
      // Show file path input dialog
      if (!mounted) return;

      final controller = TextEditingController();
      final filePath = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppTheme.surfaceLight,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Import Data', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Enter the full path to your backup file:',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: Platform.isAndroid
                    ? '/storage/emulated/0/Download/creditvault_export_*.cvb'
                    : '/path/to/creditvault_export_*.cvb',
                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                  filled: true,
                  fillColor: AppTheme.surfaceDark,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              Text(
                'Tip: You can paste the file path from your clipboard',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                // Paste from clipboard
                final clipboardData = await Clipboard.getData('text/plain');
                if (clipboardData?.text != null) {
                  controller.text = clipboardData!.text!;
                }
              },
              child: const Text('Paste'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: TextStyle(color: AppTheme.mediumGray)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentTeal,
                foregroundColor: Colors.white,
              ),
              child: const Text('Import'),
            ),
          ],
        ),
      );

      if (filePath == null || filePath.isEmpty) return;

      final file = File(filePath);
      if (!file.existsSync()) {
        throw Exception('File not found at: $filePath');
      }

      // Show confirmation dialog
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppTheme.surfaceLight,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Confirm Import', style: TextStyle(color: Colors.white)),
          content: Text(
            'This will replace all your current cards with data from the import file. This action cannot be undone.\n\nFile: ${file.path.split('/').last}',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('Cancel', style: TextStyle(color: AppTheme.mediumGray)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Import'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      setState(() => _isBackupLoading = true);

      // Read and parse the file
      final fileContent = await file.readAsString();
      final jsonData = json.decode(fileContent) as Map<String, dynamic>;
      final backupData = BackupData.fromJson(jsonData);

      // Import data using the unified backup format
      await _backupService.importData(backupData);

      if (mounted) {
        _showMessage('Data imported successfully', isSuccess: true);
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Failed to import data: ${e.toString()}', isSuccess: false);
      }
    } finally {
      if (mounted) {
        setState(() => _isBackupLoading = false);
      }
    }
  }

  void _showMessage(String message, {required bool isSuccess}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? AppTheme.success : AppTheme.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

}