// lib/services/post_services.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

// Importa i modelli necessari
import 'package:gem_app/models/post_model.dart';
import 'package:gem_app/models/comment_model.dart';

class PostService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Funzione helper per creare una notifica
  Future<void> _createNotification({
    required String recipientId,
    required String senderId,
    required String senderUsername,
    required String type,
    String? postId,
    String? postImageUrl,
    required String message,
  }) async {
    // Non creare notifica se il mittente è anche il destinatario (es. mi piace al proprio post)
    if (recipientId == senderId) return;

    await _firestore.collection('users').doc(recipientId).collection('notifications').add({
      'recipientId': recipientId,
      'senderId': senderId,
      'senderUsername': senderUsername,
      'type': type,
      'postId': postId,
      'postImageUrl': postImageUrl,
      'message': message,
      'timestamp': FieldValue.serverTimestamp(),
      'read': false,
    });
  }

  Future<void> publishPost({
    required String description,
    required File imageFile,
    required String userId,
    required String username,
    String? place,
    double? latitude,
    double? longitude,
    String? category,
  }) async {
    try {
      // 1. Caricamento dell'immagine in Firebase Storage
      final String fileName = DateTime.now().millisecondsSinceEpoch.toString();
      // CORREZIONE QUI: Cambiato 'posts:images' in 'post_images'
      final Reference storageRef = _storage.ref().child('post_images/$userId/$fileName.jpg');
      final UploadTask uploadTask = storageRef.putFile(imageFile);
      final TaskSnapshot snapshot = await uploadTask;
      final String imageUrl = await snapshot.ref.getDownloadURL();

      // 2. Recupera l'URL dell'immagine profilo dell'utente corrente
      String? userProfileImageUrl;
      final currentUser = _auth.currentUser;
      if (currentUser != null) {
        final userDoc = await _firestore.collection('users').doc(currentUser.uid).get();
        userProfileImageUrl = userDoc.data()?['profileImageUrl'];
      }

      // 3. Creazione del documento in Firestore
      // Aggiunto il postId in set() per coerenza con PostModel
      final postId = _firestore.collection('posts').doc().id; // Genera un ID prima di usarlo
      await _firestore.collection('posts').doc(postId).set({
        'postId': postId, // Aggiunto postId
        'userId': userId,
        'username': username,
        'description': description,
        'imageUrl': imageUrl,
        'timestamp': FieldValue.serverTimestamp(),
        'likesCount': 0,
        'commentsCount': 0,
        'place': place,
        'latitude': latitude,
        'longitude': longitude,
        'category': category,
        'userProfileImageUrl': userProfileImageUrl, // Aggiunto qui
      });

      // 4. Incrementa il contatore dei post dell'utente
      await _firestore.collection('users').doc(userId).update({
        'postsCount': FieldValue.increment(1),
      });

    } on FirebaseException catch (e) {
      print('Errore di Firebase durante la pubblicazione del post: ${e.message}');
      rethrow;
    } catch (e) {
      print('Errore generico durante la pubblicazione del post: $e');
      rethrow;
    }
  }

  // MODIFICA QUI: Restituisce Stream<List<PostModel>> e gestisce la limitazione di whereIn
  Stream<List<PostModel>> getPosts(String currentUserId) {
    return _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('following')
        .snapshots()
        .asyncMap((followingSnapshot) async {
      List<String> followingIds = [];
      for (var doc in followingSnapshot.docs) {
        followingIds.add(doc.id);
      }
      followingIds.add(currentUserId); // Includi anche i post dell'utente corrente

      if (followingIds.isEmpty) {
        return <PostModel>[]; // Restituisci una lista vuota di PostModel
      }

      List<PostModel> allPosts = [];
      const int chunkSize = 10; // Max consentito da Firebase per 'whereIn'

      // Suddivide gli ID in blocchi per rispettare il limite di 'whereIn'
      for (int i = 0; i < followingIds.length; i += chunkSize) {
        final chunk = followingIds.sublist(
          i,
          i + chunkSize > followingIds.length
              ? followingIds.length
              : i + chunkSize,
        );

        if (chunk.isNotEmpty) {
          final querySnapshot = await _firestore
              .collection('posts')
              .where('userId', whereIn: chunk)
              .orderBy('timestamp', descending: true)
              .get();

          allPosts.addAll(querySnapshot.docs.map((doc) =>
              PostModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)));
        }
      }

      // Ordina tutti i post per timestamp, poiché le query individuali potrebbero non mantenere l'ordine globale
      allPosts.sort((a, b) => b.timestamp!.compareTo(a.timestamp!));

      return allPosts;
    });
  }

  Future<void> toggleLike(String postId, String userId, String postAuthorId,
      String postImageUrl) async {
    final postRef = _firestore.collection('posts').doc(postId);
    final likeRef = postRef.collection('likes').doc(userId);

    final likeDoc = await likeRef.get();

    if (likeDoc.exists) {
      await likeRef.delete();
      await postRef.update({'likesCount': FieldValue.increment(-1)});
    } else {
      await likeRef.set({'userId': userId, 'timestamp': FieldValue.serverTimestamp()});
      await postRef.update({'likesCount': FieldValue.increment(1)});

      final userDoc = await _firestore.collection('users').doc(userId).get();
      final likerUsername = userDoc.data()?['username'] ?? 'Utente Sconosciuto';

      await _createNotification(
        recipientId: postAuthorId,
        senderId: userId,
        senderUsername: likerUsername,
        type: 'like',
        postId: postId,
        postImageUrl: postImageUrl,
        message: '$likerUsername ha messo mi piace al tuo post.',
      );
    }
  }

  Future<bool> checkIfLiked(String postId, String userId) async {
    final likeDoc =
        await _firestore.collection('posts').doc(postId).collection('likes').doc(userId).get();
    return likeDoc.exists;
  }

  Future<void> addComment(String postId, String userId, String username, String text, String postAuthorId, String postImageUrl) async {
    try {
      await _firestore.collection('posts').doc(postId).collection('comments').add({
        'postId': postId,
        'userId': userId,
        'username': username,
        'text': text,
        'timestamp': FieldValue.serverTimestamp(),
      });
      await _firestore.collection('posts').doc(postId).update({'commentsCount': FieldValue.increment(1)});

      await _createNotification(
        recipientId: postAuthorId,
        senderId: userId,
        senderUsername: username,
        type: 'comment',
        postId: postId,
        postImageUrl: postImageUrl,
        message: '$username ha commentato il tuo post: "$text"',
      );
    } catch (e) {
      print('Errore durante l\'aggiunta del commento: $e');
      rethrow;
    }
  }

  Future<void> deleteComment(String postId, String commentId) async {
    await FirebaseFirestore.instance
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .doc(commentId)
        .delete();
    await FirebaseFirestore.instance
        .collection('posts')
        .doc(postId)
        .update({'commentsCount': FieldValue.increment(-1)});
  }

  Future<void> editComment(String postId, String commentId, String newText) async {
    await FirebaseFirestore.instance
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .doc(commentId)
        .update({'text': newText});
  }

  Future<void> deletePost(String postId) async {
    try {
      final doc = await _firestore.collection('posts').doc(postId).get();
      final imageUrl = doc.data()?['imageUrl'];
      if (imageUrl != null) {
        final ref = _storage.refFromURL(imageUrl);
        await ref.delete();
      }

      final commentsSnapshot =
          await _firestore.collection('posts').doc(postId).collection('comments').get();
      for (final doc in commentsSnapshot.docs) {
        await doc.reference.delete();
      }

      final likesSnapshot =
          await _firestore.collection('posts').doc(postId).collection('likes').get();
      for (final doc in likesSnapshot.docs) {
        await doc.reference.delete();
      }

      await _firestore.collection('posts').doc(postId).delete();
    } catch (e) {
      print('Errore durante l\'eliminazione del post: $e');
      rethrow;
    }
  }

  Stream<List<CommentModel>> getCommentsForPost(String postId) {
    return _firestore
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => CommentModel.fromDocument(doc)).toList();
    });
  }
}