import 'dart:math';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/chat_room.dart';

class ChatMessage {
  final String text;
  final String sender;
  final bool isMe;

  ChatMessage({
    required this.text,
    required this.sender,
    required this.isMe,
  });
}

class OnlineUser {
  final String name;

  OnlineUser({required this.name});
}

class ChatScreen extends StatefulWidget {
  final ChatRoom room;
  final String myName;
  final void Function(String myName, String otherUserName) onCreatePrivateRoom;

  const ChatScreen({
    super.key,
    required this.room,
    required this.myName,
    required this.onCreatePrivateRoom,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<ChatMessage> _messages = [];
  final List<OnlineUser> _onlineUsers = [];

  
  late final RealtimeChannel _channel;

  static const String _eventName = 'message';

  @override
  void initState() {
    super.initState();


    _channel = Supabase.instance.client.channel(
      widget.room.id,
      opts: const RealtimeChannelConfig(
        self: true,
      ),
    );

    _channel
        .onBroadcast(
          event: _eventName,
          callback: (payload) {
            final text = payload['text']?.toString() ?? '';
            final sender = payload['sender']?.toString() ?? 'Unknown';

            if (text.isEmpty) return;

            setState(() {
              _messages.insert(
                0,
                ChatMessage(
                  text: text,
                  sender: sender,
                  isMe: sender == widget.myName,
                ),
              );
            });
          },
        )
        .onPresenceSync((payload) {
          debugPrint('PRESENCE SYNC: ${_channel.presenceState()}');
        })
        .onPresenceJoin((payload) {
          debugPrint('PRESENCE JOIN: $payload');

          final joinedUsers = payload.newPresences;

          for (final presence in joinedUsers) {
            final name = presence.payload['name']?.toString();

            if (name == null || name == widget.myName) continue;

            final alreadyExists = _onlineUsers.any((user) => user.name == name);
            if (alreadyExists) continue;

            setState(() {
              _onlineUsers.add(OnlineUser(name: name));
            });
          }
        })
        .onPresenceLeave((payload) {
          debugPrint('PRESENCE LEAVE: $payload');

          final leftUsers = payload.leftPresences;

          for (final presence in leftUsers) {
            final name = presence.payload['name']?.toString();

            if (name == null) continue;

            setState(() {
              _onlineUsers.removeWhere((user) => user.name == name);
            });
          }
        })
        .subscribe((status, error) async {
          debugPrint('SUBSCRIBE STATUS: $status');

          if (status == RealtimeSubscribeStatus.subscribed) {
            final trackStatus = await _channel.track({
              'name': widget.myName,
            });

            debugPrint('TRACK STATUS: $trackStatus');
          }
        });
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();

    if (text.isEmpty) return;

    await _channel.sendBroadcastMessage(
      event: _eventName,
      payload: {
        'text': text,
        'sender': widget.myName,
      },
    );

    _controller.clear();
  }

  void _openUserActions(OnlineUser user) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: ListTile(
            leading: const Icon(Icons.lock_outline),
            title: Text('Vytvořit soukromý chat s ${user.name}'),
            onTap: () {
              Navigator.pop(context);

              widget.onCreatePrivateRoom(widget.myName, user.name);

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Soukromý chat s ${user.name} byl vytvořen.'),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildOnlineUsersBar() {
    if (widget.room.isPrivate) {
      return const SizedBox.shrink();
    }

    return Container(
      height: 86,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      color: Colors.white,
      child: _onlineUsers.isEmpty
          ? const Center(
              child: Text(
                'Zatím tu není žádný další uživatel online',
                style: TextStyle(color: Colors.grey),
              ),
            )
          : ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _onlineUsers.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final user = _onlineUsers[index];

                return InkWell(
                  onTap: () => _openUserActions(user),
                  child: Column(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Color(0xFF25D366),
                        child: Icon(Icons.person, color: Colors.white),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        user.name,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    return Align(
      alignment: message.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 280),
        decoration: BoxDecoration(
          color: message.isMe ? const Color(0xFFDCF8C6) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(message.isMe ? 16 : 0),
            bottomRight: Radius.circular(message.isMe ? 0 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment:
              message.isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!message.isMe)
              Text(
                message.sender,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
            if (!message.isMe) const SizedBox(height: 4),
            Text(message.text, style: const TextStyle(fontSize: 15)),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    Supabase.instance.client.removeChannel(_channel);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final subtitle = widget.room.isPrivate ? 'soukromý chat' : widget.myName;

    return Scaffold(
      backgroundColor: const Color(0xFFECE5DD),
      appBar: AppBar(
        backgroundColor: const Color(0xFF075E54),
        foregroundColor: Colors.white,
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor:
                  widget.room.isPrivate ? Colors.blueGrey : const Color(0xFF25D366),
              child: Icon(
                widget.room.isPrivate ? Icons.person : Icons.groups,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.room.title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildOnlineUsersBar(),
          Expanded(
            child: ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                return _buildMessageBubble(_messages[index]);
              },
            ),
          ),
          SafeArea(
            child: Container(
              padding: const EdgeInsets.all(8),
              color: const Color(0xFFECE5DD),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Napiš zprávu...',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    backgroundColor: const Color(0xFF25D366),
                    child: IconButton(
                      onPressed: _sendMessage,
                      icon: const Icon(Icons.send, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}