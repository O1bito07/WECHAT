import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a one-to-one conversation document in Cloud Firestore (`chats/{chatId}`).
class ChatModel {
  final String chatId;
  final List<String> participants;
  final String lastMessage;
  final DateTime? lastMessageTime;
  final String lastSenderId;
  final Map<String, int> unreadCounts;

  const ChatModel({
    required this.chatId,
    required this.participants,
    required this.lastMessage,
    this.lastMessageTime,
    this.lastSenderId = '',
    this.unreadCounts = const {},
  });

  /// Builds a deterministic, order-independent conversation ID for two users
  /// so duplicate one-to-one chat documents cannot be created.
  static String buildChatId(String uidA, String uidB) {
    final ids = [uidA.trim(), uidB.trim()]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  /// Returns the UID of the other participant in this conversation.
  String otherParticipantId(String currentUid) {
    for (final uid in participants) {
      if (uid != currentUid) return uid;
    }
    return '';
  }

  /// Returns the unread message count for [uid].
  int unreadCountFor(String uid) => unreadCounts[uid] ?? 0;

  factory ChatModel.fromMap(Map<String, dynamic> map, {String? documentId}) {
    final rawParticipants = map['participants'];
    final participantsList = rawParticipants is Iterable
        ? rawParticipants.map((e) => e.toString()).toList()
        : <String>[];

    final rawTime = map['lastMessageTime'];
    DateTime? parsedTime;
    if (rawTime is Timestamp) {
      parsedTime = rawTime.toDate();
    } else if (rawTime is DateTime) {
      parsedTime = rawTime;
    }

    final rawUnread = map['unreadCounts'];
    final unreadMap = <String, int>{};
    if (rawUnread is Map) {
      rawUnread.forEach((key, value) {
        if (value is num) {
          unreadMap[key.toString()] = value.toInt();
        }
      });
    }

    return ChatModel(
      chatId: (map['chatId'] as String?) ?? documentId ?? '',
      participants: participantsList,
      lastMessage: (map['lastMessage'] as String?) ?? '',
      lastMessageTime: parsedTime,
      lastSenderId: (map['lastSenderId'] as String?) ?? '',
      unreadCounts: unreadMap,
    );
  }

  factory ChatModel.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return ChatModel.fromMap(data, documentId: doc.id);
  }

  Map<String, dynamic> toMap() {
    return {
      'chatId': chatId,
      'participants': participants,
      'lastMessage': lastMessage,
      'lastMessageTime': lastMessageTime != null
          ? Timestamp.fromDate(lastMessageTime!)
          : FieldValue.serverTimestamp(),
      'lastSenderId': lastSenderId,
      'unreadCounts': unreadCounts,
    };
  }
}
