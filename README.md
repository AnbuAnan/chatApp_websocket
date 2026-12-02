# Flutter WebSocket Chat

> Real-time group and private chat in Flutter over raw WebSockets — online users, typing indicators and 1-to-1 rooms, no Firebase or Socket.IO.

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white)
![WebSocket](https://img.shields.io/badge/WebSocket-realtime-4B32C3)

Client for **[websocket_chat_server](https://github.com/AnbuAnan/websocket_chat_server)** (Node.js + `ws`).

## Features

- **Login by username** → connects and auto-joins the global room
- **Global chat** with live "*user* is typing…" indicator
- **Online users** list, tap anyone to start a **private chat**
- **Private 1-to-1 chat** with its own typing indicator
- **Singleton `SocketService`** with a small event-listener registry (`on`/`off`) so any screen can subscribe to server events
- Responsive sizing with `flutter_screenutil`

## How it works

```
LoginScreen ──connect(username)──► SocketService (singleton)
                                     │  WebSocketChannel
                                     ▼
                       {"type": "...", "payload": {...}}
                                     │
           ┌─────────────────────────┼───────────────────────────┐
           ▼                         ▼                           ▼
     HomeScreen               ChatScreen (global)        PrivateChatScreen
   online-users list     receive-global-message       receive-private-message
                          typing-global                 typing-private
```

## Project Structure

```
lib/
├── main.dart
├── models/message_model.dart
├── services/socket_service.dart     # connection, send helpers, event bus
└── screens/
    ├── login_screen.dart
    ├── home_screen.dart             # online users + entry to chats
    ├── chat_screen.dart             # global room
    └── private_chat_screen.dart     # 1-to-1 room
```

## Getting Started

1. Start the backend:

   ```bash
   git clone https://github.com/AnbuAnan/websocket_chat_server.git
   cd websocket_chat_server && npm install && npm start
   ```

2. Point the app at your server in `lib/services/socket_service.dart`:

   ```dart
   // Android emulator: ws://10.0.2.2:3000
   // iOS simulator:    ws://localhost:3000
   // Real device:      ws://<your-LAN-ip>:3000
   static const String serverUrl = 'ws://10.0.2.2:3000';
   ```

3. Run the app:

   ```bash
   flutter pub get
   flutter run
   ```

Open it on two devices/emulators with different usernames to see live messages and typing indicators.

## Tech Stack

`web_socket_channel` · `flutter_screenutil` · Material 3

## Author

**Anand G** — Flutter Developer · [GitHub](https://github.com/AnbuAnan)
