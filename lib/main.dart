import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:provider/provider.dart';
import 'utils/qz_constants.dart';
import 'providers/qz_server_provider.dart';
import 'screens/settings_screen.dart';
import 'services/qz_background_service.dart';
import 'services/qz_activity_log.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize background service
  final backgroundService = QZBackgroundService();
  await backgroundService.initialize();
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => QZServerProvider(),
      child: MaterialApp(
        title: QZConstants.ABOUT_TITLE,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  bool _discoveringPrinters = false;
  final NetworkInfo _networkInfo = NetworkInfo();
  final QZBackgroundService _backgroundService = QZBackgroundService();
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadIpAddress();
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final provider = Provider.of<QZServerProvider>(context, listen: false);
    
    switch (state) {
      case AppLifecycleState.resumed:
        // App resumed - ensure server is running if it should be
        if (provider.isRunning) {
          debugPrint('App resumed - ensuring server is running');
        }
        break;
      case AppLifecycleState.paused:
        // App paused - background service will handle server
        debugPrint('App paused - background service will maintain server');
        break;
      case AppLifecycleState.inactive:
        // App inactive
        break;
      case AppLifecycleState.detached:
        // App terminated - background service should continue
        debugPrint('App terminated - background service should continue');
        break;
      case AppLifecycleState.hidden:
        break;
    }
  }

  Future<void> _loadIpAddress() async {
    try {
      final wifiIP = await _networkInfo.getWifiIP();
      final provider = Provider.of<QZServerProvider>(context, listen: false);
      provider.setIpAddress(wifiIP);
    } catch (e) {
      debugPrint('Error getting IP address: $e');
    }
  }

  Future<void> _toggleServer() async {
    final provider = Provider.of<QZServerProvider>(context, listen: false);
    if (provider.isRunning) {
      await provider.stopServer();
      await _backgroundService.stop();
    } else {
      await provider.startServer();
      // Optionally start background service when server starts
      // await _backgroundService.start();
    }
  }

  Future<void> _discoverPrinters() async {
    setState(() {
      _discoveringPrinters = true;
    });
    
    try {
      final provider = Provider.of<QZServerProvider>(context, listen: false);
      await provider.discoverPrinters();
    } catch (e) {
      debugPrint('Error discovering printers: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error discovering printers: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _discoveringPrinters = false;
        });
      }
    }
  }

  Future<void> _copyIpAddress(String? ipAddress) async {
    if (ipAddress != null) {
      await Clipboard.setData(ClipboardData(text: ipAddress));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('IP address copied to clipboard')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<QZServerProvider>(
      builder: (context, provider, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Xapner QZ Tray'),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SettingsScreen(),
                    ),
                  );
                },
                tooltip: 'Settings',
              ),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24.0),
                children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Server Status',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              provider.isRunning ? Icons.check_circle : Icons.cancel,
                              color: provider.isRunning ? Colors.green : Colors.red,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              provider.isRunning ? 'Running' : 'Stopped',
                              style: TextStyle(
                                color: provider.isRunning ? Colors.green : Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _toggleServer,
                          icon: Icon(provider.isRunning ? Icons.stop : Icons.play_arrow),
                          label: Text(provider.isRunning ? 'Stop Server' : 'Start Server'),
                        ),
                      ],
                    ),
                  ),
                ),
                if (provider.isRunning) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Connection Info',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          if (provider.ipAddress != null) ...[
                            Row(
                              children: [
                                const Text('IP Address: '),
                                Expanded(
                                  child: Text(
                                    provider.ipAddress!,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.copy),
                                  onPressed: () => _copyIpAddress(provider.ipAddress),
                                  tooltip: 'Copy IP address',
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 8),
                          const Text('Active Ports:'),
                          ...provider.activePorts.map((port) => 
                            Padding(
                              padding: const EdgeInsets.only(left: 16.0, top: 4.0),
                              child: Text('• Port $port'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ChangeNotifierProvider<QZActivityLog>.value(
                    value: QZActivityLog.instance,
                    child: Consumer<QZActivityLog>(
                      builder: (context, log, _) {
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Activity Log',
                                      style: Theme.of(context).textTheme.titleMedium,
                                    ),
                                    TextButton(
                                      onPressed: () => QZActivityLog.instance.clear(),
                                      child: const Text('Clear'),
                                    )
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 140,
                                  child: ListView.builder(
                                    reverse: true,
                                    itemCount: log.entries.length,
                                    itemBuilder: (context, index) {
                                      final revIndex = log.entries.length - 1 - index;
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 2.0),
                                        child: SelectableText(
                                          log.entries[revIndex],
                                          maxLines: 3,
                                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
                                        ),
                                      );
                                    },
                                  ),
                                )
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Printers',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              IconButton(
                                icon: _discoveringPrinters 
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.refresh),
                                onPressed: _discoveringPrinters ? null : _discoverPrinters,
                                tooltip: 'Discover printers',
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (provider.printers.isEmpty)
                            const Text('No printers found. Tap refresh to discover.')
                          else
                            ...provider.printers.map((printer) => 
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4.0),
                                child: Row(
                                  children: [
                                    const Icon(Icons.print, size: 16),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(printer)),
                                  ],
                                ),
                              ),
                            ).toList(),
                        ],
                      ),
                    ),
                  ),
                ],
                Text(
                  'Xapner QZ Tray v${QZConstants.VERSION}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          ),
        );
      },
    );
  }
}

