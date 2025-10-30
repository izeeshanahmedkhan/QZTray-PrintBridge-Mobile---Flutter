import 'package:flutter/foundation.dart';
import '../models/qz_message.dart';
import '../utils/qz_constants.dart';
import 'qz_websocket_server.dart';
import 'qz_certificate_manager.dart';
import 'qz_activity_log.dart';

/// QZ Message Handler
/// 
/// Handles special messages and routes to message processor
/// Reference: mobile-app/qztray/src/qz/ws/PrintSocketClient.java onMessage()
class QZMessageHandler {
  final QZWebSocketServer server;
  final QZCertificateManager certificateManager;
  Function(WebSocketSession session, QZRequest request)? onProcessMessage;
  
  QZMessageHandler(this.server) 
    : certificateManager = QZCertificateManager() {
    server.onMessage = _handleMessage;
  }
  
  /// Handle incoming WebSocket message
  void _handleMessage(WebSocketSession session, String message) {
    QZActivityLog.instance.add('RX: ' + message);
    // Handle empty message
    if (message.isEmpty || message.trim().isEmpty) {
      debugPrint('Empty message received');
      _sendError(session, null, QZConstants.ERROR_MESSAGE_EMPTY);
      return;
    }
    
    // Handle special messages
    if (message == QZConstants.PROBE_REQUEST) {
      debugPrint('Probe request received');
      QZActivityLog.instance.add('Probe request received');
      try {
        session.webSocket.add(QZConstants.PROBE_RESPONSE);
      } catch (e) {
        debugPrint('Error sending probe response: $e');
      }
      return;
    }
    
    if (message == 'ping') {
      // Keep-alive, no response needed
      debugPrint('Ping received (keep-alive)');
      QZActivityLog.instance.add('Ping received');
      return;
    }
    
    // Parse JSON message
    try {
      final request = QZRequest.fromString(message);
      
      if (!request.isValid) {
        debugPrint('Invalid message format');
        QZActivityLog.instance.add('Invalid message format');
        _sendError(session, request.uid, QZConstants.ERROR_MESSAGE_EMPTY);
        return;
      }
      
      // Handle certificate setup message
      if (request.isCertificateMessage) {
        final cert = request.certificate ?? '';
        final approved = certificateManager.autoApproveCertificate(session.id, cert);
        QZActivityLog.instance.add('Certificate received; auto-approve=' + approved.toString());
        if (approved) {
          sendSuccess(session, request.uid, null);
        } else {
          sendError(session, request.uid, 'Connection blocked by client');
          try {
            session.webSocket.close();
          } catch (e) {
            debugPrint('Error closing session: $e');
          }
        }
        return;
      }
      
      // Route to message processor
      if (onProcessMessage != null) {
        onProcessMessage!(session, request);
      } else {
        debugPrint('No message processor configured');
        QZActivityLog.instance.add('No message processor configured');
      }
    } catch (e) {
      debugPrint('Error parsing message: $e');
      QZActivityLog.instance.add('Error parsing message: ' + e.toString());
      _sendError(session, null, 'Bad JSON: $e');
    }
  }
  
  /// Send error response
  void _sendError(WebSocketSession session, String? uid, String error) {
    final response = QZResponse.error(uid, error);
    try {
      session.webSocket.add(response.toJsonString());
      QZActivityLog.instance.add('TX-ERR: ' + error + (uid != null ? (' uid=' + uid) : ''));
    } catch (e) {
      debugPrint('Error sending error response: $e');
    }
  }
  
  /// Send success response
  void sendSuccess(WebSocketSession session, String? uid, dynamic result) {
    final response = QZResponse.success(uid, result);
    try {
      session.webSocket.add(response.toJsonString());
      QZActivityLog.instance.add('TX-OK: ' + (uid ?? 'no-uid') + ' payload=' + response.toJsonString());
    } catch (e) {
      debugPrint('Error sending success response: $e');
    }
  }
  
  /// Send error response (public)
  void sendError(WebSocketSession session, String? uid, String error) {
    _sendError(session, uid, error);
  }
}

