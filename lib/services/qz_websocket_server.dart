import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'qz_activity_log.dart';
import 'package:flutter/foundation.dart';
import '../utils/qz_constants.dart';

/// QZ WebSocket Server
/// 
/// Implements HTTP server with WebSocket upgrade support
/// Reference: mobile-app/qztray/src/qz/ws/PrintSocketServer.java
class QZWebSocketServer {
  final List<int> _ports;
  final Map<int, HttpServer> _servers = {};
  final Map<String, WebSocketSession> _sessions = {};
  final StreamController<WebSocketSession> _sessionController = StreamController.broadcast();
  
  Function(WebSocketSession session, String message)? onMessage;
  
  bool _isRunning = false;
  
  QZWebSocketServer(this._ports);
  
  /// Get active ports
  List<int> get activePorts => List.unmodifiable(_servers.keys);
  
  /// Check if server is running
  bool get isRunning => _isRunning;
  
  /// Stream of new sessions
  Stream<WebSocketSession> get onSession => _sessionController.stream;
  
  /// Start the WebSocket server on all configured ports
  Future<void> startServer() async {
    if (_isRunning) {
      debugPrint('Server already running');
      return;
    }
    
    _isRunning = true;
    
    // Start insecure (WS) ports
    for (final port in _ports) {
      try {
        await _startPort(port);
        debugPrint('QZ WebSocket server started on port $port');
        QZActivityLog.instance.add('WS server started on port ' + port.toString());
      } catch (e) {
        debugPrint('Failed to start server on port $port: $e');
        QZActivityLog.instance.add('Failed to start WS on ' + port.toString() + ': ' + e.toString());
        // Continue with other ports
      }
    }

    // Attempt to start secure (WSS) ports if certs are available in app documents directory
    try {
      final securityContext = await _loadSecurityContextIfAvailable();
      if (securityContext != null) {
        for (final port in QZConstants.DEFAULT_WSS_PORTS) {
          try {
            await _startSecurePort(port, securityContext);
            debugPrint('QZ WebSocket secure server (WSS) started on port $port');
            QZActivityLog.instance.add('WSS server started on port ' + port.toString());
          } catch (e) {
            debugPrint('Failed to start secure server on port $port: $e');
            QZActivityLog.instance.add('Failed to start WSS on ' + port.toString() + ': ' + e.toString());
          }
        }
      } else {
        debugPrint('No TLS certificate found. Skipping WSS.');
        QZActivityLog.instance.add('No TLS certificate found. Skipping WSS');
      }
    } catch (e) {
      debugPrint('Error initializing WSS: $e');
      QZActivityLog.instance.add('Error initializing WSS: ' + e.toString());
    }
  }
  
  /// Start server on a specific port
  Future<void> _startPort(int port) async {
    final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    _servers[port] = server;
    
    server.listen((HttpRequest request) async {
      await _handleRequest(request);
    });
  }

  /// Start secure server on a specific port (WSS)
  Future<void> _startSecurePort(int port, SecurityContext context) async {
    final server = await HttpServer.bindSecure(InternetAddress.anyIPv4, port, context);
    _servers[port] = server;
    
    server.listen((HttpRequest request) async {
      await _handleRequest(request);
    });
  }

