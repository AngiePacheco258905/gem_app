import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rxdart/rxdart.dart';
import 'package:gem_app/models/post_model.dart';
import 'package:gem_app/services/notification_service.dart';
import 'package:flutter/foundation.dart'; // Per listEquals
import 'dart:async'; // Importa per StreamSubscription
import 'package:firebase_storage/firebase_storage.dart'; // Per eliminare le immagini

class HomeViewModel extends ChangeNotifier {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final NotificationService _notificationService;

  User? _currentUser;
  String? _currentUsername;
  List<String> _following = []; // Lista degli UID degli utenti seguiti

  // BehaviorSubject per gestire lo stream combinato dei post
  final BehaviorSubject<List<PostModel>> _postsController = BehaviorSubject<List<PostModel>>();
  Stream<List<PostModel>> get postsStream => _postsController.stream;

  bool _disposed = false; // Flag per controllare se il ViewModel è stato dismesso

  User? get currentUser => _currentUser;
  String? get currentUsername => _currentUsername;
  List<String> get following => _following; // Esposto per debug o UI se necessario

  // Variabili per le sottoscrizioni agli stream, per poterle annullare in dispose()
  StreamSubscription<User?>? _authStateSubscription;
  StreamSubscription<List<PostModel>>? _combinedPostsSubscription;
  // Sottoscrizione per la sottocollezione 'following'
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _followingSubscription;

