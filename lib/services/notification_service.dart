import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gem_app/services/notification_item.dart';
import 'package:uuid/uuid.dart';
class NotificationService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final Uuid _uuid;

  NotificationService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _uuid = const Uuid();

  Future<void> createNotification({
    required String recipientId,
    required String senderId,
    required String type,
    String? postId,
    String? postImageUrl,
    String? customMessage,
  }) async {
    // Non inviare una notifica a se stessi per un'azione sul proprio post
    if (recipientId == senderId) {
      print('Notifica non creata: mittente e destinatario sono lo stesso utente.');
      return;
    }

    try {
      final senderDoc = await _firestore.collection('users').doc(senderId).get();
      final senderData = senderDoc.data();

      // Ottieni username e URL immagine profilo del mittente
      final senderUsername = (senderData?['username'] ?? _auth.currentUser?.email?.split('@')[0] ?? 'Utente sconosciuto') as String;
      final senderProfileImageUrl = (senderData?['profileImageUrl'] ?? '') as String;

      String message;
      if (customMessage != null && customMessage.isNotEmpty) {
        message = customMessage;
      } else {
        switch (type) {
          case 'follow':
            message = '$senderUsername ha iniziato a seguirti.';
            break;
          case 'like':
            message = '$senderUsername ha messo mi piace al tuo post.';
            break;
          case 'comment':
            message = '$senderUsername ha commentato il tuo post.';
            break;
          default:
            message = '$senderUsername ha interagito con te.';
        }
      }

      final String notificationId = _uuid.v4(); //ID unico per la notifica

      await _firestore.collection('users').doc(recipientId).collection('notifications').doc(notificationId).set({
        'notificationId': notificationId, // Salva l'ID della notifica (anche se l'ID del documento è già l'ID della notifica)
        'recipientId': recipientId,
        'senderId': senderId,
        'senderUsername': senderUsername,
        'senderProfileImageUrl': senderProfileImageUrl, //URL dell'immagine profilo del mittente
        'type': type,
        'message': message,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
        if (postId != null) 'postId': postId,
        if (postImageUrl != null) 'postImageUrl': postImageUrl,
      });
      print('Notifica di tipo "$type" creata per $recipientId da $senderId. Messaggio: "$message"');
    } catch (e) {
      print("Errore durante la creazione della notifica: $e");
    }
  }

  Stream<List<NotificationItem>> getNotificationsStream(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => NotificationItem.fromDocument(doc)).toList());
  }

  // Metodo per marcare una notifica come letta
  Future<void> markNotificationAsRead(String userId, String notificationId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId)
          .update({'read': true});
      print('Notifica $notificationId marcata come letta per utente $userId.');
    } catch (e) {
      print('Errore nel marcare la notifica come letta: $e');
    }
  }

  // Metodo per eliminare una notifica
  Future<void> deleteNotification(String userId, String notificationId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId)
          .delete();
      print('Notifica $notificationId eliminata per utente $userId.');
    } catch (e) {
      print('Errore nell\'eliminazione della notifica: $e');
    }
  }
}