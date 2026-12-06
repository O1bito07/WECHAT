import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';

/// Handles real-time one-to-one conversations and messages in Cloud Firestore.
class ChatService {
  final FirebaseFirestore _firestore;

  ChatService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _chatsCollection =>
      _firestore.collection('chats');

  CollectionReference<Map<String, dynamic>> _messagesCollection(String chatId) =>
      _chatsCollection.doc(chatId).collection('messages');

  /// Streams all conversations where [currentUid] is a participant,
  /// ordered with the most recent conversation first.
  Stream<List<ChatModel>> streamUserChats(String currentUid) {
    if (currentUid.isEmpty) return Stream<List<ChatModel>>.value(const []);

    return _chatsCollection
        .where('participants', arrayContains: currentUid)
        .orderBy('lastMessageTime', descending: true)
        .snapshots()
        .map((snapshot) {
      final chats = snapshot.docs.map(ChatModel.fromDocument).toList();
      chats.sort((a, b) {
        final timeA = a.lastMessageTime ?? DateTime.now();
        final timeB = b.lastMessageTime ?? DateTime.now();
        return timeB.compareTo(timeA);
      });
      return chats;
    });
  }

  /// Streams messages for [chatId] sorted newest-first (for `reverse: true`
  /// chat lists so the latest messages stay anchored at the bottom).
  Stream<List<MessageModel>> streamMessages(String chatId) {
    return _messagesCollection(chatId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      final messages = snapshot.docs.map(MessageModel.fromDocument).toList();
      messages.sort((a, b) {
        final timeA = a.timestamp ?? DateTime.now();
        final timeB = b.timestamp ?? DateTime.now();
        return timeB.compareTo(timeA);
      });
      return messages;
    });
  }

  /// Sends a text message in a one-to-one conversation using an atomic batch.
  Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    required String text,
    String messageType = 'text',
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    if (senderId.isEmpty || receiverId.isEmpty || senderId == receiverId) {
      throw ArgumentError('Valid distinct sender and receiver IDs are required.');
    }

    final chatId = ChatModel.buildChatId(senderId, receiverId);
    final participants = [senderId, receiverId]..sort();
    final chatRef = _chatsCollection.doc(chatId);
    final messageRef = _messagesCollection(chatId).doc();

    final chatSnap = await chatRef.get();
    final batch = _firestore.batch();

    if (chatSnap.exists) {
      batch.update(chatRef, {
        'lastMessage': trimmed,
        'lastMessageTime': FieldValue.serverTimestamp(),
        'lastSenderId': senderId,
      });
    } else {
      batch.set(chatRef, {
        'chatId': chatId,
        'participants': participants,
        'lastMessage': trimmed,
        'lastMessageTime': FieldValue.serverTimestamp(),
        'lastSenderId': senderId,
      });
    }

    batch.set(messageRef, {
      'senderId': senderId,
      'receiverId': receiverId,
      'message': trimmed,
      'timestamp': FieldValue.serverTimestamp(),
      'messageType': messageType,
    });

    await batch.commit();
  }

  /// Deletes a message sent by the current user.
  Future<void> deleteMessage({
    required String chatId,
    required String messageId,
  }) async {
    await _messagesCollection(chatId).doc(messageId).delete();
  }
}
