import 'dart:io';
import 'package:flutter/services.dart';
import 'dart:typed_data';

/// QZ USB Service
/// 
/// Handles USB device communication via platform channels (Android only)
/// Reference: QZ Tray USB methods
class QZUsbService {
  static const MethodChannel _channel = MethodChannel('com.xapner.qztray.mobile/usb');
  
  /// List USB devices
  Future<List<Map<String, dynamic>>> listDevices() async {
    if (!Platform.isAndroid) {
      return [];
    }
    
    try {
      final result = await _channel.invokeMethod<List>('listDevices');
      if (result == null) {
        return [];
      }
      
      return result.cast<Map<dynamic, dynamic>>().map((device) {
        return {
          'vendorId': device['vendorId'] as int? ?? 0,
          'productId': device['productId'] as int? ?? 0,
          'manufacturer': device['manufacturer'] as String? ?? '',
          'product': device['product'] as String? ?? '',
          'serialNumber': device['serialNumber'] as String? ?? '',
        };
      }).toList();
    } catch (e) {
      throw Exception('Error listing USB devices: $e');
    }
  }
  
  /// List USB interfaces for a device
  Future<List<Map<String, dynamic>>> listInterfaces(int vendorId, int productId) async {
    if (!Platform.isAndroid) {
      return [];
    }
    
    try {
      final result = await _channel.invokeMethod<List>(
        'listInterfaces',
        {'vendorId': vendorId, 'productId': productId},
      );
      
      if (result == null) {
        return [];
      }
      
      return result.cast<Map<dynamic, dynamic>>().map((interface) {
        return {
          'id': interface['id'] as int? ?? 0,
          'interfaceClass': interface['interfaceClass'] as int? ?? 0,
          'interfaceSubclass': interface['interfaceSubclass'] as int? ?? 0,
        };
      }).toList();
    } catch (e) {
      throw Exception('Error listing USB interfaces: $e');
    }
  }
  
  /// List USB endpoints for a device interface
  Future<List<Map<String, dynamic>>> listEndpoints(int vendorId, int productId, int interfaceId) async {
    if (!Platform.isAndroid) {
      return [];
    }
    
    try {
      final result = await _channel.invokeMethod<List>(
        'listEndpoints',
        {
          'vendorId': vendorId,
          'productId': productId,
          'interfaceId': interfaceId,
        },
      );
      
      if (result == null) {
        return [];
      }
      
      return result.cast<Map<dynamic, dynamic>>().map((endpoint) {
        return {
          'address': endpoint['address'] as int? ?? 0,
          'type': endpoint['type'] as int? ?? 0,
          'maxPacketSize': endpoint['maxPacketSize'] as int? ?? 0,
          'interval': endpoint['interval'] as int? ?? 0,
        };
      }).toList();
    } catch (e) {
      throw Exception('Error listing USB endpoints: $e');
    }
  }
  
  /// Claim a USB device
  Future<bool> claimDevice(int vendorId, int productId, [int interfaceId = -1]) async {
    if (!Platform.isAndroid) {
      throw PlatformException(
        code: 'NOT_SUPPORTED',
        message: 'USB device access is only available on Android',
      );
    }
    
    try {
      final result = await _channel.invokeMethod<bool>(
        'claimDevice',
        {
          'vendorId': vendorId,
          'productId': productId,
          'interfaceId': interfaceId,
        },
      );
      
      return result ?? false;
    } on PlatformException catch (e) {
      throw Exception('Failed to claim USB device: ${e.message}');
    }
  }
  
  /// Check if USB device is claimed
  Future<bool> isClaimed(int vendorId, int productId) async {
    if (!Platform.isAndroid) {
      return false;
    }
    
    try {
      final result = await _channel.invokeMethod<bool>(
        'isClaimed',
        {'vendorId': vendorId, 'productId': productId},
      );
      
      return result ?? false;
    } catch (e) {
      return false;
    }
  }
  
  /// Send data to USB device
  Future<void> sendData(int vendorId, int productId, int endpointAddress, List<int> data) async {
    if (!Platform.isAndroid) {
      throw PlatformException(
        code: 'NOT_SUPPORTED',
        message: 'USB device access is only available on Android',
      );
    }
    
    try {
      await _channel.invokeMethod<void>(
        'sendData',
        {
          'vendorId': vendorId,
          'productId': productId,
          'endpointAddress': endpointAddress,
          'data': Uint8List.fromList(data),
        },
      );
    } on PlatformException catch (e) {
      throw Exception('Failed to send data to USB device: ${e.message}');
    }
  }
  
  /// Read data from USB device
  Future<List<int>> readData(int vendorId, int productId, int endpointAddress, int length) async {
    if (!Platform.isAndroid) {
      throw PlatformException(
        code: 'NOT_SUPPORTED',
        message: 'USB device access is only available on Android',
      );
    }
    
    try {
      final result = await _channel.invokeMethod<List<int>>(
        'readData',
        {
          'vendorId': vendorId,
          'productId': productId,
          'endpointAddress': endpointAddress,
          'length': length,
        },
      );
      
      return result ?? [];
    } on PlatformException catch (e) {
      throw Exception('Failed to read data from USB device: ${e.message}');
    }
  }
  
  /// Release USB device
  Future<bool> releaseDevice(int vendorId, int productId) async {
    if (!Platform.isAndroid) {
      throw PlatformException(
        code: 'NOT_SUPPORTED',
        message: 'USB device access is only available on Android',
      );
    }
    
    try {
      final result = await _channel.invokeMethod<bool>(
        'releaseDevice',
        {'vendorId': vendorId, 'productId': productId},
      );
      
      return result ?? false;
    } on PlatformException catch (e) {
      throw Exception('Failed to release USB device: ${e.message}');
    }
  }
}


