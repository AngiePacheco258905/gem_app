import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationItem {
  final String id;
  final String senderId;
  final String senderUsername;
  final String? senderProfileImageUrl; // Può essere nullo
  final String message;
  final String type;
  final String? postId;
  final String? postImageUrl; // URL dell'immagine del post
  final Timestamp timestamp;
  bool read; // Lo rendiamo modificabile per marcare come letto

  NotificationItem({
    required this.id,
    required this.senderId,
    required this.senderUsername,
    this.senderProfileImageUrl,
    required this.message,
    required this.type,
    this.postId,
    this.postImageUrl,
    required this.timestamp,
    this.read = false, // Di default è non letto
  });

  // Factory constructor per creare un NotificationItem da un DocumentSnapshot di Firestore
  factory NotificationItem.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationItem(
      id: doc.id,
      senderId: data['senderId'] as String? ?? '', // Aggiunto fallback per sicurezza
      senderUsername: data['senderUsername'] as String? ?? '',
      senderProfileImageUrl: data['senderProfileImageUrl'] as String?,
      message: data['message'] as String? ?? '',
      type: data['type'] as String? ?? '',
      postId: data['postId'] as String?,
      postImageUrl: data['postImageUrl'] as String?,
      timestamp: data['timestamp'] as Timestamp? ?? Timestamp.now(), // Fallback per data
      read: data['read'] as bool? ?? false,
    );
  }

  // Metodo per convertire NotificationItem in Map per Firestore
  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'senderUsername': senderUsername,
      'senderProfileImageUrl': senderProfileImageUrl,
      'message': message,
      'type': type,
      'postId': postId,
      'postImageUrl': postImageUrl,
      'timestamp': timestamp,
      'read': read,
    };
  }
}