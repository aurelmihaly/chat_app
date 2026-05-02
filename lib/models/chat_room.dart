class ChatRoom {
  final String id;
  final String title;
  final bool isPrivate;
  final String? otherUserName;

  const ChatRoom({
    required this.id,
    required this.title,
    required this.isPrivate,
    this.otherUserName,
  });
}