  /// Load SecurityContext from app documents directory if cert.pem and key.pem exist
  Future<SecurityContext?> _loadSecurityContextIfAvailable() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final certFile = File('${dir.path}/cert.pem');
      final keyFile = File('${dir.path}/key.pem');
      if (await certFile.exists() && await keyFile.exists()) {
        final certBytes = await certFile.readAsBytes();
        final keyBytes = await keyFile.readAsBytes();
        final ctx = SecurityContext();
        ctx.useCertificateChainBytes(certBytes);
        ctx.usePrivateKeyBytes(keyBytes);
        return ctx;
      }
    } catch (e) {
      debugPrint('TLS context load error: $e');
    }
    return null;
  }
  
  /// Handle HTTP request - route to HTTP handler or WebSocket upgrade
  Future<void> _handleRequest(HttpRequest request) async {
    QZActivityLog.instance.add('HTTP ' + request.method + ' ' + request.uri.toString());
    // Check for WebSocket upgrade FIRST (before touching response)
    if (_isWebSocketUpgrade(request)) {
      await _handleWebSocketUpgrade(request);
      return;
    }
    
    // Handle HTTP GET requests
    if (request.method == 'GET') {
      _handleHttpRequest(request);
      return;
    }
    
    // Method not allowed
    request.response
      ..statusCode = HttpStatus.methodNotAllowed
      ..headers.set('Content-Type', 'text/plain')
      ..write('Method not allowed')
      ..close();
  }
  
  /// Check if request is WebSocket upgrade
  bool _isWebSocketUpgrade(HttpRequest request) {
    final connection = request.headers.value('connection')?.toLowerCase();
    final upgrade = request.headers.value('upgrade')?.toLowerCase();
    
    return connection?.contains('upgrade') == true &&
           upgrade == 'websocket' &&
           request.headers.value('sec-websocket-key') != null;
  }
  
  /// Handle WebSocket upgrade
  Future<void> _handleWebSocketUpgrade(HttpRequest request) async {
    try {
      final key = request.headers.value('sec-websocket-key');
      if (key == null) {
        request.response.statusCode = HttpStatus.badRequest;
        await request.response.close();
        return;
      }
      
      // WebSocketTransformer.upgrade() handles all the header responses automatically
      // Upgrade to WebSocket
      final webSocket = await WebSocketTransformer.upgrade(request);
      
      // Create session
      final session = WebSocketSession(
        webSocket: webSocket,
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        remoteAddress: request.connectionInfo?.remoteAddress.address ?? 'unknown',
        port: request.connectionInfo?.localPort ?? 0,
      );
      
      _sessions[session.id] = session;
      _sessionController.add(session);
      
      debugPrint('WebSocket connection established: ${session.id} from ${session.remoteAddress}');
      QZActivityLog.instance.add('WS connected from ' + session.remoteAddress + ' on ' + session.port.toString());
      
      // Handle WebSocket messages
      _handleWebSocketMessages(session);
      
    } catch (e) {
      debugPrint('WebSocket upgrade failed: $e');
      QZActivityLog.instance.add('WebSocket upgrade failed: ' + e.toString());
      try {
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
      } catch (_) {
        // Response may already be closed by WebSocketTransformer
      }
    }
  }
  
  
  /// Handle WebSocket messages
  void _handleWebSocketMessages(WebSocketSession session) {
    session.webSocket.listen(
      (data) {
        if (data is String) {
          _onMessage(session, data);
        } else if (data is List<int>) {
          _onMessage(session, utf8.decode(data));
        }
      },
      onError: (error) {
        debugPrint('WebSocket error for session ${session.id}: $error');
        QZActivityLog.instance.add('WS error: ' + error.toString());
        _closeSession(session);
      },
      onDone: () {
        debugPrint('WebSocket closed for session ${session.id}');
        QZActivityLog.instance.add('WS closed for session ' + session.id);
        _closeSession(session);
      },
      cancelOnError: false,
    );
  }
  
  /// Handle incoming message
  void _onMessage(WebSocketSession session, String message) {
    debugPrint('Received message from ${session.id}: $message');
    if (onMessage != null) {
      onMessage!(session, message);
    }
  }
  
  /// Handle HTTP GET requests
  void _handleHttpRequest(HttpRequest request) {
    final path = request.uri.path;
    
    if (path == '/' || path == '/json') {
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.set('Content-Type', 'application/json')
        ..write(jsonEncode({
          'name': QZConstants.ABOUT_TITLE,
          'version': QZConstants.VERSION,
          'ports': activePorts,
          'securePorts': QZConstants.DEFAULT_WSS_PORTS,
        }))
        ..close();
    } else {
      request.response
        ..statusCode = HttpStatus.notFound
        ..headers.set('Content-Type', 'text/plain')
        ..write('Not found')
        ..close();
    }
  }
  
  /// Close a WebSocket session
  void _closeSession(WebSocketSession session) {
    _sessions.remove(session.id);
    session.webSocket.close();
  }
  
  /// Stop the server
  Future<void> stopServer() async {
    if (!_isRunning) {
      return;
    }
    
    _isRunning = false;
    
    // Close all sessions
    for (final session in _sessions.values) {
      try {
        session.webSocket.close();
      } catch (e) {
        debugPrint('Error closing session ${session.id}: $e');
      }
    }
    _sessions.clear();
    
    // Close all servers
    for (final entry in _servers.entries) {
      try {
        await entry.value.close(force: true);
        debugPrint('Stopped server on port ${entry.key}');
      } catch (e) {
        debugPrint('Error stopping server on port ${entry.key}: $e');
      }
    }
    _servers.clear();
  }
  
  /// Send message to a session
  void sendToSession(String sessionId, String message) {
    final session = _sessions[sessionId];
    if (session != null) {
      session.webSocket.add(message);
    }
  }
  
  /// Get session by ID
  WebSocketSession? getSession(String sessionId) {
    return _sessions[sessionId];
  }
  
  /// Get all sessions
  List<WebSocketSession> get allSessions => List.unmodifiable(_sessions.values);
}

/// WebSocket session
class WebSocketSession {
  final WebSocket webSocket;
  final String id;
  final String remoteAddress;
  final int port;
  
  WebSocketSession({
    required this.webSocket,
    required this.id,
    required this.remoteAddress,
    required this.port,
  });
}

