import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;

  SocketService._internal();

  WebSocketChannel? _channel;
  String? clientId;
  String? currentUsername;

  // Event listeners
  final Map<String, List<Function(dynamic)>> _listeners = {};

  // Configure your server URL here
  // For Android emulator: 'ws://10.0.2.2:3000'
  // For real device: Use machine's IP (e.g., 'ws://10.160.21.33:3000')
  // For iOS simulator: 'ws://localhost:3000'
  static const String serverUrl = 'ws://10.160.21.33:3000';

  bool get isConnected => _channel != null;

  void connect(String username) {
    currentUsername = username;

    try {
      _channel = WebSocketChannel.connect(Uri.parse(serverUrl));
      debugPrint("Connecting to WebSocket: $serverUrl");

      // Listen to incoming messages
      _channel!.stream.listen(
        _onMessage,
        onError: _onError,
        onDone: _onDone,
      );
    } catch (e) {
      debugPrint("WebSocket connection error: $e");
    }
  }

  void _onMessage(dynamic message) {
    try {
      final data = jsonDecode(message as String);
      final type = data['type'] as String;
      final payload = data['payload'];

      debugPrint("Received: $type -> $payload");

      // Handle connection response
      if (type == 'connected') {
        clientId = payload['clientId'];
        debugPrint("Connected with clientId: $clientId");
        // Auto join global after connection
        if (currentUsername != null) {
          _send('join-global', {'username': currentUsername});
        }
      }

      // Notify listeners
      _notifyListeners(type, payload);
    } catch (e) {
      debugPrint("Error parsing message: $e");
    }
  }

  void _onError(dynamic error) {
    debugPrint("WebSocket error: $error");
    _notifyListeners('error', error);
  }

  void _onDone() {
    debugPrint("WebSocket connection closed");
    _notifyListeners('disconnect', null);
    _channel = null;
  }

  // Send message to server
  void _send(String type, Map<String, dynamic> payload) {
    if (_channel != null) {
      final message = jsonEncode({'type': type, 'payload': payload});
      _channel!.sink.add(message);
      debugPrint("Sent: $type -> $payload");
    }
  }

  // Event listener management
  void on(String event, Function(dynamic) callback) {
    _listeners[event] ??= [];
    _listeners[event]!.add(callback);
  }

  void off(String event) {
    _listeners.remove(event);
  }

  void _notifyListeners(String event, dynamic data) {
    final callbacks = _listeners[event];
    if (callbacks != null) {
      for (final callback in callbacks) {
        callback(data);
      }
    }
  }

  // Global Chat Methods
  void sendGlobalMessage(String text) {
    _send('send-global-message', {'text': text});
  }

  void sendTyping() {
    _send('typing-global', {});
  }

  void requestOnlineUsers() {
    _send('get-online-users', {});
  }

  // Private Chat Methods
  void joinPrivate(String targetClientId) {
    _send('join-private', {'targetClientId': targetClientId});
  }

  void sendPrivateMessage(String to, String text) {
    _send('send-private-message', {'to': to, 'text': text});
  }

  void sendPrivateTyping(String to) {
    _send('typing-private', {'to': to});
  }

  void dispose() {
    _channel?.sink.close();
    _channel = null;
    _listeners.clear();
  }
}
