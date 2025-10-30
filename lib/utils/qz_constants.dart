/// QZ Tray Constants
/// 
/// This file contains constants matching the QZ Tray Constants.java file exactly
/// Reference: mobile-app/qztray/src/qz/common/Constants.java
class QZConstants {
  // Xapner QZ Tray Title
  static const String ABOUT_TITLE = "Xapner QZ Tray";
  
  // Version
  static const String VERSION = "1.0.0-mobile";
  
  // Probe messages
  static const String PROBE_REQUEST = "getProgramName";
  static const String PROBE_RESPONSE = "Xapner QZ Tray";
  
  // WebSocket Ports - Secure (WSS)
  static const List<int> DEFAULT_WSS_PORTS = [8181, 8282, 8383, 8484];
  
  // WebSocket Ports - Insecure (WS) - Used by default on mobile
  static const List<int> DEFAULT_WS_PORTS = [8182, 8283, 8384, 8485];
  
  // Signature validation period: 15 minutes in milliseconds
  static const int VALID_SIGNING_PERIOD = 15 * 60 * 1000;
  
  // Error messages
  static const String ERROR_MESSAGE_EMPTY = "Message is empty";
  static const String ERROR_INVALID_CALL = "Invalid function call: %s";
  static const String ERROR_INCOMPATIBLE_VERSION = "Connected to incompatible QZ Tray version";
  
  // Close code for incompatible versions
  static const int CLOSE_CODE_INCOMPATIBLE = 4003;
}




