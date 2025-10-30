import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../utils/qz_constants.dart';
import 'qz_websocket_server.dart';
import 'qz_message_handler.dart';
import 'qz_message_processor.dart';

/// QZ Background Service
/// 
/// Keeps WebSocket server running in background
/// Reference: Plan requirement for persistent background operation
class QZBackgroundService {
  static const String _notificationChannelId = 'qz_tray_service';
  static const String _notificationChannelName = 'Xapner QZ Tray Service';
  static const String _notificationChannelDescription = 'Keeps Xapner QZ Tray WebSocket server running';
  
  Future<bool> get isRunning async {
    final service = FlutterBackgroundService();
    return await service.isRunning();
  }
  
  /// Initialize background service
  Future<void> initialize() async {
    final service = FlutterBackgroundService();
    
    // Initialize notification plugin
    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();
    
    // Create notification channel for Android
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      _notificationChannelId,
      _notificationChannelName,
      description: _notificationChannelDescription,
      importance: Importance.low,
    );
    
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
    
    // Configure background service
    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: _onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: _notificationChannelId,
        initialNotificationTitle: QZConstants.ABOUT_TITLE,
        initialNotificationContent: 'Service is running',
        foregroundServiceNotificationId: 1,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: _onStart,
        onBackground: _onStartIos,
      ),
    );
  }
  
  /// iOS background callback
  @pragma('vm:entry-point')
  static Future<bool> _onStartIos(ServiceInstance service) async {
    _onStart(service);
    return true;
  }

  /// Background service entry point
  @pragma('vm:entry-point')
  static void _onStart(ServiceInstance service) async {
    if (service is AndroidServiceInstance) {
      service.on('setAsForeground').listen((event) {
        service.setAsForegroundService();
      });
      
      service.on('setAsBackground').listen((event) {
        service.setAsBackgroundService();
      });
    }
    
    service.on('stopService').listen((event) {
      service.stopSelf();
    });
    
    // Initialize QZ services
    final server = QZWebSocketServer(QZConstants.DEFAULT_WS_PORTS);
    final messageHandler = QZMessageHandler(server);
    QZMessageProcessor(messageHandler, server);
    
    // Start server
    await server.startServer();
    
    debugPrint('QZ Background Service: WebSocket server started');
    
    // Update notification
    if (service is AndroidServiceInstance) {
      service.setForegroundNotificationInfo(
        title: QZConstants.ABOUT_TITLE,
        content: 'WebSocket server running on ports ${server.activePorts.join(", ")}',
      );
    }
    
    // Keep service alive
    service.on('updateNotification').listen((event) {
      if (service is AndroidServiceInstance && event != null) {
        final Map<String, dynamic> data = Map<String, dynamic>.from(event);
        service.setForegroundNotificationInfo(
          title: data['title'] ?? QZConstants.ABOUT_TITLE,
          content: data['content'] ?? 'Service is running',
        );
      }
    });
    
    // Keep the service running
    Timer.periodic(const Duration(seconds: 5), (timer) async {
      if (service is AndroidServiceInstance) {
        // Update notification with active ports
        final ports = server.activePorts;
        if (ports.isNotEmpty) {
          service.setForegroundNotificationInfo(
            title: QZConstants.ABOUT_TITLE,
            content: 'Running on ports: ${ports.join(", ")}',
          );
        }
      }
    });
  }
  
  /// Start background service
  Future<void> start() async {
    final service = FlutterBackgroundService();
    
    if (!await service.isRunning()) {
      await initialize();
      await service.startService();
      debugPrint('QZ Background Service started');
    }
  }
  
  /// Stop background service
  Future<void> stop() async {
    final service = FlutterBackgroundService();
    
    if (await service.isRunning()) {
      service.invoke('stopService');
      debugPrint('QZ Background Service stopped');
    }
  }
  
  /// Update notification content
  Future<void> updateNotification({
    String? title,
    String? content,
  }) async {
    final service = FlutterBackgroundService();
    
    if (await service.isRunning()) {
      service.invoke('updateNotification', {
        'title': title ?? QZConstants.ABOUT_TITLE,
        'content': content ?? 'Service is running',
      });
    }
  }
}

