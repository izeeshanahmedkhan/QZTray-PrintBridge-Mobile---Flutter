import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/qz_certificate_manager.dart';
import '../utils/qz_constants.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final Map<int, bool> _portEnabled = {
    8182: true,
    8283: true,
    8384: true,
    8485: true,
  };
  bool _autoStart = false;
  final QZCertificateManager _certManager = QZCertificateManager();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _autoStart = prefs.getBool('auto_start_server') ?? false;
      // Load port settings
      for (final port in QZConstants.DEFAULT_WS_PORTS) {
        _portEnabled[port] = prefs.getBool('port_$port') ?? true;
      }
    });
  }

  Future<void> _saveAutoStart(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_start_server', value);
  }

  Future<void> _savePortEnabled(int port, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('port_$port', value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Port Configuration',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const Divider(height: 1),
                ...QZConstants.DEFAULT_WS_PORTS.map((port) => SwitchListTile(
                  title: Text('Port $port'),
                  subtitle: const Text('WebSocket port for QZ Tray connections'),
                  value: _portEnabled[port] ?? true,
                  onChanged: (value) async {
                    setState(() {
                      _portEnabled[port] = value;
                    });
                    await _savePortEnabled(port, value);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Port changes require server restart'),
                      ),
                    );
                  },
                )),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Server Settings',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Auto-start Server'),
                  subtitle: const Text('Automatically start server when app launches'),
                  value: _autoStart,
                  onChanged: (value) async {
                    setState(() {
                      _autoStart = value;
                    });
                    await _saveAutoStart(value);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Certificate Management',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  title: const Text('Certificates'),
                  subtitle: const Text('Manage trusted certificates'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    _showCertificatesDialog(context);
                  },
                ),
                ListTile(
                  title: const Text('Clear All Certificates'),
                  subtitle: const Text('Remove all stored certificates'),
                  trailing: const Icon(Icons.delete_outline, color: Colors.red),
                  onTap: () {
                    _clearAllCertificates(context);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'About',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const Divider(height: 1),
                const ListTile(
                  title: Text('Version'),
                  subtitle: Text(QZConstants.VERSION),
                ),
                const ListTile(
                  title: Text('Application Name'),
                  subtitle: Text(QZConstants.ABOUT_TITLE),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showCertificatesDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stored Certificates'),
        content: const Text('Certificate management is automatic on mobile devices. All certificates are auto-approved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _clearAllCertificates(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Certificates'),
        content: const Text('This will remove all stored certificates. Continue?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              _certManager.clearAllCertificates();
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('All certificates cleared'),
                ),
              );
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}




