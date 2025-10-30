import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../models/qz_message.dart';
import '../utils/qz_constants.dart';
import 'qz_websocket_server.dart';
import 'qz_message_handler.dart';
import 'qz_printer_discovery.dart';
import 'qz_print_executor.dart';
import 'qz_serial_port_service.dart';
import 'qz_usb_service.dart';
import 'qz_hid_service.dart';
import 'qz_activity_log.dart';

/// QZ Message Processor
/// 
/// Routes and processes all QZ Tray method calls
/// Reference: mobile-app/qztray/src/qz/ws/PrintSocketClient.java processMessage()
class QZMessageProcessor {
  final QZMessageHandler messageHandler;
  final QZWebSocketServer server;
  final QZPrinterDiscovery printerDiscovery;
  final QZPrintExecutor printExecutor;
  final QZSerialPortService serialPortService;
  final QZUsbService usbService;
  final QZHidService hidService;
  
  QZMessageProcessor(this.messageHandler, this.server) 
    : printerDiscovery = QZPrinterDiscovery(),
      printExecutor = QZPrintExecutor(),
      serialPortService = QZSerialPortService(),
      usbService = QZUsbService(),
      hidService = QZHidService() {
    messageHandler.onProcessMessage = _processMessage;
  }
  
  /// Process incoming message and route to appropriate handler
  Future<void> _processMessage(WebSocketSession session, QZRequest request) async {
    final call = request.call ?? '';
    final uid = request.uid;
    final params = request.params ?? {};
    
    // Handle invalid calls
    if (call.isEmpty) {
      if (uid == null || uid.isEmpty) {
        // Close connection with code 4003 for incompatible version
        try {
          await session.webSocket.close(4003, QZConstants.ERROR_INCOMPATIBLE_VERSION);
        } catch (e) {
          debugPrint('Error closing connection: $e');
        }
      } else {
        messageHandler.sendError(session, uid, QZConstants.ERROR_INVALID_CALL.replaceAll('%s', 'NONE'));
      }
      return;
    }
    
    try {
      QZActivityLog.instance.add('CALL: ' + call + ' params=' + params.toString());
      // Route to appropriate handler
      switch (call) {
        // Legacy probe
        case 'getProgramName':
          messageHandler.sendSuccess(session, uid, QZConstants.ABOUT_TITLE);
          break;
        // Printer Methods
        case 'printers.getDefault':
          await _handlePrintersGetDefault(session, uid, params);
          break;
        case 'printers.find':
          await _handlePrintersFind(session, uid, params);
          break;
        case 'printers.detail':
          await _handlePrintersDetail(session, uid, params);
          break;
        case 'printers.startListening':
          await _handlePrintersStartListening(session, uid, params);
          break;
        case 'printers.stopListening':
          await _handlePrintersStopListening(session, uid, params);
          break;
        case 'printers.getStatus':
          await _handlePrintersGetStatus(session, uid, params);
          break;
        case 'printers.clearQueue':
          await _handlePrintersClearQueue(session, uid, params);
          break;
        case 'print':
          await _handlePrint(session, uid, params);
          break;
        
        // Serial Port Methods
        case 'serial.findPorts':
          await _handleSerialFindPorts(session, uid, params);
          break;
        case 'serial.openPort':
          await _handleSerialOpenPort(session, uid, params);
          break;
        case 'serial.sendData':
          await _handleSerialSendData(session, uid, params);
          break;
        case 'serial.closePort':
          await _handleSerialClosePort(session, uid, params);
          break;
        
        // Socket Methods
        case 'socket.open':
          await _handleSocketOpen(session, uid, params);
          break;
        case 'socket.sendData':
          await _handleSocketSendData(session, uid, params);
          break;
        case 'socket.close':
          await _handleSocketClose(session, uid, params);
          break;
        
        // USB Methods
        case 'usb.listDevices':
          await _handleUsbListDevices(session, uid, params);
          break;
        case 'usb.listInterfaces':
          await _handleUsbListInterfaces(session, uid, params);
          break;
        case 'usb.listEndpoints':
          await _handleUsbListEndpoints(session, uid, params);
          break;
        case 'usb.claimDevice':
          await _handleUsbClaimDevice(session, uid, params);
          break;
        case 'usb.isClaimed':
          await _handleUsbIsClaimed(session, uid, params);
          break;
        case 'usb.sendData':
          await _handleUsbSendData(session, uid, params);
          break;
        case 'usb.readData':
          await _handleUsbReadData(session, uid, params);
          break;
        case 'usb.openStream':
          await _handleUsbOpenStream(session, uid, params);
          break;
        case 'usb.closeStream':
          await _handleUsbCloseStream(session, uid, params);
          break;
        case 'usb.releaseDevice':
          await _handleUsbReleaseDevice(session, uid, params);
          break;
        
        // HID Methods
        case 'hid.listDevices':
          await _handleHidListDevices(session, uid, params);
          break;
        case 'hid.startListening':
          await _handleHidStartListening(session, uid, params);
          break;
        case 'hid.stopListening':
          await _handleHidStopListening(session, uid, params);
          break;
        case 'hid.claimDevice':
          await _handleHidClaimDevice(session, uid, params);
          break;
        case 'hid.isClaimed':
          await _handleHidIsClaimed(session, uid, params);
          break;
        case 'hid.sendData':
          await _handleHidSendData(session, uid, params);
          break;
        case 'hid.readData':
          await _handleHidReadData(session, uid, params);
          break;
        case 'hid.sendFeatureReport':
          await _handleHidSendFeatureReport(session, uid, params);
          break;
        case 'hid.getFeatureReport':
          await _handleHidGetFeatureReport(session, uid, params);
          break;
        case 'hid.openStream':
          await _handleHidOpenStream(session, uid, params);
          break;
        case 'hid.closeStream':
          await _handleHidCloseStream(session, uid, params);
          break;
        case 'hid.releaseDevice':
          await _handleHidReleaseDevice(session, uid, params);
          break;
        
        // File Methods
        case 'file.list':
          await _handleFileList(session, uid, params);
          break;
        case 'file.startListening':
          await _handleFileStartListening(session, uid, params);
          break;
        case 'file.stopListening':
          await _handleFileStopListening(session, uid, params);
          break;
        case 'file.read':
          await _handleFileRead(session, uid, params);
          break;
        case 'file.write':
          await _handleFileWrite(session, uid, params);
          break;
        case 'file.remove':
          await _handleFileRemove(session, uid, params);
          break;
        
        // Networking Methods
        case 'networking.device':
          await _handleNetworkingDevice(session, uid, params);
          break;
        case 'networking.devices':
          await _handleNetworkingDevices(session, uid, params);
          break;
        case 'networking.hostname':
          await _handleNetworkingHostname(session, uid, params);
          break;
        case 'websocket.getNetworkInfo':
          await _handleWebsocketGetNetworkInfo(session, uid, params);
          break;
        
        // System Methods
        case 'getVersion':
          await _handleGetVersion(session, uid, params);
          break;
        case 'websocket.stop':
          await _handleWebsocketStop(session, uid, params);
          break;
        
        default:
          messageHandler.sendError(session, uid, QZConstants.ERROR_INVALID_CALL.replaceAll('%s', call));
          QZActivityLog.instance.add('ERR: invalid call ' + call);
          break;
      }
    } catch (e) {
      debugPrint('Error processing message $call: $e');
      QZActivityLog.instance.add('ERR processing ' + call + ': ' + e.toString());
      messageHandler.sendError(session, uid, 'Error processing request: $e');
    }
  }
  
