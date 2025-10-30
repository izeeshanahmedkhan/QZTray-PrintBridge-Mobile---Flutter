import 'package:flutter/foundation.dart';
import '../services/qz_websocket_server.dart';
import '../services/qz_message_handler.dart';
import '../services/qz_message_processor.dart';
import '../services/qz_printer_discovery.dart';
import '../utils/qz_constants.dart';
import '../services/qz_activity_log.dart';

/// QZ Server Provider
/// 
/// Manages WebSocket server state using Provider pattern
class QZServerProvider with ChangeNotifier {
  QZWebSocketServer? _server;
  QZMessageHandler? _messageHandler;
  QZMessageProcessor? _messageProcessor;
  QZPrinterDiscovery? _printerDiscovery;
  
  bool _isRunning = false;
  List<int> _activePorts = [];
  String? _ipAddress;
  List<String> _printers = [];
  
  bool get isRunning => _isRunning;
  List<int> get activePorts => List.unmodifiable(_activePorts);
  String? get ipAddress => _ipAddress;
  List<String> get printers => List.unmodifiable(_printers);
  
  QZServerProvider() {
    _initialize();
  }
  
  void _initialize() {
    _server = QZWebSocketServer(QZConstants.DEFAULT_WS_PORTS);
    _messageHandler = QZMessageHandler(_server!);
    _messageProcessor = QZMessageProcessor(_messageHandler!, _server!);
    _printerDiscovery = QZPrinterDiscovery();
  }
  
  Future<void> startServer() async {
    if (_server == null) return;
    
    await _server!.startServer();
    _isRunning = _server!.isRunning;
    _activePorts = _server!.activePorts;
    QZActivityLog.instance.add('Server started; ports=' + _activePorts.join(', '));
    notifyListeners();
  }
  
  Future<void> stopServer() async {
    if (_server == null) return;
    
    await _server!.stopServer();
    _isRunning = false;
    _activePorts = [];
    QZActivityLog.instance.add('Server stopped');
    notifyListeners();
  }
  
  Future<void> discoverPrinters() async {
    if (_printerDiscovery == null) return;
    
    try {
      final printers = await _printerDiscovery!.findPrinters();
      _printers = printers;
      notifyListeners();
    } catch (e) {
      debugPrint('Error discovering printers: $e');
    }
  }
  
  void setIpAddress(String? ip) {
    _ipAddress = ip;
    notifyListeners();
  }
  
  QZWebSocketServer? get server => _server;
  QZMessageProcessor? get messageProcessor => _messageProcessor;
}




