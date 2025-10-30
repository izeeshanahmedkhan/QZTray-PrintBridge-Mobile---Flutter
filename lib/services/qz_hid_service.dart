import 'dart:io';
import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import 'package:flutter/services.dart';

/// QZ HID Service
/// 
/// Handles HID device communication via platform channels (Android only)
/// Reference: QZ Tray HID methods
class QZHidService {
  static const MethodChannel _channel = MethodChannel('com.xapner.qztray.mobile/hid');
  
  /// List HID devices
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
          'usagePage': device['usagePage'] as int? ?? 0,
          'usage': device['usage'] as int? ?? 0,
        };
      }).toList();
    } catch (e) {
      throw Exception('Error listing HID devices: $e');
    }
  }
  
  /// Start listening for HID device events
  Future<void> startListening(Function(Map<String, dynamic>) onDeviceEvent) async {
    if (!Platform.isAndroid) {
      throw PlatformException(
        code: 'NOT_SUPPORTED',
        message: 'HID device access is only available on Android',
      );
    }
    
    // TODO: Implement event channel for streaming device events
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onDeviceEvent') {
        final data = call.arguments as Map<dynamic, dynamic>;
        onDeviceEvent(Map<String, dynamic>.from(data));
      }
    });
    
    try {
      await _channel.invokeMethod<void>('startListening');
    } on PlatformException catch (e) {
      throw Exception('Failed to start HID listening: ${e.message}');
    }
  }
  
  /// Stop listening for HID device events
  Future<void> stopListening() async {
    if (!Platform.isAndroid) {
      return;
    }
    
    try {
      await _channel.invokeMethod<void>('stopListening');
    } catch (e) {
      debugPrint('Error stopping HID listening: $e');
    }
  }
  
  /// Claim a HID device
  Future<bool> claimDevice(int vendorId, int productId, [int interfaceId = -1]) async {
    if (!Platform.isAndroid) {
      throw PlatformException(
        code: 'NOT_SUPPORTED',
        message: 'HID device access is only available on Android',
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
      throw Exception('Failed to claim HID device: ${e.message}');
    }
  }
  
  /// Check if HID device is claimed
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
  
  /// Send data to HID device
  Future<void> sendData(int vendorId, int productId, List<int> data) async {
    if (!Platform.isAndroid) {
      throw PlatformException(
        code: 'NOT_SUPPORTED',
        message: 'HID device access is only available on Android',
      );
    }
    
    try {
      await _channel.invokeMethod<void>(
        'sendData',
        {
          'vendorId': vendorId,
          'productId': productId,
          'data': Uint8List.fromList(data),
        },
      );
    } on PlatformException catch (e) {
      throw Exception('Failed to send data to HID device: ${e.message}');
    }
  }
  
  /// Read data from HID device
  Future<List<int>> readData(int vendorId, int productId, int length) async {
    if (!Platform.isAndroid) {
      throw PlatformException(
        code: 'NOT_SUPPORTED',
        message: 'HID device access is only available on Android',
      );
    }
    
    try {
      final result = await _channel.invokeMethod<List<int>>(
        'readData',
        {
          'vendorId': vendorId,
          'productId': productId,
          'length': length,
        },
      );
      
      return result ?? [];
    } on PlatformException catch (e) {
      throw Exception('Failed to read data from HID device: ${e.message}');
    }
  }
  
  /// Send HID feature report
  Future<void> sendFeatureReport(int vendorId, int productId, int reportId, List<int> data) async {
    if (!Platform.isAndroid) {
      throw PlatformException(
        code: 'NOT_SUPPORTED',
        message: 'HID device access is only available on Android',
      );
    }
    
    try {
      await _channel.invokeMethod<void>(
        'sendFeatureReport',
        {
          'vendorId': vendorId,
          'productId': productId,
          'reportId': reportId,
          'data': Uint8List.fromList(data),
        },
      );
    } on PlatformException catch (e) {
      throw Exception('Failed to send HID feature report: ${e.message}');
    }
  }
  
  /// Get HID feature report
  Future<List<int>> getFeatureReport(int vendorId, int productId, int reportId, int length) async {
    if (!Platform.isAndroid) {
      throw PlatformException(
        code: 'NOT_SUPPORTED',
        message: 'HID device access is only available on Android',
      );
    }
    
    try {
      final result = await _channel.invokeMethod<List<int>>(
        'getFeatureReport',
        {
          'vendorId': vendorId,
          'productId': productId,
          'reportId': reportId,
          'length': length,
        },
      );
      
      return result ?? [];
    } on PlatformException catch (e) {
      throw Exception('Failed to get HID feature report: ${e.message}');
    }
  }
  
  /// Release HID device
  Future<bool> releaseDevice(int vendorId, int productId) async {
    if (!Platform.isAndroid) {
      throw PlatformException(
        code: 'NOT_SUPPORTED',
        message: 'HID device access is only available on Android',
      );
    }
    
    try {
      final result = await _channel.invokeMethod<bool>(
        'releaseDevice',
        {'vendorId': vendorId, 'productId': productId},
      );
      
      return result ?? false;
    } on PlatformException catch (e) {
      throw Exception('Failed to release HID device: ${e.message}');
    }
  }
}

