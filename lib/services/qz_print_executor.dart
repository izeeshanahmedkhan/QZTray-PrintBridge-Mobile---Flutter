import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'dart:typed_data';
import 'package:printing/printing.dart';
import 'qz_raw_print_service.dart';

/// QZ Print Executor
/// 
/// Handles print execution for raw, PDF, HTML, and image types
/// Reference: mobile-app/qztray/src/qz/utils/PrintingUtilities.java
class QZPrintExecutor {
  final QZRawPrintService _rawPrintService = QZRawPrintService();
  /// Process print request
  /// 
  /// Params structure:
  /// {
  ///   "printer": { "name": "PrinterName", ... },
  ///   "data": [
  ///     {
  ///       "type": "raw|pdf|html|image",
  ///       "format": "plain|base64|hex",
  ///       "data": "content...",
  ///       "flavor": "plain|gzip"
  ///     }
  ///   ],
  ///   "options": { "copies": 1, "jobName": "Job Name" }
  /// }
  Future<void> executePrint(
    String printerName,
    List<Map<String, dynamic>> dataArray,
    Map<String, dynamic>? options,
  ) async {
    if (dataArray.isEmpty) {
      throw Exception('Print data array is empty');
    }
    
    final firstData = dataArray.first;
    final type = _getPrintType(firstData);
    
    debugPrint('Executing print job to $printerName, type: $type');
    
    try {
      switch (type) {
        case PrintType.raw:
          await _printRaw(printerName, dataArray, options);
          break;
        case PrintType.pdf:
          await _printPdf(printerName, dataArray, options);
          break;
        case PrintType.html:
          await _printHtml(printerName, dataArray, options);
          break;
        case PrintType.image:
          await _printImage(printerName, dataArray, options);
          break;
      }
      debugPrint('Print job completed successfully');
    } catch (e) {
      debugPrint('Print job failed: $e');
      rethrow;
    }
  }
  
  /// Get print type from data object
  PrintType _getPrintType(Map<String, dynamic> data) {
    final typeStr = (data['type'] as String? ?? 'raw').toLowerCase();
    switch (typeStr) {
      case 'pdf':
        return PrintType.pdf;
      case 'html':
        return PrintType.html;
      case 'image':
        return PrintType.image;
      case 'raw':
      default:
        return PrintType.raw;
    }
  }
  
  /// Convert data string to bytes based on format
  Uint8List _convertDataToBytes(Map<String, dynamic> dataItem) {
    final dataStr = dataItem['data'] as String? ?? '';
    final format = (dataItem['format'] as String? ?? 'plain').toLowerCase();
    final flavor = (dataItem['flavor'] as String? ?? 'plain').toLowerCase();
    
    // Handle gzip compression
    if (flavor == 'gzip') {
      Uint8List compressedBytes;
      switch (format) {
        case 'base64':
          compressedBytes = base64Decode(dataStr);
          break;
        case 'hex':
          compressedBytes = _hexStringToBytes(dataStr);
          break;
        case 'plain':
        default:
          // For plain format with gzip, expect base64-encoded gzip data
          compressedBytes = base64Decode(dataStr);
          break;
      }
      // Decompress gzip data
      final decompressed = gzip.decode(compressedBytes);
      return Uint8List.fromList(decompressed);
    }
    
    switch (format) {
      case 'base64':
        return base64Decode(dataStr);
      case 'hex':
        return _hexStringToBytes(dataStr);
      case 'plain':
      default:
        return Uint8List.fromList(utf8.encode(dataStr));
    }
  }
  
  /// Convert hex string to bytes
  Uint8List _hexStringToBytes(String hexString) {
    final cleanHex = hexString.replaceAll(RegExp(r'[^0-9A-Fa-f]'), '');
    final bytes = <int>[];
    for (int i = 0; i < cleanHex.length; i += 2) {
      if (i + 1 < cleanHex.length) {
        bytes.add(int.parse(cleanHex.substring(i, i + 2), radix: 16));
      }
    }
    return Uint8List.fromList(bytes);
  }
  
