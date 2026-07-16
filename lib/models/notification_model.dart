import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationService {
  final FirebaseFirestore _firestore;

  NotificationService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<void> createNotification({
    required String recipientId,
    required String senderId,
    required String type,
    String? postId,
    String? postImageUrl,
    String? message,
  }) async {
    if (recipientId == senderId) {
      // Non inviare notifiche a se stessi (es. per i propri like)
      return;
    }

    try {
      // Ottieni il nome utente del mittente
      final senderDoc = await _firestore.collection('users').doc(senderId).get();
      final senderUsername = senderDoc.data()?['username'] ?? 'Utente sconosciuto';

      String notificationMessage;
      switch (type) {
        case 'like':
          notificationMessage = '$senderUsername ha messo "mi piace" al tuo post.';
          break;
        case 'comment':
          notificationMessage = '$senderUsername ha commentato il tuo post.';
          break;
        case 'follow':
          notificationMessage = '$senderUsername ha iniziato a seguirti.';
          break;
        default:
          notificationMessage = message ?? '$senderUsername ha fatto qualcosa.';
      }

      await _firestore.collection('notifications').add({
        'recipientId': recipientId,
        'senderId': senderId,
        'senderUsername': senderUsername,
        'type': type,
        'message': notificationMessage,
        'postId': postId,
        'postImageUrl': postImageUrl,
        'timestamp': Timestamp.now(),
        'read': false,
      });
      print('Notifica di tipo $type creata per $recipientId da $senderId');
    } catch (e) {
      print('Errore nella creazione della notifica: $e');
    }
  }
}