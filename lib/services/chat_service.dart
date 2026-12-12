import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';

/// Handles real-time one-to-one conversations, unread counters, reactions,
/// replies, and messages in Cloud Firestore.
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

  /// Sends a text message (optionally replying to [replyTo]) and increments
  /// the recipient's unread counter atomically.
  Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    required String text,
    String messageType = 'text',
    MessageModel? replyTo,
    String? repliedToSenderName,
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
        'unreadCounts.$receiverId': FieldValue.increment(1),
        'unreadCounts.$senderId': 0,
      });
    } else {
      batch.set(chatRef, {
        'chatId': chatId,
        'participants': participants,
        'lastMessage': trimmed,
        'lastMessageTime': FieldValue.serverTimestamp(),
        'lastSenderId': senderId,
        'unreadCounts': {
          receiverId: 1,
          senderId: 0,
        },
      });
    }

    final messageData = <String, dynamic>{
      'senderId': senderId,
      'receiverId': receiverId,
      'message': trimmed,
      'timestamp': FieldValue.serverTimestamp(),
      'messageType': messageType,
    };

    if (replyTo != null && replyTo.id.isNotEmpty) {
      messageData['repliedToMessageId'] = replyTo.id;
      messageData['repliedToSenderId'] = replyTo.senderId;
      messageData['repliedToSenderName'] = repliedToSenderName ?? 'User';
      messageData['repliedToText'] = replyTo.message.length > 140
          ? '${replyTo.message.substring(0, 137)}...'
          : replyTo.message;
      messageData['replyType'] = replyTo.messageType;
    }

    batch.set(messageRef, messageData);
    await batch.commit();
  }

  /// Resets the unread message counter for [uid] in [chatId].
  Future<void> markChatAsRead({
    required String chatId,
    required String uid,
  }) async {
    if (chatId.isEmpty || uid.isEmpty) return;
    try {
      await _chatsCollection.doc(chatId).update({
        'unreadCounts.$uid': 0,
      });
    } catch (_) {
      // Ignore if chat document does not exist yet.
    }
  }

  /// Toggles or changes [uid]'s emoji reaction on a specific message.
  Future<void> toggleReaction({
    required String chatId,
    required String messageId,
    required String uid,
    required String emoji,
  }) async {
    final msgRef = _messagesCollection(chatId).doc(messageId);
    await _firestore.runTransaction((transaction) async {
      final snap = await transaction.get(msgRef);
      if (!snap.exists) return;

      final data = snap.data() ?? <String, dynamic>{};
      final rawReactions = data['reactions'];
      final current = rawReactions is Map ? rawReactions[uid] as String? : null;

      if (current == emoji) {
        transaction.update(msgRef, {'reactions.$uid': FieldValue.delete()});
      } else {
        transaction.update(msgRef, {'reactions.$uid': emoji});
      }
    });
  }

  /// Deletes a message sent by the current user.
  Future<void> deleteMessage({
    required String chatId,
    required String messageId,
  }) async {
    await _messagesCollection(chatId).doc(messageId).delete();
  }
}