  /// Print raw data
  /// 
  /// Sends raw bytes directly to the printer via platform channels
  Future<void> _printRaw(
    String printerName,
    List<Map<String, dynamic>> dataArray,
    Map<String, dynamic>? options,
  ) async {
    // Combine all raw data items into single byte array
    final allBytes = <int>[];
    for (final dataItem in dataArray) {
      final bytes = _convertDataToBytes(dataItem);
      allBytes.addAll(bytes);
    }
    
    final bytes = Uint8List.fromList(allBytes);
    
    // Try raw printing via platform channel first
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        final isSupported = await _rawPrintService.isSupported();
        if (isSupported) {
          final success = await _rawPrintService.printRaw(
            printerName,
            bytes,
            jobName: options?['jobName'] as String? ?? 'Xapner QZ Tray Raw Print',
          );
          
          if (success) {
            debugPrint('Raw print completed successfully via platform channel');
            return;
          }
        }
      } catch (e) {
        debugPrint('Raw print via platform channel failed: $e, falling back to PDF conversion');
        // Fall through to PDF conversion fallback
      }
    }
    
    // Fallback: Attempt to convert raw bytes to a printable format
    try {
      // Try to interpret as text if possible, otherwise show error
      final textContent = utf8.decode(bytes, allowMalformed: true);
      
      // Use printing package's text printing capability
      // Note: This is a fallback - true raw printing uses platform channels
      // Escape HTML special characters instead of URI encoding
      final escapedContent = textContent
          .replaceAll('&', '&amp;')
          .replaceAll('<', '&lt;')
          .replaceAll('>', '&gt;')
          .replaceAll('"', '&quot;')
          .replaceAll("'", '&#39;');
      
      await Printing.layoutPdf(
        onLayout: (format) {
          return Printing.convertHtml(
            format: format,
            html: '''
              <html>
                <body style="font-family: monospace; white-space: pre-wrap;">
                  $escapedContent
                </body>
              </html>
            ''',
          );
        },
        name: options?['jobName'] as String? ?? 'QZ Tray Raw Print',
      );
      
      debugPrint('Raw print completed (converted to text format as fallback)');
    } catch (e) {
      debugPrint('Raw print error: $e');
      throw Exception('Raw printing failed: $e');
    }
  }
  
  /// Print PDF
  Future<void> _printPdf(
    String printerName,
    List<Map<String, dynamic>> dataArray,
    Map<String, dynamic>? options,
  ) async {
    // Get PDF bytes from data array
    final pdfBytes = _convertDataToBytes(dataArray.first);
    
    // Use Flutter printing package
    try {
      final jobName = options?['jobName'] as String? ?? 'QZ Tray Print';
      
      // Print PDF using Flutter printing package
      await Printing.layoutPdf(
        onLayout: (format) => Future.value(pdfBytes),
        name: jobName,
      );
    } catch (e) {
      debugPrint('PDF print error: $e');
      throw Exception('PDF printing failed: $e');
    }
  }
  
  /// Print HTML
  Future<void> _printHtml(
    String printerName,
    List<Map<String, dynamic>> dataArray,
    Map<String, dynamic>? options,
  ) async {
    // Get HTML content
    final htmlContent = dataArray.first['data'] as String? ?? '';
    
    // Convert HTML to PDF then print
    try {
      await Printing.layoutPdf(
        onLayout: (format) {
          // Convert HTML to PDF using printing package
          return Printing.convertHtml(
            format: format,
            html: htmlContent,
          );
        },
        name: options?['jobName'] as String? ?? 'Xapner QZ Tray Print',
      );
    } catch (e) {
      debugPrint('HTML print error: $e');
      throw Exception('HTML printing failed: $e');
    }
  }
  
  /// Print image
  Future<void> _printImage(
    String printerName,
    List<Map<String, dynamic>> dataArray,
    Map<String, dynamic>? options,
  ) async {
    // Get image bytes
    final imageBytes = _convertDataToBytes(dataArray.first);
    
    // Convert image to PDF then print
    try {
      await Printing.layoutPdf(
        onLayout: (format) {
          // Create PDF from image
          return Printing.convertHtml(
            format: format,
            html: '''
              <html>
                <body style="margin: 0; padding: 0;">
                  <img src="data:image/png;base64,${base64Encode(imageBytes)}" style="width: 100%;" />
                </body>
              </html>
            ''',
          );
        },
        name: options?['jobName'] as String? ?? 'Xapner QZ Tray Print',
      );
    } catch (e) {
      debugPrint('Image print error: $e');
      throw Exception('Image printing failed: $e');
    }
  }
}

/// Print type enumeration
enum PrintType {
  raw,
  pdf,
  html,
  image,
}

