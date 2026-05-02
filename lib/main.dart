import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models/chat_room.dart';
import 'dart:math';

Future<void> main() async {
  await Supabase.initialize(
    url: 'https://mygkicjspiykapjdazif.supabase.co',
    anonKey: 'sb_publishable_cAZ-u14dd43hVWAK_Yo4PA_BLiXM75e',
  );
  runApp(const RealtimeChatApp());
}

class RealtimeChatApp extends StatefulWidget {
  const RealtimeChatApp({super.key});

  @override
  State<RealtimeChatApp> createState() => _RealtimeChatAppState();
}

class _RealtimeChatAppState extends State<RealtimeChatApp> {
  final List<ChatRoom> _rooms = [
    const ChatRoom(
      id: 'school-chat',
      title: 'Školní chat',
      isPrivate: false,
    ),
  ];

  Future<void> _createPrivateRoom(String myName, String otherUserName) async {
    final users = [myName, otherUserName]..sort();
    final roomId = 'private-${users[0]}-${users[1]}';

    final alreadyExists = _rooms.any((room) => room.id == roomId);
    if (alreadyExists) return;

    setState(() {
      _rooms.add(
        ChatRoom(
          id: roomId,
          title: otherUserName,
          isPrivate: true,
          otherUserName: otherUserName,
        ),
      );
    });

    await _inviteChannel.sendBroadcastMessage(
      event: 'private_invite',
      payload: {
        'from': myName,
        'to': otherUserName,
      },
    );
  }

  late final String _myName;
  late final RealtimeChannel _inviteChannel;

  @override
  void initState() {
    super.initState();

    _myName = 'User-${Random().nextInt(9000) + 1000}';

    _inviteChannel = Supabase.instance.client.channel(
      'private-invites',
      opts: const RealtimeChannelConfig(self: true),
    );

    _inviteChannel
        .onBroadcast(
          event: 'private_invite',
          callback: (payload) async {
            final from = payload['from']?.toString();
            final to = payload['to']?.toString();

            if (from == null || to == null) return;
            if (to != _myName) return;

            await _createPrivateRoom(_myName, from);
          },
        )
        .subscribe();
  }

  @override
  void dispose() {
    Supabase.instance.client.removeChannel(_inviteChannel);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Realtime Chat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF25D366),
        useMaterial3: true,
      ),
      home: HomeScreen(
        rooms: _rooms,
        myName: _myName,
        onCreatePrivateRoom: _createPrivateRoom,
      ),
    );
  }
}