  HomeViewModel({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    NotificationService? notificationService,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance,
        _notificationService = notificationService ?? NotificationService(firestore: firestore ?? FirebaseFirestore.instance) {
    
    // Inizializza _currentUser con l'utente corrente al momento della creazione del ViewModel
    _currentUser = _auth.currentUser;

    // Ascolta i cambiamenti dello stato di autenticazione di Firebase.
    _authStateSubscription = _auth.authStateChanges().listen((User? user) {
      _currentUser = user; // Aggiorna l'utente corrente nel ViewModel
      if (user != null) {
        // Se l'utente è loggato, carica il suo profilo e imposta le sottoscrizioni necessarie
        _loadCurrentUserProfile();
        // Avvia la sottoscrizione ai seguiti solo se l'utente è loggato
        _setupFollowingSubscription(user.uid);
      } else {
        // Se l'utente si è disconnesso, resetta tutti i dati del feed
        _currentUsername = null;
        _following = [];
        _postsController.add([]); // Emetti una lista vuota per pulire la UI
        // Cancella tutte le sottoscrizioni attive per prevenire memory leaks
        _combinedPostsSubscription?.cancel();
        _followingSubscription?.cancel();
        safeNotifyListeners(); // Notifica i listener del cambiamento di stato
      }
    });

    // Se l'utente è già loggato all'avvio dell'app (es. app riavviata o in background),
    // carica i dati iniziali subito.
    if (_currentUser != null) {
      _loadCurrentUserProfile();
      _setupFollowingSubscription(_currentUser!.uid);
    }
  }

  // Metodo per ricaricare esplicitamente il feed (es. tramite RefreshIndicator)
  Future<void> refreshFeed() async {
    if (_currentUser != null) {
      // Forza il ricaricamento del profilo e, di conseguenza, dei post
      await _loadCurrentUserProfile(forceReload: true);
    } else {
      // Se non c'è utente, svuota il feed
      _postsController.add([]);
      safeNotifyListeners();
    }
  }

  // Carica il profilo dell'utente corrente e la lista degli utenti seguiti
  Future<void> _loadCurrentUserProfile({bool forceReload = false}) async {
    // Non procedere se l'utente non è loggato
    if (_currentUser == null) {
      print("DEBUG: _loadCurrentUserProfile chiamato ma _currentUser è null.");
      return;
    }

    try {
      // Ottieni il documento dell'utente dalla collezione 'users'
      final userDoc = await _firestore.collection('users').doc(_currentUser!.uid).get();

      if (userDoc.exists) {
        final Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
        _currentUsername = userData['username'] ?? 'Utente';

        // Accedi alla sottocollezione 'following' per ottenere gli utenti seguiti
        final QuerySnapshot followingSnapshot = await _firestore
            .collection('users')
            .doc(_currentUser!.uid)
            .collection('following') // Accedi alla sottocollezione
            .get();

        // Mappa i documenti della sottocollezione ai loro ID (che sono gli UID degli utenti seguiti)
        final List<String> newFollowing = followingSnapshot.docs
            .map((doc) => doc.id)
            .whereType<String>() // Assicura che tutti gli ID siano Stringhe
            .toList();

        print('DEBUG: Lista "following" caricata dalla sottocollezione: $newFollowing');

        // Se la lista dei seguiti è cambiata o stiamo forzando un ricaricamento,
        // aggiorna lo stato e riconfigura lo stream dei post.
        if (forceReload || !listEquals(_following, newFollowing)) {
          _following = newFollowing;
          safeNotifyListeners();
          _setupPostsStream(); // Riconfigura lo stream dei post
        } else if (_postsController.valueOrNull == null || _postsController.valueOrNull!.isEmpty) {
          // Se i dati non sono cambiati ma lo stream è vuoto (es. al primo avvio senza reload), configuriamolo
          _setupPostsStream();
        }
      } else {
        // Se il documento utente non esiste, resetta lo username e i seguiti
        _currentUsername = 'Utente';
        _following = [];
        _postsController.add([]);
        safeNotifyListeners();
        _setupPostsStream(); // lo stream deve essere impostato (mostrerà solo i propri post)
      }
    } catch (e) {
      print("Errore nel caricamento del profilo utente corrente o dei seguiti dalla sottocollezione: $e");
      _postsController.addError("Errore nel caricamento del feed: $e");
      safeNotifyListeners();
    }
  }

  // Configura e gestisce lo stream combinato dei post per utenti seguiti + utente corrente
  void _setupPostsStream() {
    // Annulla le sottoscrizioni precedenti per evitare duplicati o memory leak
    _combinedPostsSubscription?.cancel();

    if (_currentUser == null) {
      _postsController.add([]); // Nessun utente loggato, nessun post da mostrare
      return;
    }

    final String currentUserId = _currentUser!.uid;

    // Prepara la lista di ID degli utenti da cui recuperare i post.
    // Include sempre l'utente corrente per vedere i propri post.
    final List<String> userIdsToQuery = List<String>.from(_following)..add(currentUserId);
    print('DEBUG: User IDs per la query Firestore: $userIdsToQuery');

    // Se non ci sono utenti validi da cui recuperare post, emetti uno stream vuoto
    if (userIdsToQuery.isEmpty) {
      _postsController.add([]);
      return;
    }

    // lista di userIdsToQuery in blocchi di massimo 10 ID
    // (limite della clausola `whereIn` di Firestore)
    final List<List<String>> chunks = [];
    for (int i = 0; i < userIdsToQuery.length; i += 10) {
      chunks.add(userIdsToQuery.sublist(i, (i + 10 > userIdsToQuery.length) ? userIdsToQuery.length : i + 10));
    }

    // Crea uno stream di PostModel per ogni chunk di ID
    final List<Stream<List<PostModel>>> streams = chunks.map((chunk) {
      return _firestore
          .collection('posts')
          .where('userId', whereIn: chunk) // Filtra i post per gli utenti nel chunk
          .orderBy('timestamp', descending: true) // Ordina i post dal più recente
          .limit(50) // Limita il numero di post per query per prestazioni migliori
          .snapshots() // Ottieni uno stream di snapshot
          .map((snapshot) => snapshot.docs.map((doc) => PostModel.fromMap(doc.data()!, doc.id)).toList());
    }).toList();

    // Combina tutti gli stream in uno solo usando Rx.combineLatestList.
    // Questo emetterà una nuova lista quando uno qualsiasi degli stream sorgente emette un nuovo valore.
    _combinedPostsSubscription = Rx.combineLatestList(streams)
        .map((listOfLists) {
          final allPosts = <PostModel>[];
          for (final list in listOfLists) {
            allPosts.addAll(list); // Aggiungi tutti i post da ogni stream
          }
          // Rimuovi duplicati (se presenti, anche se improbabile per 'userId')
          final uniquePosts = <String, PostModel>{};
          for (var post in allPosts) {
            uniquePosts[post.postId] = post;
          }
          final combinedAndSorted = uniquePosts.values.toList();
          // Ordina tutti i post combinati per timestamp (il più recente in cima)
          combinedAndSorted.sort((a, b) {
            if (b.timestamp == null && a.timestamp == null) return 0;
            if (b.timestamp == null) return -1; // Post senza timestamp alla fine
            if (a.timestamp == null) return 1; // Post senza timestamp alla fine
            return b.timestamp!.compareTo(a.timestamp!); // Ordine decrescente
          });
          return combinedAndSorted;
        })
        .listen((posts) {
          _postsController.add(posts); // Emetti i post combinati e ordinati nel controller
        }, onError: (error) {
          _postsController.addError("Errore nel caricamento dei post combinati: $error");
          print("Errore nel caricamento dei post combinati: $error");
        });
  }

  // Sottoscrizione separata per aggiornare la lista degli utenti seguiti in tempo reale.
  // Se la sottocollezione 'following' cambia, riconfiguriamo lo stream dei post.
  void _setupFollowingSubscription(String currentUserId) {
    // Annulla la sottoscrizione precedente prima di crearne una nuova
    _followingSubscription?.cancel();

    // OSS.currentUserId non sia nullo o vuoto
    if (currentUserId.isEmpty) {
      print("Errore: currentUserId è vuoto in _setupFollowingSubscription.");
      return;
    }

    // Ascolta i cambiamenti nella sottocollezione 'following' dell'utente corrente
    _followingSubscription = _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('following') // Accedi alla sottocollezione 'following'
        .snapshots() // Ottieni uno stream di QuerySnapshot
        .listen((snapshot) {
      if (!_disposed) {
        // Mappa i documenti della sottocollezione ai loro ID (che sono gli UID degli utenti seguiti)
        final List<String> newFollowing = snapshot.docs
            .map((doc) => doc.id)
            .whereType<String>() // Assicurati che tutti gli ID siano Stringhe
            .toList();

        // Confronta la nuova lista con quella esistente per evitare aggiornamenti ridondanti
        if (!listEquals(_following, newFollowing)) {
          _following = newFollowing; // Aggiorna la lista dei seguiti
          print('DEBUG: Sottoscrizione following (sottocollezione) aggiornata: $_following');
          _setupPostsStream(); // Riconfigura lo stream dei post con la nuova lista
          safeNotifyListeners(); // Notifica i listener del cambiamento
        }
      }
    }, onError: (error) {
      print("Errore nella sottoscrizione ai seguiti (sottocollezione): $error");
    });
  }

  // Gestisce l'azione di "Mi piace" (aggiunta/rimozione)
  Future<void> toggleLike(String postId, String userId, String postOwnerId, String? postImageUrl) async {
    if (_currentUser == null) {
      print("Utente non autenticato. Impossibile mettere like.");
      return;
    }

    final postRef = _firestore.collection('posts').doc(postId);
    bool likedBeforeAction = false;

    try {
      await _firestore.runTransaction((transaction) async {
        DocumentSnapshot freshPostSnap = await transaction.get(postRef);

        if (!freshPostSnap.exists) {
          throw Exception("Il post non esiste più!");
        }

        final Map<String, dynamic> postData = freshPostSnap.data() as Map<String, dynamic>;

        List<String> likedBy = (postData['likedBy'] is Iterable)
            ? List<String>.from(postData['likedBy'].map((item) => item.toString()))
            : <String>[];
        int currentLikes = postData['likesCount'] ?? 0;

        likedBeforeAction = likedBy.contains(userId);

        if (likedBeforeAction) {
          likedBy.remove(userId);
          currentLikes = currentLikes > 0 ? currentLikes - 1 : 0;
        } else {
          likedBy.add(userId);
          currentLikes = currentLikes + 1;
        }

        transaction.update(postRef, {
          'likedBy': likedBy,
          'likesCount': currentLikes,
        });
      });

      // Se l'utente ha messo like e non è il proprietario del post, crea una notifica
      if (!likedBeforeAction && userId != postOwnerId) {
        await _notificationService.createNotification(
          recipientId: postOwnerId,
          senderId: userId,
          type: 'like',
          postId: postId,
          postImageUrl: postImageUrl,
        );
      }
    } catch (e) {
      print("Errore durante l'operazione di like: $e");
    }
  }

  // Metodo per eliminare un post
  Future<void> deletePost(String postId) async {
    try {
      final DocumentSnapshot postDoc = await _firestore.collection('posts').doc(postId).get();
      final Map<String, dynamic>? postData = postDoc.data() as Map<String, dynamic>?;
      final String? imageUrl = postData?['imageUrl'] as String?;

      await _firestore.collection('posts').doc(postId).delete();
      print('Post $postId eliminato con successo da Firestore.');

      if (imageUrl != null && imageUrl.isNotEmpty) {
        try {
          final Reference ref = _storage.refFromURL(imageUrl);
          await ref.delete();
          print('Immagine associata al post $postId eliminata da Storage.');
        } catch (storageError) {
          print('Attenzione: Impossibile eliminare l\'immagine da Storage per post $postId: $storageError');
        }
      }
    } catch (e) {
      print('Errore durante l\'eliminazione del post $postId: $e');
    }
  }

  // Gestisce il logout dell'utente
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      // Il listener di authStateChanges gestirà il reset del ViewModel
    } catch (e) {
      print("Errore durante il logout: $e");
    }
  }

  @override
  void dispose() {
    _disposed = true; // Imposta il flag di dismissione
    _authStateSubscription?.cancel(); // Annulla la sottoscrizione allo stato di autenticazione
    _combinedPostsSubscription?.cancel(); // Annulla la sottoscrizione ai post combinati
    _followingSubscription?.cancel(); // Annulla la sottoscrizione ai seguiti
    _postsController.close(); // Chiudi il BehaviorSubject
    super.dispose(); // Chiama il dispose del padre
  }

  // Metodo di utilità per notificare i listener in sicurezza
  void safeNotifyListeners() {
    if (!_disposed) {
      notifyListeners();
    }
  }
}