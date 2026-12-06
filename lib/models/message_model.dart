import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an individual chat message stored under
/// `chats/{chatId}/messages/{messageId}`.
class MessageModel {
  final String id;
  final String senderId;
  final String receiverId;
  final String message;
  final DateTime? timestamp;
  final String messageType;

  const MessageModel({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.message,
    this.timestamp,
    this.messageType = 'text',
  });

  factory MessageModel.fromMap(Map<String, dynamic> map, {String? documentId}) {
    final rawTime = map['timestamp'];
    DateTime? parsedTime;
    if (rawTime is Timestamp) {
      parsedTime = rawTime.toDate();
    } else if (rawTime is DateTime) {
      parsedTime = rawTime;
    }

    return MessageModel(
      id: documentId ?? (map['id'] as String?) ?? '',
      senderId: (map['senderId'] as String?) ?? '',
      receiverId: (map['receiverId'] as String?) ?? '',
      message: (map['message'] as String?) ?? '',
      timestamp: parsedTime,
      messageType: (map['messageType'] as String?) ?? 'text',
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
    };
  }
}
