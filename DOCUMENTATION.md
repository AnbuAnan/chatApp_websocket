# ChatApp Frontend Documentation

## Overview
A real-time chat application built with Flutter, featuring global chat and private 1-to-1 messaging using **raw WebSocket** communication.

---

## Tech Stack

| Technology | Version | Purpose |
|------------|---------|---------|
| Flutter | 3.10.7+ | UI Framework |
| Dart | 3.10.7+ | Programming Language |
| web_socket_channel | 3.0.1 | Raw WebSocket communication |
| flutter_screenutil | 5.9.3 | Responsive UI scaling |

---

## Project Structure

```
lib/
├── main.dart                      # App entry point & theme configuration
├── screens/
│   ├── login_screen.dart          # Username entry & connection
│   ├── home_screen.dart           # Navigation hub (Chats & Users tabs)
│   ├── chat_screen.dart           # Global chat interface
│   └── private_chat_screen.dart   # 1-to-1 private chat
└── services/
    └── socket_service.dart        # WebSocket client wrapper (Singleton)
```

---

## WebSocket Architecture

### Connection Protocol

This app uses **raw WebSocket** instead of Socket.IO. All communication follows a custom JSON protocol:

```json
{
  "type": "event-name",
  "payload": { /* event data */ }
}
```

### Why Raw WebSocket?

| Feature | Socket.IO | Raw WebSocket (This App) |
|---------|-----------|--------------------------|
| Protocol | Custom with fallbacks | Standard WebSocket |
| Bundle Size | Larger | Minimal |
| Complexity | More features | Simple & lightweight |
| Control | Abstracted | Full control |
| Rooms | Built-in | Manual implementation |

---

## Services Layer

### `SocketService` (Singleton Pattern)

Manages all WebSocket communication with the backend.

```dart
class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;

  WebSocketChannel? _channel;
  String? clientId;
  String? currentUsername;
  final Map<String, List<Function(dynamic)>> _listeners = {};
}
```

### Connection Management

```dart
// Server URL Configuration
static const String serverUrl = 'ws://10.160.21.33:3000';

// For Android emulator: 'ws://10.0.2.2:3000'
// For iOS simulator: 'ws://localhost:3000'
// For real device: Use machine's IP address
```

### Methods

| Method | Purpose |
|--------|---------|
| `connect(username)` | Connect to WebSocket server |
| `on(event, callback)` | Register event listener |
| `off(event)` | Remove event listener |
| `sendGlobalMessage(text)` | Send message to global chat |
| `sendTyping()` | Emit typing indicator (global) |
| `requestOnlineUsers()` | Request current online users list |
| `joinPrivate(targetClientId)` | Join a private chat room |
| `sendPrivateMessage(to, text)` | Send private message |
| `sendPrivateTyping(to)` | Emit typing indicator (private) |
| `dispose()` | Close WebSocket connection |

### Event Listener System

Custom implementation to mimic Socket.IO's event system:

```dart
// Register a listener
socketService.on("receive-global-message", (data) {
  print("Message received: $data");
});

// Remove a listener
socketService.off("receive-global-message");
```

### Internal Message Handling

```dart
// Sending messages
void _send(String type, Map<String, dynamic> payload) {
  if (_channel != null) {
    final message = jsonEncode({'type': type, 'payload': payload});
    _channel!.sink.add(message);
  }
}

// Receiving messages
void _onMessage(dynamic message) {
  final data = jsonDecode(message as String);
  final type = data['type'] as String;
  final payload = data['payload'];
  _notifyListeners(type, payload);
}
```

---

## Screens Layer

### Login Screen (`login_screen.dart`)
- Entry point for users
- Collects username via text field
- Initiates WebSocket connection
- Navigates to Home Screen on success

### Home Screen (`home_screen.dart`)
- Bottom navigation with 2 tabs:
  - **Chats Tab**: Shows Global Chat card + placeholder for private conversations
  - **Users Tab**: Lists all online users with option to start private chat
- Listens for `online-users` event to update user list

### Chat Screen (`chat_screen.dart`)
- Global chat interface
- Displays horizontal list of online users at top
- Message list with bubbles (sent/received styling)
- Typing indicator with animated dots
- Text input with send button
- Events: `receive-global-message`, `online-users`, `typing-global`

### Private Chat Screen (`private_chat_screen.dart`)
- 1-to-1 conversation interface
- Shows target user info in AppBar with online status
- Message bubbles with timestamps
- Typing indicator
- Joins private room on init via `joinPrivate(targetClientId)`
- Events: `receive-private-message`, `typing-private`

