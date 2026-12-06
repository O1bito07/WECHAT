import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a registered WECHAT user stored in Cloud Firestore (`users/{uid}`).
class UserModel {
  final String uid;
  final String name;
  final String username;
  final String usernameLowercase;
  final String email;
  final String photoURL;
  final bool isOnline;
  final DateTime? lastSeen;
  final DateTime? createdAt;

  const UserModel({
    required this.uid,
    required this.name,
    this.username = '',
    this.usernameLowercase = '',
    required this.email,
    this.photoURL = '',
    this.isOnline = false,
    this.lastSeen,
    this.createdAt,
  });

  String get formattedUsername => username.isEmpty ? '' : '@$username';

  String get initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory UserModel.fromMap(Map<String, dynamic> map, {String? documentId}) {
    DateTime? parseTime(dynamic raw) {
      if (raw is Timestamp) return raw.toDate();
      if (raw is DateTime) return raw;
      return null;
    }

    final rawUsername = (map['username'] as String?) ?? '';
    final rawLower = (map['usernameLowercase'] as String?) ?? '';

    return UserModel(
      uid: (map['uid'] as String?) ?? documentId ?? '',
      name: (map['name'] as String?) ?? '',
      username: rawUsername,
      usernameLowercase:
          rawLower.isNotEmpty ? rawLower : rawUsername.toLowerCase(),
      email: (map['email'] as String?) ?? '',
      photoURL: (map['photoURL'] as String?) ?? '',
      isOnline: (map['isOnline'] as bool?) ?? false,
      lastSeen: parseTime(map['lastSeen']),
      createdAt: parseTime(map['createdAt']),
    );
  }

  factory UserModel.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserModel.fromMap(data, documentId: doc.id);
  }

  Map<String, dynamic> toMap({bool useServerTimestampIfNull = false}) {
    return {
      'uid': uid,
      'name': name,
      'username': username,
      'usernameLowercase':
          usernameLowercase.isNotEmpty ? usernameLowercase : username.toLowerCase(),
      'email': email,
      'photoURL': photoURL,
      'isOnline': isOnline,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : (useServerTimestampIfNull ? FieldValue.serverTimestamp() : null),
    };
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? username,
    String? usernameLowercase,
    String? email,
    String? photoURL,
    bool? isOnline,
    DateTime? lastSeen,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      username: username ?? this.username,
      usernameLowercase: usernameLowercase ?? this.usernameLowercase,
      email: email ?? this.email,
      photoURL: photoURL ?? this.photoURL,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
