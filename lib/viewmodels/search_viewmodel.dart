import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gem_app/models/post_model.dart';

class SearchViewModel extends ChangeNotifier {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  List<PostModel> _searchResults = [];
  List<PostModel> get searchResults => _searchResults;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _currentUserId;
  String? get currentUserId => _currentUserId;

  String _errorMessage = '';
  String get errorMessage => _errorMessage;

  bool _disposed = false;

  // Costruttore del ViewModel
  SearchViewModel({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance {
    // Posticipa l'inizializzazione per evitare l'errore `!_dirty`
    // durante la fase di costruzione del widget.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _currentUserId = _auth.currentUser?.uid;
      _loadInitialContent();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void safeNotifyListeners() {
    if (!_disposed) notifyListeners();
  }

  // Metodo helper per arricchire un PostModel con i dati dell'utente
  Future<PostModel> _enrichPostWithUserData(PostModel post) async {
    try {
      DocumentSnapshot userDoc = await _firestore.collection('users').doc(post.userId).get();
      if (userDoc.exists) {
        final userData = userDoc.data() as Map<String, dynamic>;
        return post.copyWith(
          username: userData['username'],
          userProfileImageUrl: userData['profileImageUrl'],
        );
      } else {
        // Fallback se l'utente non è trovato (es. utente eliminato o dati inconsistenti)
        return post.copyWith(
          username: 'Utente Sconosciuto',
          userProfileImageUrl: 'https://via.placeholder.com/150', // Immagine di fallback
        );
      }
    } catch (e) {
      print('Errore arricchimento post con dati utente: $e');
      return post.copyWith(
        username: 'Errore Caricamento',
        userProfileImageUrl: 'https://via.placeholder.com/150',
      );
    }
  }


  Future<void> _loadInitialContent() async {
    _isLoading = true;
    _errorMessage = '';
    safeNotifyListeners(); // Notifica la UI per mostrare il caricamento

    try {
      final querySnapshot = await _firestore
          .collection('posts')
          .orderBy('timestamp', descending: true)
          .limit(20)
          .get();

      List<PostModel> fetchedPosts = [];
      for (var doc in querySnapshot.docs) {
        PostModel post = PostModel.fromMap(doc.data(), doc.id);
        fetchedPosts.add(await _enrichPostWithUserData(post));
      }
      _searchResults = fetchedPosts;

      if (_searchResults.isEmpty) {
        _errorMessage = "Nessun contenuto iniziale disponibile.";
      }

    } catch (e) {
      _errorMessage = "Errore nel caricamento dei contenuti iniziali: $e";
      print(_errorMessage);
    } finally {
      _isLoading = false;
      safeNotifyListeners(); // Notifica la UI per nascondere il caricamento
    }
  }

  Future<void> performSearch(String query) async {
    if (query.isEmpty) {
      _loadInitialContent(); // Ricarica i contenuti iniziali se la query è vuota
      return;
    }

    _isLoading = true;
    _errorMessage = '';
    _searchResults = []; // Svuota i risultati precedenti
    safeNotifyListeners(); // Notifica la UI per mostrare il caricamento

    try {
      Set<PostModel> combinedResults = {};

      if (query.startsWith('#category:')) {
        final categoryQuery = query.substring(10).trim(); // Rimuove "#category:" e trimma
        final categorySnapshot = await _firestore
            .collection('posts')
            .where('category', isEqualTo: categoryQuery)
            .orderBy('timestamp', descending: true)
            .get();

        for (var doc in categorySnapshot.docs) {
          PostModel post = PostModel.fromMap(doc.data(), doc.id);
          combinedResults.add(await _enrichPostWithUserData(post));
        }

      }
      else {
        final userPostsByUsernameSnapshot = await _firestore
            .collection('posts')
            .where('username', isEqualTo: query) // Questo richiede che 'username' sia un campo nel documento del post
            .orderBy('timestamp', descending: true)
            .get();

        for (var doc in userPostsByUsernameSnapshot.docs) {
          PostModel post = PostModel.fromMap(doc.data(), doc.id);
          combinedResults.add(await _enrichPostWithUserData(post));
        }

        // Per luogo (ricerca "starts with")
        final locationQuerySnapshot = await _firestore
            .collection('posts')
            .where('place', isGreaterThanOrEqualTo: query)
            .where('place', isLessThanOrEqualTo: query + '\uf8ff')
            .orderBy('place') // Necessario per le query range
            .orderBy('timestamp', descending: true)
            .get();

        for (var doc in locationQuerySnapshot.docs) {
          PostModel post = PostModel.fromMap(doc.data(), doc.id);
          combinedResults.add(await _enrichPostWithUserData(post));
        }
      }

      _searchResults = combinedResults.toList();

      if (_searchResults.isEmpty) {
        _errorMessage = 'Nessun risultato trovato per la ricerca: "$query"';
      }

    } catch (e) {
      _errorMessage = "Errore durante la ricerca: $e";
      print(_errorMessage);
    } finally {
      _isLoading = false;
      safeNotifyListeners(); // Notifica la UI per nascondere il caricamento
    }
  }

  Future<void> toggleLikePost(String postId) async {
    if (_currentUserId == null) return;

    final postRef = _firestore.collection('posts').doc(postId);
    final userId = _currentUserId!;

    try {
      final postDoc = await postRef.get();
      if (!postDoc.exists) return;

      List<String> currentLikes = List<String>.from(postDoc.data()?['likes'] ?? []);

      if (currentLikes.contains(userId)) {
        // Rimuovi il like
        await postRef.update({
          'likes': FieldValue.arrayRemove([userId]),
        });
      } else {
        // Aggiungi il like
        await postRef.update({
          'likes': FieldValue.arrayUnion([userId]),
        });
      }

      // Aggiorna lo stato locale immediatamente per un feedback rapido
      int index = _searchResults.indexWhere((p) => p.postId == postId);
      if (index != -1) {
        PostModel updatedPost = _searchResults[index];
        List<String> updatedLikes = List.from(updatedPost.likedBy);
        if (currentLikes.contains(userId)) {
          updatedLikes.remove(userId);
        } else {
          updatedLikes.add(userId);
        }
        _searchResults[index] = updatedPost.copyWith(likedBy: updatedLikes);
        safeNotifyListeners(); // Notifica per aggiornare la UI della PostCard nel dialogo
      }


    } catch (e) {
      print('Errore durante il toggle like: $e');
      _errorMessage = 'Errore durante il "mi piace": ${e.toString()}';
      safeNotifyListeners();
    }
  }
}