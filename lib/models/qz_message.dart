import 'dart:convert';

/// QZ Request Message Model
/// 
/// Represents a request message from QZ Tray client
/// Reference: mobile-app/qztray/src/qz/ws/PrintSocketClient.java
class QZRequest {
  final String? call;
  final String? uid;
  final int? timestamp;
  final Map<String, dynamic>? params;
  final String? certificate;
  final String? signature;
  final String? signAlgorithm;
  final Map<String, dynamic>? position;

  QZRequest({
    this.call,
    this.uid,
    this.timestamp,
    this.params,
    this.certificate,
    this.signature,
    this.signAlgorithm,
    this.position,
  });

  /// Create QZRequest from JSON string
  factory QZRequest.fromJson(Map<String, dynamic> json) {
    return QZRequest(
      call: json['call'] as String?,
      uid: json['uid'] as String?,
      timestamp: json['timestamp'] as int?,
      params: json['params'] as Map<String, dynamic>?,
      certificate: json['certificate'] as String?,
      signature: json['signature'] as String?,
      signAlgorithm: json['signAlgorithm'] as String?,
      position: json['position'] as Map<String, dynamic>?,
    );
  }

  /// Parse QZRequest from JSON string
  factory QZRequest.fromString(String jsonString) {
    final json = jsonDecode(jsonString) as Map<String, dynamic>;
    return QZRequest.fromJson(json);
  }

  /// Convert to JSON map
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (call != null) map['call'] = call;
    if (uid != null) map['uid'] = uid;
    if (timestamp != null) map['timestamp'] = timestamp;
    if (params != null) map['params'] = params;
    if (certificate != null) map['certificate'] = certificate;
    if (signature != null) map['signature'] = signature;
    if (signAlgorithm != null) map['signAlgorithm'] = signAlgorithm;
    if (position != null) map['position'] = position;
    return map;
  }

  /// Check if this is a certificate setup message
  bool get isCertificateMessage {
    return certificate != null && call == null;
  }

  /// Check if message has required fields
  bool get isValid {
    return call != null || certificate != null;
  }
}

/// QZ Response Message Model
/// 
/// Represents a response message to QZ Tray client
/// Reference: mobile-app/qztray/src/qz/ws/PrintSocketClient.java sendResult/sendError
class QZResponse {
  final String? uid;
  final dynamic result;
  final String? error;

  QZResponse({
    this.uid,
    this.result,
    this.error,
  });

  /// Create success response
  factory QZResponse.success(String? uid, dynamic result) {
    return QZResponse(
      uid: uid,
      result: result,
      error: null,
    );
  }

  /// Create error response
  factory QZResponse.error(String? uid, String error) {
    return QZResponse(
      uid: uid,
      result: null,
      error: error,
    );
  }

  /// Convert to JSON string
  String toJsonString() {
    return jsonEncode(toJson());
  }

  /// Convert to JSON map
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (uid != null) map['uid'] = uid;
    if (error != null) {
      map['error'] = error;
    } else {
      map['result'] = result;
    }
    return map;
  }

  /// Check if this is an error response
  bool get isError => error != null;

  /// Check if this is a success response
  bool get isSuccess => error == null;
}




