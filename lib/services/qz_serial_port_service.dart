import 'dart:io';
import 'package:flutter/services.dart';

/// QZ Serial Port Service
/// 
/// Handles serial port communication via platform channels (Android only)
/// Reference: QZ Tray serial port methods
class QZSerialPortService {
  static const MethodChannel _channel = MethodChannel('com.xapner.qztray.mobile/serial');
  
  /// Find available serial ports
  Future<List<Map<String, dynamic>>> findPorts() async {
    if (!Platform.isAndroid) {
      return [];
    }
    
    try {
      final result = await _channel.invokeMethod<List>('findPorts');
      if (result == null) {
        return [];
      }
      
      return result.cast<Map<dynamic, dynamic>>().map((port) {
        return {
          'port': port['port'] as String? ?? '',
          'description': port['description'] as String? ?? '',
        };
      }).toList();
    } catch (e) {
      throw Exception('Error finding serial ports: $e');
    }
  }
  
  /// Open a serial port
  Future<bool> openPort(String portName, {
    int? baudRate,
    int? dataBits,
    int? stopBits,
    String? parity,
  }) async {
    if (!Platform.isAndroid) {
      throw PlatformException(
        code: 'NOT_SUPPORTED',
        message: 'Serial port access is only available on Android',
      );
    }
    
    try {
      final result = await _channel.invokeMethod<bool>(
        'openPort',
        {
          'port': portName,
          'baudRate': baudRate ?? 9600,
          'dataBits': dataBits ?? 8,
          'stopBits': stopBits ?? 1,
          'parity': parity ?? 'none',
        },
      );
      
      return result ?? false;
    } on PlatformException catch (e) {
      throw Exception('Failed to open port $portName: ${e.message}');
    }
  }
  
  /// Send data to serial port
  Future<void> sendData(String portName, List<int> data) async {
    if (!Platform.isAndroid) {
      throw PlatformException(
        code: 'NOT_SUPPORTED',
        message: 'Serial port access is only available on Android',
      );
    }
    
    try {
      await _channel.invokeMethod<void>(
        'sendData',
        {
          'port': portName,
          'data': data,
        },
      );
    } on PlatformException catch (e) {
      throw Exception('Failed to send data to port $portName: ${e.message}');
    }
  }
  
  /// Close a serial port
  Future<bool> closePort(String portName) async {
    if (!Platform.isAndroid) {
      throw PlatformException(
        code: 'NOT_SUPPORTED',
        message: 'Serial port access is only available on Android',
      );
    }
    
    try {
      final result = await _channel.invokeMethod<bool>(
        'closePort',
        {'port': portName},
      );
      
      return result ?? false;
    } on PlatformException catch (e) {
      throw Exception('Failed to close port $portName: ${e.message}');
    }
  }
  
  /// Check if a port is open
  Future<bool> isPortOpen(String portName) async {
    if (!Platform.isAndroid) {
      return false;
    }
    
    try {
      final result = await _channel.invokeMethod<bool>(
        'isPortOpen',
        {'port': portName},
      );
      
      return result ?? false;
    } catch (e) {
      return false;
    }
  }
}

