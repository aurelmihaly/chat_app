import 'package:flutter/material.dart';

import '../models/chat_room.dart';
import 'chat_screen.dart';

class HomeScreen extends StatelessWidget {
  final List<ChatRoom> rooms;
  final String myName;
  final void Function(String myName, String otherUserName) onCreatePrivateRoom;

  const HomeScreen({
    super.key,
    required this.rooms,
    required this.myName,
    required this.onCreatePrivateRoom,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        title: const Text(
          'Chaty',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF075E54),
        foregroundColor: Colors.white,
      ),
      body: ListView.builder(
        itemCount: rooms.length,
        itemBuilder: (context, index) {
          final room = rooms[index];

          return ListTile(
            leading: CircleAvatar(
              backgroundColor:
                  room.isPrivate ? Colors.blueGrey : const Color(0xFF25D366),
              child: Icon(
                room.isPrivate ? Icons.person : Icons.groups,
                color: Colors.white,
              ),
            ),
            title: Text(
              room.title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              room.isPrivate
                  ? 'Soukromý chat'
                  : 'Společný kanál pro více uživatelů',
            ),
            trailing: room.isPrivate
                ? const Icon(Icons.lock_outline, size: 18)
                : const Text(
                    'online',
                    style: TextStyle(color: Colors.green),
                  ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatScreen(
                    room: room,
                    myName: myName,
                    onCreatePrivateRoom: onCreatePrivateRoom,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}