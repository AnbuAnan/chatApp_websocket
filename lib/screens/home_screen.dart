import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:socket_concept/screens/chat_screen.dart';
import 'package:socket_concept/screens/private_chat_screen.dart';
import 'package:socket_concept/services/socket_service.dart';

class HomeScreen extends StatefulWidget {
  final String userName;

  const HomeScreen({super.key, required this.userName});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final socketService = SocketService();
  List<dynamic> onlineUsers = [];
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    socketService.on("online-users", (data) {
      if (mounted && data != null) {
        setState(() {
          onlineUsers = List.from(data);
        });
      }
    });
  }

  @override
  void dispose() {
    socketService.off("online-users");
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _currentIndex == 0 ? 'Chats' : 'Online Users',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20.sp),
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 16.w),
            child: Row(
              children: [
                Container(
                  width: 8.w,
                  height: 8.w,
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: 8.w),
                Text(
                  widget.userName,
                  style: TextStyle(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                    fontSize: 14.sp,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: _currentIndex == 0 ? _buildChatsTab() : _buildUsersTab(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Badge(
              label: Text('${onlineUsers.length}'),
              child: const Icon(Icons.people_outline),
            ),
            selectedIcon: Badge(
              label: Text('${onlineUsers.length}'),
              child: const Icon(Icons.people),
            ),
            label: 'Users',
          ),
        ],
      ),
    );
  }

  Widget _buildChatsTab() {
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      padding: EdgeInsets.all(16.w),
      children: [
        _buildChatTile(
          icon: Icons.public,
          title: 'Global Chat',
          subtitle: '${onlineUsers.length} users online',
          color: colorScheme.primary,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatScreen(userName: widget.userName),
              ),
            );
          },
        ),
        SizedBox(height: 12.h),
        const Divider(),
        SizedBox(height: 12.h),
        Text(
          'Private Conversations',
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade600,
          ),
        ),
        SizedBox(height: 12.h),
        Center(
          child: Padding(
            padding: EdgeInsets.all(32.w),
            child: Column(
              children: [
                Icon(
                  Icons.chat_outlined,
                  size: 48.sp,
                  color: Colors.grey.shade400,
                ),
                SizedBox(height: 16.h),
                Text(
                  'No private chats yet',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 14.sp),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Tap on a user to start a conversation',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 12.sp,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUsersTab() {
    if (onlineUsers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 64.sp, color: Colors.grey.shade400),
            SizedBox(height: 16.h),
            Text(
              'No other users online',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 16.sp),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.all(16.w),
      itemCount: onlineUsers.length,
      itemBuilder: (context, index) {
        final user = onlineUsers[index];
        final username = user['username'] ?? 'Unknown';
        final odlclientId = user['clientId'] ?? '';
        final isCurrentUser = username == widget.userName;

        return _buildUserTile(
          username: username,
          clientId: odlclientId,
          isCurrentUser: isCurrentUser,
        );
      },
    );
  }

  Widget _buildChatTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.r),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        leading: Container(
          width: 56.w,
          height: 56.w,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: Icon(icon, color: color, size: 28.sp),
        ),
        title: Text(
          title,
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16.sp),
        ),
        subtitle: Text(subtitle, style: TextStyle(fontSize: 12.sp)),
        trailing: Icon(Icons.chevron_right, size: 24.sp),
        onTap: onTap,
      ),
    );
  }

  Widget _buildUserTile({
    required String username,
    required String clientId,
    required bool isCurrentUser,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      margin: EdgeInsets.only(bottom: 8.h),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
        leading: CircleAvatar(
          radius: 24.r,
          backgroundColor: isCurrentUser
              ? colorScheme.primary
              : colorScheme.primaryContainer,
          child: Text(
            username[0].toUpperCase(),
            style: TextStyle(
              color: isCurrentUser
                  ? colorScheme.onPrimary
                  : colorScheme.primary,
              fontWeight: FontWeight.bold,
              fontSize: 16.sp,
            ),
          ),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                username,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.sp),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isCurrentUser) ...[
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  'You',
                  style: TextStyle(
                    fontSize: 10.sp,
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Row(
          children: [
            Container(
              width: 8.w,
              height: 8.w,
              decoration: const BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: 6.w),
            Text('Online', style: TextStyle(fontSize: 12.sp)),
          ],
        ),
        trailing: isCurrentUser
            ? null
            : IconButton(
                icon: Icon(Icons.message_outlined, size: 24.sp),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PrivateChatScreen(
                        currentUser: widget.userName,
                        targetUser: username,
                        targetClientId: clientId,
                      ),
                    ),
                  );
                },
              ),
        onTap: isCurrentUser
            ? null
            : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PrivateChatScreen(
                      currentUser: widget.userName,
                      targetUser: username,
                      targetClientId: clientId,
                    ),
                  ),
                );
              },
      ),
    );
  }
}
