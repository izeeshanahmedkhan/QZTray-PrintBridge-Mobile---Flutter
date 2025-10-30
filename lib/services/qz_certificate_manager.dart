import 'package:flutter/foundation.dart';
import '../utils/qz_constants.dart';

/// QZ Certificate Manager
/// 
/// Handles certificate storage and auto-approval for mobile
/// Reference: mobile-app/qztray/src/qz/ws/PrintSocketClient.java lines 128-149
class QZCertificateManager {
  final Map<String, String> _sessionCertificates = {};
  
  /// Store certificate for a session
  void storeCertificate(String sessionId, String certificate) {
    _sessionCertificates[sessionId] = certificate;
    debugPrint('Certificate stored for session: $sessionId');
  }
  
  /// Get certificate for a session
  String? getCertificate(String sessionId) {
    return _sessionCertificates[sessionId];
  }
  
  /// Check if session has certificate
  bool hasCertificate(String sessionId) {
    return _sessionCertificates.containsKey(sessionId);
  }
  
  /// Auto-approve certificate (always returns true for mobile)
  /// On mobile, we auto-approve all certificates without user dialogs
  bool autoApproveCertificate(String sessionId, String certificate) {
    storeCertificate(sessionId, certificate);
    return true; // Always approve on mobile
  }
  
  /// Clear certificate for a session
  void clearCertificate(String sessionId) {
    _sessionCertificates.remove(sessionId);
    debugPrint('Certificate cleared for session: $sessionId');
  }
  
  /// Clear all certificates
  void clearAllCertificates() {
    _sessionCertificates.clear();
    debugPrint('All certificates cleared');
  }
  
  /// Validate timestamp is within valid signing period
  bool isValidTimestamp(int timestamp) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final diff = (now - timestamp).abs();
    return diff <= QZConstants.VALID_SIGNING_PERIOD;
  }
  
  /// Check if signature timestamp is valid (within 15 minutes)
  bool validateRequestTimestamp(int? timestamp) {
    if (timestamp == null) return false;
    return isValidTimestamp(timestamp);
  }
}