---

## WebSocket Events

### Message Protocol

All messages are JSON with this structure:
```json
{
  "type": "event-name",
  "payload": { /* data */ }
}
```

### Client → Server Events

| Event Type | Payload | When Sent |
|------------|---------|-----------|
| `join-global` | `{username}` | Auto-sent after connection |
| `send-global-message` | `{text}` | User sends global message |
| `typing-global` | `{}` | User typing in global chat |
| `get-online-users` | `{}` | Request users list |
| `join-private` | `{targetClientId}` | Opening private chat |
| `send-private-message` | `{to, text}` | User sends private message |
| `typing-private` | `{to}` | User typing in private chat |

### Server → Client Events

| Event Type | Payload | Handler Action |
|------------|---------|----------------|
| `connected` | `{clientId}` | Store client ID, auto join global |
| `online-users` | `[{username, clientId}]` | Update online users list |
| `receive-global-message` | `{sender, text, time}` | Add message to chat |
| `typing-global` | `{username}` | Show typing indicator |
| `receive-private-message` | `{sender, text, time, from}` | Add to private messages |
| `typing-private` | `{from, username}` | Show typing indicator |

---

## Connection Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                      CONNECTION SEQUENCE                         │
└─────────────────────────────────────────────────────────────────┘

  FLUTTER APP                                    NODE.JS SERVER
  ───────────                                    ──────────────
       │                                               │
  [1]  │  WebSocketChannel.connect(serverUrl)          │
       │ ──────────────────────────────────────────────>
       │                                               │
       │                              [Server accepts] │
       │                              [Generates ID]   │
       │                                               │
  [2]  │  {type: "connected", payload: {clientId}}     │
       │ <──────────────────────────────────────────────
       │                                               │
       │  [Store clientId locally]                     │
       │                                               │
  [3]  │  {type: "join-global", payload: {username}}   │
       │ ──────────────────────────────────────────────>
       │                                               │
       │                     [Add user to global room] │
       │                     [Broadcast online users]  │
       │                                               │
  [4]  │  {type: "online-users", payload: [...]}       │
       │ <──────────────────────────────────────────────
       │                                               │
       │  [Update UI with online users]                │
       │                                               │
```

---

## App Flow Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                         APP STARTUP                              │
│                                                                  │
│  main.dart                                                       │
│  ├── ScreenUtilInit (responsive setup)                          │
│  ├── MaterialApp (theme configuration)                          │
│  └── LoginScreen (initial route)                                │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                       LOGIN SCREEN                               │
│                                                                  │
│  1. User enters username                                         │
│  2. Taps "Join Chat"                                            │
│  3. SocketService().connect(username) called                     │
│     ├── Creates WebSocket connection                             │
│     ├── Listens to stream for messages                          │
│     └── On "connected": auto-sends "join-global"                │
│  4. Navigate to HomeScreen                                       │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                        HOME SCREEN                               │
│                                                                  │
│  initState:                                                      │
│  └── socketService.on("online-users", callback)                 │
│                                                                  │
│  dispose:                                                        │
│  └── socketService.off("online-users")                          │
│                                                                  │
│  Chats Tab:                                                      │
│  └── Global Chat Card → Navigate to ChatScreen                  │
│                                                                  │
│  Users Tab:                                                      │
│  └── List online users → Tap to open PrivateChatScreen          │
└─────────────────────────────────────────────────────────────────┘
                              │
              ┌───────────────┴───────────────┐
              ▼                               ▼
┌─────────────────────────┐     ┌─────────────────────────┐
│      CHAT SCREEN        │     │   PRIVATE CHAT SCREEN   │
│      (Global)           │     │      (1-to-1)           │
│                         │     │                         │
│ initState:              │     │ initState:              │
│ ├── on("receive-global- │     │ ├── on("receive-private-│
│ │     message", ...)    │     │ │     message", ...)    │
│ ├── on("online-users",  │     │ ├── on("typing-private",│
│ │     ...)              │     │ │     ...)              │
│ ├── on("typing-global", │     │ └── joinPrivate(id)     │
│ │     ...)              │     │                         │
│ └── requestOnlineUsers()│     │ dispose:                │
│                         │     │ ├── off("receive-       │
│ dispose:                │     │ │     private-message") │
│ ├── off("receive-global-│     │ └── off("typing-        │
│ │     message")         │     │       private")         │
│ ├── off("online-users") │     │                         │
│ └── off("typing-global")│     │ Actions:                │
│                         │     │ ├── sendPrivateMessage()│
│ Actions:                │     │ └── sendPrivateTyping() │
│ ├── sendGlobalMessage() │     └─────────────────────────┘
│ └── sendTyping()        │
└─────────────────────────┘
```

