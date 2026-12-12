import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an individual chat message stored under
/// `chats/{chatId}/messages/{messageId}`, including reactions and reply metadata.
class MessageModel {
  final String id;
  final String senderId;
  final String receiverId;
  final String message;
  final DateTime? timestamp;
  final String messageType;
  final Map<String, String> reactions;
  final String? repliedToMessageId;
  final String? repliedToSenderId;
  final String? repliedToSenderName;
  final String? repliedToText;
  final String? replyType;

  const MessageModel({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.message,
    this.timestamp,
    this.messageType = 'text',
    this.reactions = const {},
    this.repliedToMessageId,
    this.repliedToSenderId,
    this.repliedToSenderName,
    this.repliedToText,
    this.replyType,
  });

  bool get isReply => (repliedToMessageId ?? '').isNotEmpty;

  factory MessageModel.fromMap(Map<String, dynamic> map, {String? documentId}) {
    final rawTime = map['timestamp'];
    DateTime? parsedTime;
    if (rawTime is Timestamp) {
      parsedTime = rawTime.toDate();
    } else if (rawTime is DateTime) {
      parsedTime = rawTime;
    }

    final rawReactions = map['reactions'];
    final reactionsMap = <String, String>{};
    if (rawReactions is Map) {
      rawReactions.forEach((key, value) {
        if (value != null && value.toString().isNotEmpty) {
          reactionsMap[key.toString()] = value.toString();
        }
      });
    }

    return MessageModel(
      id: documentId ?? (map['id'] as String?) ?? '',
      senderId: (map['senderId'] as String?) ?? '',
      receiverId: (map['receiverId'] as String?) ?? '',
      message: (map['message'] as String?) ?? '',
      timestamp: parsedTime,
      messageType: (map['messageType'] as String?) ?? 'text',
      reactions: reactionsMap,
      repliedToMessageId: map['repliedToMessageId'] as String?,
      repliedToSenderId: map['repliedToSenderId'] as String?,
      repliedToSenderName: map['repliedToSenderName'] as String?,
      repliedToText: map['repliedToText'] as String?,
      replyType: map['replyType'] as String?,
    );
  }

  factory MessageModel.fromDocument(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return MessageModel.fromMap(data, documentId: doc.id);
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'receiverId': receiverId,
      'message': message,
      'timestamp': timestamp != null
          ? Timestamp.fromDate(timestamp!)
          : FieldValue.serverTimestamp(),
      'messageType': messageType,
      if (reactions.isNotEmpty) 'reactions': reactions,
      if (repliedToMessageId != null) 'repliedToMessageId': repliedToMessageId,
      if (repliedToSenderId != null) 'repliedToSenderId': repliedToSenderId,
      if (repliedToSenderName != null)
        'repliedToSenderName': repliedToSenderName,
      if (repliedToText != null) 'repliedToText': repliedToText,
      if (replyType != null) 'replyType': replyType,
    };
  }
}