  // ========== Printer Methods ==========
  
  Future<void> _handlePrintersGetDefault(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      final defaultPrinter = await printerDiscovery.getDefaultPrinter();
      messageHandler.sendSuccess(session, uid, defaultPrinter);
    } catch (e) {
      messageHandler.sendError(session, uid, 'Error getting default printer: $e');
    }
  }
  
  Future<void> _handlePrintersFind(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      final query = params['query'] as String?;
      final printers = await printerDiscovery.findPrinters(query: query);
      
      if (query != null && query.isNotEmpty) {
        // Return single name if query provided (QZ Tray behavior)
        if (printers.isNotEmpty) {
          messageHandler.sendSuccess(session, uid, printers.first);
        } else {
          messageHandler.sendError(session, uid, 'Specified printer could not be found.');
        }
      } else {
        // Return array of all printer names
        messageHandler.sendSuccess(session, uid, printers);
      }
    } catch (e) {
      messageHandler.sendError(session, uid, 'Error finding printers: $e');
    }
  }
  
  Future<void> _handlePrintersDetail(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      final details = await printerDiscovery.getPrinterDetails();
      messageHandler.sendSuccess(session, uid, details);
    } catch (e) {
      messageHandler.sendError(session, uid, 'Error getting printer details: $e');
    }
  }
  
  // Printer status monitoring
  final Map<String, Set<String>> _printerListeners = {}; // sessionId -> Set<printerNames>
  
  Future<void> _handlePrintersStartListening(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      // Store listening session for this printer
      final printerName = params['printerName'] as String?;
      if (printerName != null) {
        _printerListeners.putIfAbsent(session.id, () => <String>{});
        _printerListeners[session.id]!.add(printerName);
        debugPrint('Started listening to printer $printerName for session ${session.id}');
      }
      
      messageHandler.sendSuccess(session, uid, null);
    } catch (e) {
      debugPrint('Error starting printer listener: $e');
      messageHandler.sendError(session, uid, 'Listening failed: $e');
    }
  }
  
  Future<void> _handlePrintersStopListening(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      _printerListeners.remove(session.id);
      debugPrint('Stopped listening to printers for session ${session.id}');
      messageHandler.sendSuccess(session, uid, null);
    } catch (e) {
      debugPrint('Error stopping printer listener: $e');
      messageHandler.sendError(session, uid, 'Error stopping listener: $e');
    }
  }
  
  Future<void> _handlePrintersGetStatus(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!_printerListeners.containsKey(session.id)) {
        messageHandler.sendError(session, uid, 'No printer listeners started for this client.');
        return;
      }
      
      // Get printer names this session is listening to
      final printerNames = _printerListeners[session.id] ?? <String>{};
      
      // Build basic status response for each printer
      // On mobile, we provide basic status since detailed printer status
      // monitoring requires platform-specific implementation
      final statuses = <Map<String, dynamic>>[];
      for (final printerName in printerNames) {
        // Check if printer is still available
        final printers = await printerDiscovery.findPrinters();
        final isAvailable = printers.contains(printerName);
        
        statuses.add({
          'name': printerName,
          'available': isAvailable,
          // Basic status - full implementation would require PrintManager integration
          'status': isAvailable ? 'READY' : 'UNAVAILABLE',
        });
      }
      
      messageHandler.sendSuccess(session, uid, statuses);
    } catch (e) {
      debugPrint('Error getting printer status: $e');
      messageHandler.sendError(session, uid, 'Error getting printer status: $e');
    }
  }
  
  Future<void> _handlePrintersClearQueue(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      final printerName = params['printerName'] as String?;
      if (printerName == null) {
        messageHandler.sendError(session, uid, 'Printer name is required');
        return;
      }
      
      // On mobile, queue clearing is handled by the system's PrintManager
      // Individual print jobs cannot be canceled programmatically after submission
      // The user must cancel through system UI
      debugPrint('Queue clear requested for printer: $printerName');
      debugPrint('Note: On mobile, print queue clearing must be done through system UI');
      
      // Acknowledge request - actual clearing depends on system
      messageHandler.sendSuccess(session, uid, null);
    } catch (e) {
      debugPrint('Error clearing printer queue: $e');
      messageHandler.sendError(session, uid, 'Error clearing queue: $e');
    }
  }
  
  Future<void> _handlePrint(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      // Get printer name from params
      final printerParam = params['printer'];
      String? printerName;
      
      if (printerParam is Map) {
        printerName = printerParam['name'] as String?;
      } else if (printerParam is String) {
        printerName = printerParam;
      }
      
      if (printerName == null || printerName.isEmpty) {
        messageHandler.sendError(session, uid, 'A printer must be specified before printing');
        return;
      }
      
      // Get data array
      final dataArray = params['data'] as List?;
      if (dataArray == null || dataArray.isEmpty) {
        messageHandler.sendError(session, uid, 'Print data array is required');
        return;
      }
      
      // Convert to proper format
      final printData = dataArray.map((item) {
        if (item is Map) {
          return Map<String, dynamic>.from(item);
        }
        return <String, dynamic>{};
      }).toList();
      
      // Get options
      final options = params['options'] as Map<String, dynamic>?;
      
      // Execute print
      await printExecutor.executePrint(printerName, printData, options);
      
      messageHandler.sendSuccess(session, uid, null);
    } catch (e) {
      debugPrint('Print error: $e');
      messageHandler.sendError(session, uid, e.toString());
    }
  }
  
  // ========== Serial Port Methods ==========
  
  Future<void> _handleSerialFindPorts(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        // Serial ports are Android-only
        messageHandler.sendSuccess(session, uid, <Map<String, dynamic>>[]);
        return;
      }
      
      final ports = await serialPortService.findPorts();
      messageHandler.sendSuccess(session, uid, ports);
    } catch (e) {
      debugPrint('Error finding serial ports: $e');
      messageHandler.sendError(session, uid, 'Error finding serial ports: $e');
    }
  }
  
  Future<void> _handleSerialOpenPort(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendError(session, uid, 'Serial port access is only available on Android');
        return;
      }
      
      final portName = params['port'] as String?;
      if (portName == null) {
        messageHandler.sendError(session, uid, 'Port name is required');
        return;
      }
      
      final baudRate = params['baudRate'] as int?;
      final dataBits = params['dataBits'] as int?;
      final stopBits = params['stopBits'] as int?;
      final parity = params['parity'] as String?;
      
      final success = await serialPortService.openPort(
        portName,
        baudRate: baudRate,
        dataBits: dataBits,
        stopBits: stopBits,
        parity: parity,
      );
      
      if (success) {
        messageHandler.sendSuccess(session, uid, null);
      } else {
        messageHandler.sendError(session, uid, 'Failed to open connection to device');
      }
    } catch (e) {
      debugPrint('Error opening serial port: $e');
      messageHandler.sendError(session, uid, 'Failed to open serial port: $e');
    }
  }
  
  Future<void> _handleSerialSendData(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendError(session, uid, 'Serial port access is only available on Android');
        return;
      }
      
      final portName = params['port'] as String?;
      if (portName == null) {
        messageHandler.sendError(session, uid, 'Port name is required');
        return;
      }
      
      // Check if port is open
      final isOpen = await serialPortService.isPortOpen(portName);
      if (!isOpen) {
        messageHandler.sendError(session, uid, 'Serial port [${params['port']}] must be opened first.');
        return;
      }
      
      // Get data array
      final dataArray = params['data'] as List<dynamic>?;
      if (dataArray == null || dataArray.isEmpty) {
        messageHandler.sendError(session, uid, 'Data is required');
        return;
      }
      
      // Convert data to bytes
      final dataBytes = dataArray.map((item) {
        if (item is int) return item;
        if (item is String) return int.tryParse(item) ?? 0;
        return 0;
      }).toList();
      
      await serialPortService.sendData(portName, dataBytes);
      messageHandler.sendSuccess(session, uid, null);
    } catch (e) {
      debugPrint('Error sending serial data: $e');
      messageHandler.sendError(session, uid, 'Failed to send data: $e');
    }
  }
  
  Future<void> _handleSerialClosePort(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendError(session, uid, 'Serial port access is only available on Android');
        return;
      }
      
      final portName = params['port'] as String?;
      if (portName == null) {
        messageHandler.sendError(session, uid, 'Port name is required');
        return;
      }
      
      final isOpen = await serialPortService.isPortOpen(portName);
      if (!isOpen) {
        messageHandler.sendError(session, uid, 'Serial port [${params['port']}] is not open.');
        return;
      }
      
      final success = await serialPortService.closePort(portName);
      if (success) {
        messageHandler.sendSuccess(session, uid, null);
      } else {
        messageHandler.sendError(session, uid, 'Failed to close serial port');
      }
    } catch (e) {
      debugPrint('Error closing serial port: $e');
      messageHandler.sendError(session, uid, 'Failed to close serial port: $e');
    }
  }
  
  // ========== Socket Methods ==========
  
  final Map<String, SocketConnection> _socketConnections = {};
  
  Future<void> _handleSocketOpen(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      final host = params['host'] as String?;
      final port = params['port'] as int?;
      
      if (host == null || port == null) {
        messageHandler.sendError(session, uid, 'Host and port are required');
        return;
      }
      
      final location = '$host:$port';
      
      if (_socketConnections.containsKey(location)) {
        messageHandler.sendError(session, uid, 'Socket [$location] is already open.');
        return;
      }
      
      // Create TCP socket connection
      final socket = await Socket.connect(host, port);
      _socketConnections[location] = SocketConnection(socket: socket);
      
      messageHandler.sendSuccess(session, uid, null);
      debugPrint('Socket opened: $location');
    } catch (e) {
      debugPrint('Error opening socket: $e');
      messageHandler.sendError(session, uid, 'Failed to open socket: $e');
    }
  }
  
  Future<void> _handleSocketSendData(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      final host = params['host'] as String?;
      final port = params['port'] as int?;
      
      if (host == null || port == null) {
        messageHandler.sendError(session, uid, 'Host and port are required');
        return;
      }
      
      final location = '$host:$port';
      final connection = _socketConnections[location];
      
      if (connection == null) {
        messageHandler.sendError(session, uid, 'Socket [$location] is not open.');
        return;
      }
      
      // Get data to send
      final data = params['data'] as String?;
      if (data == null) {
        messageHandler.sendError(session, uid, 'Data is required');
        return;
      }
      
      // Send data
      connection.socket.add(utf8.encode(data));
      
      messageHandler.sendSuccess(session, uid, null);
    } catch (e) {
      debugPrint('Error sending socket data: $e');
      messageHandler.sendError(session, uid, 'Failed to send data: $e');
    }
  }
  
  Future<void> _handleSocketClose(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      final host = params['host'] as String?;
      final port = params['port'] as int?;
      
      if (host == null || port == null) {
        messageHandler.sendError(session, uid, 'Host and port are required');
        return;
      }
      
      final location = '$host:$port';
      final connection = _socketConnections[location];
      
      if (connection == null) {
        messageHandler.sendError(session, uid, 'Socket [$location] is not open.');
        return;
      }
      
      // Close socket
      await connection.socket.close();
      _socketConnections.remove(location);
      
      messageHandler.sendSuccess(session, uid, null);
      debugPrint('Socket closed: $location');
    } catch (e) {
      debugPrint('Error closing socket: $e');
      messageHandler.sendError(session, uid, 'Failed to close socket: $e');
    }
  }
  
  // ========== USB Methods ==========
  
  Future<void> _handleUsbListDevices(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendSuccess(session, uid, <Map<String, dynamic>>[]);
        return;
      }
      
      final devices = await usbService.listDevices();
      messageHandler.sendSuccess(session, uid, devices);
    } catch (e) {
      debugPrint('Error listing USB devices: $e');
      messageHandler.sendError(session, uid, 'Error listing USB devices: $e');
    }
  }
  
  Future<void> _handleUsbListInterfaces(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendSuccess(session, uid, <Map<String, dynamic>>[]);
        return;
      }
      
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      
      if (vendorId == null || productId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID and Product ID are required');
        return;
      }
      
      final interfaces = await usbService.listInterfaces(vendorId, productId);
      messageHandler.sendSuccess(session, uid, interfaces);
    } catch (e) {
      debugPrint('Error listing USB interfaces: $e');
      messageHandler.sendError(session, uid, 'Error listing USB interfaces: $e');
    }
  }
  
  Future<void> _handleUsbListEndpoints(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendSuccess(session, uid, <Map<String, dynamic>>[]);
        return;
      }
      
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      final interfaceId = params['interfaceId'] as int?;
      
      if (vendorId == null || productId == null || interfaceId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID, Product ID, and Interface ID are required');
        return;
      }
      
      final endpoints = await usbService.listEndpoints(vendorId, productId, interfaceId);
      messageHandler.sendSuccess(session, uid, endpoints);
    } catch (e) {
      debugPrint('Error listing USB endpoints: $e');
      messageHandler.sendError(session, uid, 'Error listing USB endpoints: $e');
    }
  }
  
  Future<void> _handleUsbClaimDevice(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendError(session, uid, 'USB device access is only available on Android');
        return;
      }
      
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      final interfaceId = params['interfaceId'] as int? ?? -1;
      
      if (vendorId == null || productId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID and Product ID are required');
        return;
      }
      
      final success = await usbService.claimDevice(vendorId, productId, interfaceId);
      if (success) {
        messageHandler.sendSuccess(session, uid, null);
      } else {
        messageHandler.sendError(session, uid, 'Failed to open connection to device');
      }
    } catch (e) {
      debugPrint('Error claiming USB device: $e');
      messageHandler.sendError(session, uid, 'Failed to open connection to device');
    }
  }
  
  Future<void> _handleUsbIsClaimed(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendSuccess(session, uid, false);
        return;
      }
      
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      
      if (vendorId == null || productId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID and Product ID are required');
        return;
      }
      
      final isClaimed = await usbService.isClaimed(vendorId, productId);
      messageHandler.sendSuccess(session, uid, isClaimed);
    } catch (e) {
      debugPrint('Error checking USB claim status: $e');
      messageHandler.sendError(session, uid, 'Error checking claim status: $e');
    }
  }
  
  Future<void> _handleUsbSendData(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendError(session, uid, 'USB device access is only available on Android');
        return;
      }
      
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      final endpointAddress = params['endpointAddress'] as int?;
      final dataArray = params['data'] as List<dynamic>?;
      
      if (vendorId == null || productId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID and Product ID are required');
        return;
      }
      
      final isClaimed = await usbService.isClaimed(vendorId, productId);
      if (!isClaimed) {
        messageHandler.sendError(session, uid, 'USB Device [v:$vendorId p:$productId] must be claimed first.');
        return;
      }
      
      if (endpointAddress == null || dataArray == null || dataArray.isEmpty) {
        messageHandler.sendError(session, uid, 'Endpoint address and data are required');
        return;
      }
      
      final dataBytes = dataArray.map((item) {
        if (item is int) return item;
        if (item is String) return int.tryParse(item) ?? 0;
        return 0;
      }).toList();
      
      await usbService.sendData(vendorId, productId, endpointAddress, dataBytes);
      messageHandler.sendSuccess(session, uid, null);
    } catch (e) {
      debugPrint('Error sending USB data: $e');
      messageHandler.sendError(session, uid, 'Failed to send data: $e');
    }
  }
  
  Future<void> _handleUsbReadData(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendError(session, uid, 'USB device access is only available on Android');
        return;
      }
      
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      final endpointAddress = params['endpointAddress'] as int?;
      final length = params['length'] as int? ?? 64;
      
      if (vendorId == null || productId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID and Product ID are required');
        return;
      }
      
      final isClaimed = await usbService.isClaimed(vendorId, productId);
      if (!isClaimed) {
        messageHandler.sendError(session, uid, 'USB Device [v:$vendorId p:$productId] must be claimed first.');
        return;
      }
      
      if (endpointAddress == null) {
        messageHandler.sendError(session, uid, 'Endpoint address is required');
        return;
      }
      
      final data = await usbService.readData(vendorId, productId, endpointAddress, length);
      messageHandler.sendSuccess(session, uid, data);
    } catch (e) {
      debugPrint('Error reading USB data: $e');
      messageHandler.sendError(session, uid, 'Failed to read data: $e');
    }
  }
  
  Future<void> _handleUsbOpenStream(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    messageHandler.sendError(session, uid, 'USB streaming not yet implemented');
  }
  
  Future<void> _handleUsbCloseStream(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      
      if (vendorId == null || productId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID and Product ID are required');
        return;
      }
      
      messageHandler.sendError(session, uid, 'USB Device [v:$vendorId p:$productId] is not streaming data.');
    } catch (e) {
      debugPrint('Error closing USB stream: $e');
      messageHandler.sendError(session, uid, 'Failed to close stream: $e');
    }
  }
  
  Future<void> _handleUsbReleaseDevice(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendError(session, uid, 'USB device access is only available on Android');
        return;
      }
      
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      
      if (vendorId == null || productId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID and Product ID are required');
        return;
      }
      
      final isClaimed = await usbService.isClaimed(vendorId, productId);
      if (!isClaimed) {
        messageHandler.sendError(session, uid, 'USB Device [v:$vendorId p:$productId] is not claimed.');
        return;
      }
      
      final success = await usbService.releaseDevice(vendorId, productId);
      if (success) {
        messageHandler.sendSuccess(session, uid, null);
      } else {
        messageHandler.sendError(session, uid, 'Failed to release device');
      }
    } catch (e) {
      debugPrint('Error releasing USB device: $e');
      messageHandler.sendError(session, uid, 'Failed to release device: $e');
    }
  }
  
  // ========== HID Methods ==========
  
  final Set<String> _hidListeningSessions = {};
  
  Future<void> _handleHidListDevices(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendSuccess(session, uid, <Map<String, dynamic>>[]);
        return;
      }
      
      final devices = await hidService.listDevices();
      messageHandler.sendSuccess(session, uid, devices);
    } catch (e) {
      debugPrint('Error listing HID devices: $e');
      messageHandler.sendError(session, uid, 'Error listing HID devices: $e');
    }
  }
  
  Future<void> _handleHidStartListening(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendError(session, uid, 'HID device access is only available on Android');
        return;
      }
      
      if (_hidListeningSessions.contains(session.id)) {
        messageHandler.sendError(session, uid, 'Already listening HID device events');
        return;
      }
      
      await hidService.startListening((event) {
        // TODO: Send HID device event to session
        debugPrint('HID device event: $event');
      });
      
      _hidListeningSessions.add(session.id);
      messageHandler.sendSuccess(session, uid, null);
    } catch (e) {
      debugPrint('Error starting HID listening: $e');
      messageHandler.sendError(session, uid, 'Failed to start listening: $e');
    }
  }
  
  Future<void> _handleHidStopListening(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendError(session, uid, 'HID device access is only available on Android');
        return;
      }
      
      if (!_hidListeningSessions.contains(session.id)) {
        messageHandler.sendError(session, uid, 'Not already listening HID device events');
        return;
      }
      
      await hidService.stopListening();
      _hidListeningSessions.remove(session.id);
      messageHandler.sendSuccess(session, uid, null);
    } catch (e) {
      debugPrint('Error stopping HID listening: $e');
      messageHandler.sendError(session, uid, 'Failed to stop listening: $e');
    }
  }
  
  Future<void> _handleHidClaimDevice(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendError(session, uid, 'HID device access is only available on Android');
        return;
      }
      
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      final interfaceId = params['interfaceId'] as int? ?? -1;
      
      if (vendorId == null || productId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID and Product ID are required');
        return;
      }
      
      final success = await hidService.claimDevice(vendorId, productId, interfaceId);
      if (success) {
        messageHandler.sendSuccess(session, uid, null);
      } else {
        messageHandler.sendError(session, uid, 'Failed to open connection to device');
      }
    } catch (e) {
      debugPrint('Error claiming HID device: $e');
      messageHandler.sendError(session, uid, 'Failed to open connection to device');
    }
  }
  
  Future<void> _handleHidIsClaimed(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendSuccess(session, uid, false);
        return;
      }
      
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      
      if (vendorId == null || productId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID and Product ID are required');
        return;
      }
      
      final isClaimed = await hidService.isClaimed(vendorId, productId);
      messageHandler.sendSuccess(session, uid, isClaimed);
    } catch (e) {
      debugPrint('Error checking HID claim status: $e');
      messageHandler.sendError(session, uid, 'Error checking claim status: $e');
    }
  }
  
  Future<void> _handleHidSendData(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendError(session, uid, 'HID device access is only available on Android');
        return;
      }
      
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      final dataArray = params['data'] as List<dynamic>?;
      
      if (vendorId == null || productId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID and Product ID are required');
        return;
      }
      
      final isClaimed = await hidService.isClaimed(vendorId, productId);
      if (!isClaimed) {
        messageHandler.sendError(session, uid, 'HID Device [v:$vendorId p:$productId] must be claimed first.');
        return;
      }
      
      if (dataArray == null || dataArray.isEmpty) {
        messageHandler.sendError(session, uid, 'Data is required');
        return;
      }
      
      final dataBytes = dataArray.map((item) {
        if (item is int) return item;
        if (item is String) return int.tryParse(item) ?? 0;
        return 0;
      }).toList();
      
      await hidService.sendData(vendorId, productId, dataBytes);
      messageHandler.sendSuccess(session, uid, null);
    } catch (e) {
      debugPrint('Error sending HID data: $e');
      messageHandler.sendError(session, uid, 'Failed to send data: $e');
    }
  }
  
  Future<void> _handleHidReadData(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendError(session, uid, 'HID device access is only available on Android');
        return;
      }
      
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      final length = params['length'] as int? ?? 64;
      
      if (vendorId == null || productId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID and Product ID are required');
        return;
      }
      
      final isClaimed = await hidService.isClaimed(vendorId, productId);
      if (!isClaimed) {
        messageHandler.sendError(session, uid, 'HID Device [v:$vendorId p:$productId] must be claimed first.');
        return;
      }
      
      final data = await hidService.readData(vendorId, productId, length);
      messageHandler.sendSuccess(session, uid, data);
    } catch (e) {
      debugPrint('Error reading HID data: $e');
      messageHandler.sendError(session, uid, 'Failed to read data: $e');
    }
  }
  
  Future<void> _handleHidSendFeatureReport(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendError(session, uid, 'HID device access is only available on Android');
        return;
      }
      
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      final reportId = params['reportId'] as int? ?? 0;
      final dataArray = params['data'] as List<dynamic>?;
      
      if (vendorId == null || productId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID and Product ID are required');
        return;
      }
      
      final isClaimed = await hidService.isClaimed(vendorId, productId);
      if (!isClaimed) {
        messageHandler.sendError(session, uid, 'HID Device [v:$vendorId p:$productId] must be claimed first.');
        return;
      }
      
      if (dataArray == null || dataArray.isEmpty) {
        messageHandler.sendError(session, uid, 'Data is required');
        return;
      }
      
      final dataBytes = dataArray.map((item) {
        if (item is int) return item;
        if (item is String) return int.tryParse(item) ?? 0;
        return 0;
      }).toList();
      
      await hidService.sendFeatureReport(vendorId, productId, reportId, dataBytes);
      messageHandler.sendSuccess(session, uid, null);
    } catch (e) {
      debugPrint('Error sending HID feature report: $e');
      messageHandler.sendError(session, uid, 'Failed to send feature report: $e');
    }
  }
  
  Future<void> _handleHidGetFeatureReport(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendError(session, uid, 'HID device access is only available on Android');
        return;
      }
      
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      final reportId = params['reportId'] as int? ?? 0;
      final length = params['length'] as int? ?? 64;
      
      if (vendorId == null || productId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID and Product ID are required');
        return;
      }
      
      final isClaimed = await hidService.isClaimed(vendorId, productId);
      if (!isClaimed) {
        messageHandler.sendError(session, uid, 'HID Device [v:$vendorId p:$productId] must be claimed first.');
        return;
      }
      
      final data = await hidService.getFeatureReport(vendorId, productId, reportId, length);
      messageHandler.sendSuccess(session, uid, data);
    } catch (e) {
      debugPrint('Error getting HID feature report: $e');
      messageHandler.sendError(session, uid, 'Failed to get feature report: $e');
    }
  }
  
  Future<void> _handleHidOpenStream(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    messageHandler.sendError(session, uid, 'HID streaming not yet implemented');
  }
  
  Future<void> _handleHidCloseStream(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      
      if (vendorId == null || productId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID and Product ID are required');
        return;
      }
      
      messageHandler.sendError(session, uid, 'HID Device [v:$vendorId p:$productId] is not streaming data.');
    } catch (e) {
      debugPrint('Error closing HID stream: $e');
      messageHandler.sendError(session, uid, 'Failed to close stream: $e');
    }
  }
  
  Future<void> _handleHidReleaseDevice(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      if (!Platform.isAndroid) {
        messageHandler.sendError(session, uid, 'HID device access is only available on Android');
        return;
      }
      
      final vendorId = params['vendorId'] as int?;
      final productId = params['productId'] as int?;
      
      if (vendorId == null || productId == null) {
        messageHandler.sendError(session, uid, 'Vendor ID and Product ID are required');
        return;
      }
      
      final isClaimed = await hidService.isClaimed(vendorId, productId);
      if (!isClaimed) {
        messageHandler.sendError(session, uid, 'HID Device [v:$vendorId p:$productId] is not claimed.');
        return;
      }
      
      final success = await hidService.releaseDevice(vendorId, productId);
      if (success) {
        messageHandler.sendSuccess(session, uid, null);
      } else {
        messageHandler.sendError(session, uid, 'Failed to release device');
      }
    } catch (e) {
      debugPrint('Error releasing HID device: $e');
      messageHandler.sendError(session, uid, 'Failed to release device: $e');
    }
  }
  
  // ========== File Methods ==========
  
  /// Get allowed directories for file operations (sandboxed on mobile)
  Future<Directory> _getAllowedDirectory() async {
    // Use app's document directory for file operations
    final appDocDir = await getApplicationDocumentsDirectory();
    return appDocDir;
  }
  
  /// Resolve path relative to allowed directory
  Future<File?> _resolveFilePath(String? pathParam) async {
    if (pathParam == null || pathParam.isEmpty) {
      return null;
    }
    
    final allowedDir = await _getAllowedDirectory();
    final path = pathParam.replaceAll('\\', '/'); // Normalize separators
    
    // Prevent directory traversal attacks
    if (path.contains('..')) {
      return null;
    }
    
    // Remove leading slash if present
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    
    return File('${allowedDir.path}/$cleanPath');
  }
  
  Future<void> _handleFileList(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      final pathParam = params['path'] as String?;
      
      if (pathParam == null || pathParam.isEmpty) {
        messageHandler.sendError(session, uid, 'Path is required');
        return;
      }
      
      final file = await _resolveFilePath(pathParam);
      if (file == null) {
        messageHandler.sendError(session, uid, 'Invalid path');
        return;
      }
      
      if (!await file.exists()) {
        messageHandler.sendError(session, uid, 'Path does not exist');
        return;
      }
      
      final fileStat = await file.stat();
      if (fileStat.type != FileSystemEntityType.directory) {
        messageHandler.sendError(session, uid, 'Path is not a directory');
        return;
      }
      
      final directory = Directory(file.path);
      final entries = await directory.list().toList();
      final fileNames = entries
          .whereType<File>()
          .map((entity) => entity.path.split('/').last)
          .toList();
      
      messageHandler.sendSuccess(session, uid, fileNames);
    } catch (e) {
      debugPrint('Error listing files: $e');
      messageHandler.sendError(session, uid, 'Error listing files: $e');
    }
  }
  
  Future<void> _handleFileStartListening(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    // File system watching is not supported on mobile platforms
    // Mobile apps run in sandboxed environments and cannot monitor file system changes
    // outside their own app directories reliably
    messageHandler.sendError(session, uid, 'File system watching is not supported on mobile platforms');
  }
  
  Future<void> _handleFileStopListening(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    // File system watching is not supported on mobile platforms
    messageHandler.sendError(session, uid, 'File system watching is not supported on mobile platforms');
  }
  
  Future<void> _handleFileRead(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      final pathParam = params['path'] as String?;
      if (pathParam == null || pathParam.isEmpty) {
        messageHandler.sendError(session, uid, 'Path is required');
        return;
      }
      
      final file = await _resolveFilePath(pathParam);
      if (file == null) {
        messageHandler.sendError(session, uid, 'Invalid path');
        return;
      }
      
      if (!await file.exists()) {
        messageHandler.sendError(session, uid, 'Path does not exist');
        return;
      }
      
      final content = await file.readAsString();
      
      // Return content as base64 encoded string (QZ Tray format)
      final bytes = utf8.encode(content);
      final base64Content = base64Encode(bytes);
      
      messageHandler.sendSuccess(session, uid, base64Content);
    } catch (e) {
      debugPrint('Error reading file: $e');
      messageHandler.sendError(session, uid, 'Error reading file: $e');
    }
  }
  
  Future<void> _handleFileWrite(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      final pathParam = params['path'] as String?;
      if (pathParam == null || pathParam.isEmpty) {
        messageHandler.sendError(session, uid, 'Path is required');
        return;
      }
      
      final file = await _resolveFilePath(pathParam);
      if (file == null) {
        messageHandler.sendError(session, uid, 'Invalid path');
        return;
      }
      
      // Get data to write
      final data = params['data'] as String?;
      if (data == null) {
        messageHandler.sendError(session, uid, 'Data is required');
        return;
      }
      
      // Ensure parent directory exists
      final parentDir = file.parent;
      if (!await parentDir.exists()) {
        await parentDir.create(recursive: true);
      }
      
      // Write data
      await file.writeAsString(data);
      
      messageHandler.sendSuccess(session, uid, null);
    } catch (e) {
      debugPrint('Error writing file: $e');
      messageHandler.sendError(session, uid, 'Error writing file: $e');
    }
  }
  
  Future<void> _handleFileRemove(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      final pathParam = params['path'] as String?;
      if (pathParam == null || pathParam.isEmpty) {
        messageHandler.sendError(session, uid, 'Path is required');
        return;
      }
      
      final file = await _resolveFilePath(pathParam);
      if (file == null) {
        messageHandler.sendError(session, uid, 'Invalid path');
        return;
      }
      
      if (!await file.exists()) {
        messageHandler.sendError(session, uid, 'Path does not exist');
        return;
      }
      
      await file.delete();
      
      messageHandler.sendSuccess(session, uid, null);
    } catch (e) {
      debugPrint('Error removing file: $e');
      messageHandler.sendError(session, uid, 'Error removing file: $e');
    }
  }
  
  // ========== Networking Methods ==========
  
  Future<void> _handleNetworkingDevice(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      // Get primary network interface
      final interfaces = await NetworkInterface.list(
        includeLinkLocal: false,
        type: InternetAddressType.IPv4,
      );
      
      if (interfaces.isEmpty) {
        messageHandler.sendError(session, uid, 'Unable to determine primary network device');
        return;
      }
      
      // Get first active interface
      final primaryInterface = interfaces.firstWhere(
        (interface) => interface.addresses.isNotEmpty,
        orElse: () => interfaces.first,
      );
      
      final ip = primaryInterface.addresses.first.address;
      final device = {
        'name': primaryInterface.name,
        'ip': ip,
        'ipv4': ip,
      };
      
      messageHandler.sendSuccess(session, uid, device);
    } catch (e) {
      debugPrint('Error getting network device: $e');
      messageHandler.sendError(session, uid, 'Unable to determine primary network device: $e');
    }
  }
  
  Future<void> _handleNetworkingDevices(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      final interfaces = await NetworkInterface.list(
        includeLinkLocal: false,
        type: InternetAddressType.IPv4,
      );
      
      final devices = interfaces.map((interface) {
        final addresses = interface.addresses.map((addr) => addr.address).toList();
        return {
          'name': interface.name,
          'ips': addresses,
          'ipv4': addresses.isNotEmpty ? addresses.first : null,
        };
      }).toList();
      
      messageHandler.sendSuccess(session, uid, devices);
    } catch (e) {
      debugPrint('Error getting network devices: $e');
      messageHandler.sendSuccess(session, uid, <Map<String, dynamic>>[]);
    }
  }
  
  Future<void> _handleNetworkingHostname(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    try {
      // Get hostname from platform
      final hostname = Platform.localHostname;
      messageHandler.sendSuccess(session, uid, hostname.isNotEmpty ? hostname : 'localhost');
    } catch (e) {
      messageHandler.sendSuccess(session, uid, 'localhost');
    }
  }
  
  Future<void> _handleWebsocketGetNetworkInfo(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    // Legacy network info - same as networking.device
    await _handleNetworkingDevice(session, uid, params);
  }
  
  // ========== System Methods ==========
  
  Future<void> _handleGetVersion(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
      messageHandler.sendSuccess(session, uid, QZConstants.VERSION);
      QZActivityLog.instance.add('OK getVersion -> ' + QZConstants.VERSION);
  }
  
  Future<void> _handleWebsocketStop(WebSocketSession session, String? uid, Map<String, dynamic> params) async {
    // Stop WebSocket server
    await server.stopServer();
    messageHandler.sendSuccess(session, uid, null);
  }
}

/// Socket connection wrapper
class SocketConnection {
  final Socket socket;
  
  SocketConnection({required this.socket});
}

