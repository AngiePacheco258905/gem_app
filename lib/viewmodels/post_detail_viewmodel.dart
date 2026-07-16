import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gem_app/models/comment_model.dart';
import 'package:gem_app/models/post_model.dart';
import 'package:gem_app/services/post_services.dart';

class PostDetailViewModel extends ChangeNotifier {
  final PostService _postService;
  final FirebaseAuth _auth;
  final PostModel _post; // Il post di cui stiamo visualizzando i dettagli
  User? get currentUser => FirebaseAuth.instance.currentUser;
  String? _currentUsername;
  bool _isLoadingComments = false;
  String? _commentErrorMessage;

  PostDetailViewModel({
    required PostModel post,
    PostService? postService,
    FirebaseAuth? auth,
  })  : _post = post,
        _postService = postService ?? PostService(),
        _auth = auth ?? FirebaseAuth.instance {
    _getCurrentUsername();
  }

  // Getter per il post
  PostModel get post => _post;

  // Getter per il nome utente corrente
  String? get currentUsername => _currentUsername;

  // Getter per lo stato di caricamento dei commenti
  bool get isLoadingComments => _isLoadingComments;

  // Getter per eventuali messaggi di errore
  String? get commentErrorMessage => _commentErrorMessage;

  // Stream dei commenti per il post
  Stream<List<CommentModel>> get commentsStream =>
      _postService.getCommentsForPost(_post.postId);

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void safeNotifyListeners() {
    if (!_disposed) notifyListeners();
  }

  // Metodo per ottenere il nome utente corrente
  Future<void> _getCurrentUsername() async {
    final currentUser = _auth.currentUser;
    if (currentUser != null) {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).get();
      _currentUsername = userDoc.data()?['username'];
      safeNotifyListeners();
    }
  }

  // Metodo per inviare un commento
  Future<void> submitComment(String text) async {
    if (text.trim().isEmpty) {
      _commentErrorMessage = 'Il commento non può essere vuoto.';
      safeNotifyListeners();
      return;
    }

    final currentUser = _auth.currentUser;
    if (currentUser == null || _currentUsername == null) {
      _commentErrorMessage = 'Devi essere loggato per commentare.';
      safeNotifyListeners();
      return;
    }

    _isLoadingComments = true;
    safeNotifyListeners();

    try {
      await _postService.addComment(
        _post.postId,
        currentUser.uid,
        _currentUsername!,
        text.trim(),
        _post.userId,
        _post.imageUrl,
      );
      _commentErrorMessage = null;
    } catch (e) {
      _commentErrorMessage = 'Errore nell\'aggiunta del commento: ${e.toString()}';
      print('Errore ViewModel addComment: $e');
    } finally {
      _isLoadingComments = false;
      safeNotifyListeners();
    }
  }

  // Metodo per eliminare un commento
  Future<void> deleteComment(String commentId) async {
    try {
      await _postService.deleteComment(_post.postId, commentId);
    } catch (e) {
      print('Errore ViewModel deleteComment: $e');
    }
  }

  // Metodo per modificare un commento
  Future<void> editComment(String commentId, String newText) async {
    if (newText.trim().isEmpty) {
      return;
    }
    try {
      await _postService.editComment(_post.postId, commentId, newText.trim());
    } catch (e) {
      print('Errore ViewModel editComment: $e');
    }
  }
}