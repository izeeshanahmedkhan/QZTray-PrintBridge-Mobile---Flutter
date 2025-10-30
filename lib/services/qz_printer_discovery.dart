import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:network_info_plus/network_info_plus.dart';
import '../models/printer_info.dart';

/// QZ Printer Discovery Service
/// 
/// Discovers printers via Bluetooth, WiFi, and USB
/// Reference: mobile-app/qztray/src/qz/printer/PrintServiceMatcher.java
class QZPrinterDiscovery {
  final NetworkInfo _networkInfo = NetworkInfo();
  
  /// Find all printers or filter by query
  Future<List<String>> findPrinters({String? query}) async {
    final printers = <PrinterInfo>[];
    
    try {
      // Discover Bluetooth printers
      printers.addAll(await discoverBluetoothPrinters());
      
      // Discover WiFi/Network printers
      printers.addAll(await discoverNetworkPrinters());
      
      // Discover USB OTG printers (Android only)
      if (Platform.isAndroid) {
        printers.addAll(await discoverUsbPrinters());
      }
      
      // Filter by query if provided
      if (query != null && query.isNotEmpty) {
        printers.retainWhere((p) => p.name.toLowerCase().contains(query.toLowerCase()));
      }
      
      // Return just the names as strings (QZ Tray protocol)
      return printers.map((p) => p.name).toList();
    } catch (e) {
      debugPrint('Error discovering printers: $e');
      return [];
    }
  }
  
  /// Get default printer
  Future<String?> getDefaultPrinter() async {
    final printers = await findPrinters();
    return printers.isNotEmpty ? printers.first : null;
  }
  
  /// Get detailed printer information
  Future<List<Map<String, dynamic>>> getPrinterDetails() async {
    final printers = <PrinterInfo>[];
    
    try {
      printers.addAll(await discoverBluetoothPrinters());
      printers.addAll(await discoverNetworkPrinters());
      if (Platform.isAndroid) {
        printers.addAll(await discoverUsbPrinters());
      }
      
      return printers.map((p) => p.toJson()).toList();
    } catch (e) {
      debugPrint('Error getting printer details: $e');
      return [];
    }
  }
  
  /// Discover Bluetooth printers
  Future<List<PrinterInfo>> discoverBluetoothPrinters() async {
    final printers = <PrinterInfo>[];
    
    try {
      if (!Platform.isAndroid && !Platform.isIOS) {
        return printers;
      }
      
      // Check if Bluetooth is available
      final adapterState = await FlutterBluePlus.adapterState.first.timeout(
        const Duration(seconds: 5),
        onTimeout: () => BluetoothAdapterState.unknown,
      );
      
      if (adapterState != BluetoothAdapterState.on) {
        debugPrint('Bluetooth adapter is not on');
        return printers;
      }
      
      // Get already paired/connected devices
      List<BluetoothDevice> devicesList;
      try {
        devicesList = FlutterBluePlus.connectedDevices;
      } catch (e) {
        debugPrint('Error getting connected devices: $e');
        devicesList = [];
      }
      
      // Also get bonded devices (paired but not necessarily connected)
      try {
        final bondedDevices = await FlutterBluePlus.bondedDevices;
        for (final device in bondedDevices) {
          if (!devicesList.any((d) => d.remoteId == device.remoteId)) {
            devicesList.add(device);
          }
        }
      } catch (e) {
        debugPrint('Error getting bonded devices: $e');
      }
      
      for (final device in devicesList) {
        // Filter for printer-like devices
        if (_isPrinterDevice(device)) {
          printers.add(PrinterInfo(
            name: device.platformName.isNotEmpty ? device.platformName : device.remoteId.str,
            type: 'bluetooth',
            address: device.remoteId.str,
            details: {
              'remoteId': device.remoteId.str,
            },
          ));
        }
      }
      
      debugPrint('Found ${printers.length} Bluetooth printers');
    } catch (e) {
      debugPrint('Error discovering Bluetooth printers: $e');
    }
    
    return printers;
  }
  
  /// Check if device looks like a printer
  bool _isPrinterDevice(BluetoothDevice device) {
    // Check device name for common printer keywords
    final name = device.platformName.toLowerCase();
    final printerKeywords = ['printer', 'print', 'hp', 'canon', 'epson', 'brother', 'xerox', 'ricoh'];
    
    return printerKeywords.any((keyword) => name.contains(keyword));
  }
  
  /// Discover WiFi/Network printers
  Future<List<PrinterInfo>> discoverNetworkPrinters() async {
    final printers = <PrinterInfo>[];
    
    try {
      // Get network information
      final wifiIP = await _networkInfo.getWifiIP();
      
      if (wifiIP == null) {
        debugPrint('No WiFi IP address found');
        return printers;
      }
      
      // Basic TCP scan for common printer port 9100 on /24 subnet
      final parts = wifiIP.split('.');
      if (parts.length != 4) {
        return printers;
      }
      final base = '${parts[0]}.${parts[1]}.${parts[2]}';
      
      // Limit scan to first 50 hosts to keep it fast on mobile
      final hosts = List<String>.generate(50, (i) => '$base.${i + 1}')
          .where((ip) => ip != wifiIP)
          .toList();
      
      for (final host in hosts) {
        try {
          final socket = await Socket.connect(host, 9100, timeout: const Duration(milliseconds: 250));
          socket.destroy();
          printers.add(PrinterInfo(
            name: 'Network Printer ($host:9100)',
            type: 'network',
            address: host,
            details: {
              'port': 9100,
            },
          ));
        } catch (_) {
          // Closed/timeout → not a 9100 listener
        }
      }
      
      debugPrint('Found ${printers.length} network printers');
      
    } catch (e) {
      debugPrint('Error discovering network printers: $e');
    }
    
    return printers;
  }
  
  /// Discover USB OTG printers (Android only)
  Future<List<PrinterInfo>> discoverUsbPrinters() async {
    final printers = <PrinterInfo>[];
    
    if (!Platform.isAndroid) {
      return printers;
    }
    
    try {
      // TODO: Implement USB printer discovery via platform channels
      // This requires Android platform channel implementation
      debugPrint('USB printer discovery requires platform channel implementation');
    } catch (e) {
      debugPrint('Error discovering USB printers: $e');
    }
    
    return printers;
  }
}




