import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';

/// QZ Raw Print Service
/// 
/// Handles raw byte printing via platform channels (Android/iOS)
/// Sends raw bytes directly to the printer without conversion
class QZRawPrintService {
  static const MethodChannel _channel = MethodChannel('com.xapner.qztray.mobile/rawprint');
  
  /// Print raw bytes to a printer
  /// 
  /// [printerName] - Name of the printer
  /// [bytes] - Raw byte data to print
  /// [jobName] - Optional job name for the print job
  /// 
  /// Returns true if the print job was submitted successfully
  Future<bool> printRaw(
    String printerName,
    Uint8List bytes, {
    String? jobName,
  }) async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      throw PlatformException(
        code: 'NOT_SUPPORTED',
        message: 'Raw printing is only available on Android and iOS',
      );
    }
    
    try {
      final result = await _channel.invokeMethod<bool>(
        'printRaw',
        {
          'printerName': printerName,
          'data': bytes,
          'jobName': jobName ?? 'Xapner QZ Tray Raw Print',
        },
      );
      
      return result ?? false;
    } on PlatformException catch (e) {
      throw Exception('Failed to print raw data: ${e.message}');
    }
  }
  
  /// Check if raw printing is supported on the current platform
  Future<bool> isSupported() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return false;
    }
    
    try {
      final result = await _channel.invokeMethod<bool>('isSupported');
      return result ?? false;
    } catch (e) {
      return false;
    }
  }
}