---

## Helpers & Utilities

### 1. ScreenUtil Extensions

Used for responsive design across different screen sizes.

| Extension | Purpose | Example |
|-----------|---------|---------|
| `.w` | Width scaling | `16.w` → 16 logical pixels width |
| `.h` | Height scaling | `16.h` → 16 logical pixels height |
| `.r` | Radius scaling | `12.r` → 12 radius |
| `.sp` | Font size scaling | `14.sp` → 14 scaled font |
| `.sw` | Screen width percentage | `0.7.sw` → 70% of screen width |

### 2. Theme Configuration

Material 3 theming with ColorScheme:
```dart
ColorScheme.fromSeed(
  seedColor: Color(0xFF6C63FF),  // Purple theme
  brightness: Brightness.light,
)
```

### 3. Time Formatter

```dart
String _formatTime(dynamic time) {
  try {
    final dateTime = time is String ? DateTime.parse(time) : DateTime.now();
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  } catch (e) {
    return '';
  }
}
```

---

## UI Components

### Message Bubble
```
┌──────────────────────────┐
│ Sender Name (if group)   │  ← Only for received messages
│ Message text here        │
│                    12:34 │  ← Timestamp
└──────────────────────────┘
```

### Online User Avatar
```
    ┌─────┐
    │  A  │  ← First letter of username
    └─────┘
       ●     ← Green online indicator
   Username
```

### Typing Indicator
```
● ● ●  John is typing...
```

---

## State Management

Using **StatefulWidget** with `setState()` for simplicity.

Each screen manages its own state:
- `messages` - List of chat messages
- `onlineUsers` - List of online users
- `typingUser` - Current typing indicator text
- `_mounted` / `mounted` - Flag to prevent setState after dispose

---

## Configuration

### Server URL
Located in `socket_service.dart`:
```dart
static const String serverUrl = 'ws://10.160.21.33:3000';

// For Android emulator: 'ws://10.0.2.2:3000'
// For iOS simulator: 'ws://localhost:3000'
// For real device: Use machine's IP address
```

### Design Size (ScreenUtil)
```dart
ScreenUtilInit(
  designSize: const Size(375, 812),  // iPhone X
  minTextAdapt: true,
  splitScreenMode: true,
)
```

---

## Error Handling

### WebSocket Connection
```dart
_channel!.stream.listen(
  _onMessage,
  onError: (error) {
    debugPrint("WebSocket error: $error");
    _notifyListeners('error', error);
  },
  onDone: () {
    debugPrint("WebSocket connection closed");
    _notifyListeners('disconnect', null);
    _channel = null;
  },
);
```

### Widget Lifecycle
```dart
@override
void dispose() {
  controller.dispose();
  scrollController.dispose();
  socketService.off("receive-global-message");
  socketService.off("online-users");
  socketService.off("typing-global");
  super.dispose();
}

// In listeners - use mounted check:
if (mounted && data != null) {
  setState(() { ... });
}
```

---

## Key Differences from Socket.IO Version

| Aspect | Socket.IO | WebSocket (Current) |
|--------|-----------|---------------------|
| Package | `socket_io_client` | `web_socket_channel` |
| Connection | `IO.io(url)` | `WebSocketChannel.connect(Uri.parse(url))` |
| Send | `socket.emit(event, data)` | `_channel.sink.add(jsonEncode({type, payload}))` |
| Listen | `socket.on(event, handler)` | Custom `on()` method with listeners map |
| Remove | `socket.off(event)` | Custom `off()` method |
| Auto-reconnect | Built-in | Manual implementation needed |
| Rooms | Built-in | Manual via server-side room management |

---

## Running the App

```bash
# Install dependencies
flutter pub get

# Run on device/emulator
flutter run

# Make sure to update serverUrl in socket_service.dart
# to match your backend server address
```

---

## Future Improvements

1. **Auto-reconnect** - Implement reconnection logic on disconnect
2. **State Management** - Consider Riverpod/Bloc for complex state
3. **Message Persistence** - Local storage for offline access
4. **Push Notifications** - Firebase Cloud Messaging
5. **Media Sharing** - Image/file upload support
6. **Read Receipts** - Message delivery status
7. **User Profiles** - Avatar upload, status messages
8. **Connection Status UI** - Show connecting/disconnected states
