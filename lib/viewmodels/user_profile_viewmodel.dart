// lib/viewmodels/user_profile_viewmodel.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:gem_app/services/notification_service.dart'; // Import corretto per NotificationService
import 'dart:io';
import 'package:gem_app/models/post_model.dart';
import 'dart:async';
import 'package:gem_app/models/user_model.dart';
import 'package:image_picker/image_picker.dart'; // Importa UserModel

class UserProfileViewModel extends ChangeNotifier {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final NotificationService _notificationService; // Usato il tipo corretto NotificationService

  String _profileUserId; // L'ID dell'utente il cui profilo è visualizzato
  User? _currentUser; // L'utente attualmente loggato
  bool _isCurrentUserProfile = false;

  // --- NUOVI CAMPI E GETTER ---
  UserModel? _user; // Rappresenta l'utente completo del profilo visualizzato
  String? _errorMessage; // Per gestire i messaggi di errore

  UserModel? get user => _user; // Getter per l'oggetto UserModel
  String? get errorMessage => _errorMessage; // Getter per il messaggio di errore
  // --- FINE NUOVI CAMPI E GETTER ---

  // I seguenti campi e getter sono mantenuti per compatibilità,
  // ma idealmente dovrebbero essere derivati da _user
  String _name = "Caricamento nome...";
  String _bio = "Caricamento biografia...";
  String _profileImageUrl = '';
  int _followersCount = 0;
  int _followingCount = 0;
  int _postsCount = 0;
  List<PostModel> _publishedPosts = [];

  bool _isLoading = true;
  bool _isEditingBio = false;
  bool _isEditingName = false;
  bool _isFollowing = false; // Indica se l'utente corrente segue questo profilo

  // Variabili per la ricerca utenti
  List<UserModel> _searchResults = [];
  bool _isSearching = false;
  Timer? _debounce; // Per il debounce della ricerca

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userProfileSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _userPostsSubscription;

  // I getter esistenti ora usano _user come fonte primaria
  String get name => _user?.username ?? _name;
  String get bio => _user?.bio ?? _bio;
  String get profileImageUrl => _user?.profileImageUrl ?? _profileImageUrl;
  int get followersCount => _user?.followersCount ?? _followersCount;
  int get followingCount => _user?.followingCount ?? _followingCount;
  int get postsCount => _user?.postsCount ?? _postsCount;

  List<PostModel> get publishedPosts => _publishedPosts;
  bool get isLoading => _isLoading;
  bool get isEditingBio => _isEditingBio;
  bool get isEditingName => _isEditingName;
  bool get isFollowing => _isFollowing;
  bool get isCurrentUserProfile => _isCurrentUserProfile;
  String get currentUserId => _currentUser?.uid ?? '';

  // Getters per la ricerca
  List<UserModel> get searchResults => _searchResults;
  bool get isSearching => _isSearching;

  UserProfileViewModel({
    required String userId,
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    NotificationService? notificationService,
  })  : _profileUserId = userId,
        _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance,
        _notificationService = notificationService ?? NotificationService(firestore: firestore ?? FirebaseFirestore.instance) {
    _currentUser = _auth.currentUser;
    _isCurrentUserProfile = (_currentUser?.uid == _profileUserId);

    if (_profileUserId.isNotEmpty) {
      _startProfileListeners();
    } else {
      _isLoading = false;
      _user = null; // Nessun utente se l'ID non è fornito
      _errorMessage = 'ID utente non fornito.'; // Imposta il messaggio di errore
      safeNotifyListeners();
      print("UserProfileViewModel: ID utente non fornito.");
    }
  }

  void _startProfileListeners() {
    _isLoading = true;
    _errorMessage = null; // Resetta l'errore all'inizio del caricamento
    safeNotifyListeners();

    _userProfileSubscription?.cancel();
    _userProfileSubscription = _firestore
        .collection('users')
        .doc(_profileUserId)
        .snapshots()
        .listen((userDoc) async {
      if (!_disposed) {
        if (userDoc.exists) {
          // Crea un UserModel dall'DocumentSnapshot
          _user = UserModel.fromDocument(userDoc); // Usa fromDocument
          // Gli altri campi (_name, _bio, ecc.) verranno aggiornati tramite i getter
          // che ora leggono da _user.

          if (!_isCurrentUserProfile) {
            await _checkFollowingStatus();
          } else {
            _isFollowing = false;
          }
          _errorMessage = null; // Nessun errore se il caricamento ha successo
        } else {
          _user = null; // Utente non trovato
          _errorMessage = 'Profilo utente non trovato o eliminato.'; // Imposta errore
          print("Profilo utente $_profileUserId non trovato o eliminato.");
        }
        _isLoading = false;
        safeNotifyListeners();
      }
    }, onError: (error) {
      print("Errore nella sottoscrizione al profilo utente: $error");
      _user = null; // Resetta l'utente in caso di errore
      _errorMessage = 'Errore durante il caricamento del profilo: $error'; // Cattura l'errore
      _isLoading = false;
      safeNotifyListeners();
    });

    _userPostsSubscription?.cancel();
    _userPostsSubscription = _firestore
        .collection('posts')
        .where('userId', isEqualTo: _profileUserId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen((postsSnapshot) {
      if (!_disposed) {
        _publishedPosts = postsSnapshot.docs
            .map((doc) => PostModel.fromMap(doc.data(), doc.id))
            .toList();

        // Aggiorna il postsCount nell'oggetto UserModel (se esiste) e in Firestore
        if (_user != null && _user!.postsCount != _publishedPosts.length) {
          _user = _user!.copyWith(postsCount: _publishedPosts.length); // Aggiorna l'oggetto locale
           _firestore.collection('users').doc(_profileUserId).update({
             'postsCount': _publishedPosts.length,
           }).catchError((e) => print("Errore aggiornamento postsCount in Firestore: $e"));
        } else if (_user == null) {
            // Se _user è nullo (es. errore di caricamento iniziale),
            // ma abbiamo i post, aggiorniamo il campo privato _postsCount.
            // Questo è un fallback.
            _postsCount = _publishedPosts.length;
        }

        safeNotifyListeners();
      }
    }, onError: (error) {
      print("Errore nella sottoscrizione ai post utente: $error");
      // Potresti voler impostare un messaggio di errore anche qui, se i post non si caricano.
      // _errorMessage = 'Errore durante il caricamento dei post: $error';
      safeNotifyListeners();
    });
  }

  // Aggiunto per la ricerca utenti
  Future<void> searchUsers(String query) async {
    if (query.trim().isEmpty) {
      _searchResults = [];
      _isSearching = false;
      safeNotifyListeners();
      if (_debounce?.isActive ?? false) _debounce!.cancel();
      return;
    }

    _isSearching = true;
    safeNotifyListeners();

    // Debounce per evitare chiamate eccessive a Firestore
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      try {
        final lowerCaseQuery = query.toLowerCase();
        // Cerca utenti il cui username inizia con la query
        final QuerySnapshot result = await _firestore
            .collection('users')
            .where('username', isGreaterThanOrEqualTo: lowerCaseQuery)
            .where('username', isLessThan: lowerCaseQuery + '\uf8ff')
            .limit(10) // Limita i risultati per performance
            .get();

        _searchResults = result.docs
            .map((doc) => UserModel.fromDocument(doc)) // Usare fromDocument
            .where((user) => user.uid != _currentUser?.uid) // Escludi l'utente corrente (assumendo UserModel.uid)
            .toList();
      } catch (e) {
        print("Errore durante la ricerca utenti: $e");
        _searchResults = [];
        _errorMessage = 'Errore durante la ricerca utenti: $e'; // Imposta l'errore per la ricerca
      } finally {
        _isSearching = false;
        safeNotifyListeners();
      }
    });
  }

  // Metodo per cancellare i risultati della ricerca
  void clearSearchResults() {
    _searchResults = [];
    _isSearching = false;
    safeNotifyListeners();
    if (_debounce?.isActive ?? false) _debounce!.cancel();
  }

  void toggleEditBio() {
    _isEditingBio = !_isEditingBio;
    safeNotifyListeners();
  }

  void toggleEditName() {
    _isEditingName = !_isEditingName;
    safeNotifyListeners();
  }

  Future<void> refreshProfile() async {
    if (_profileUserId.isNotEmpty) {
      _isLoading = true; // Imposta isLoading a true per mostrare il caricamento
      _errorMessage = null; // Resetta il messaggio di errore
      safeNotifyListeners();
      // Riavvia i listener per ricaricare i dati
      _startProfileListeners();
    }
  }

  Future<void> updateProfile({String? newName, String? newBio}) async {
    try {
      final updates = <String, dynamic>{};
      if (newName != null) updates['username'] = newName;
      if (newBio != null) updates['bio'] = newBio;

      if (updates.isNotEmpty) {
        await _firestore.collection('users').doc(_profileUserId).update(updates);
        // Il listener _userProfileSubscription aggiornerà automaticamente _user.
      }
    } catch (e) {
      print("Errore aggiornamento profilo: $e");
      _errorMessage = 'Errore durante l\'aggiornamento del profilo: $e';
      safeNotifyListeners();
    }
  }

  Future<void> pickAndUploadImage() async {
    if (!_isCurrentUserProfile || _profileUserId.isEmpty) return;

    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      File imageFile = File(pickedFile.path);
      try {
        final ref = _storage.ref().child('profile_images/${_profileUserId}.jpg');
        await ref.putFile(imageFile);
        final url = await ref.getDownloadURL();
        await _firestore.collection('users').doc(_profileUserId).update({
          'profileImageUrl': url,
        });
        // Il listener aggiornerà _user e quindi _profileImageUrl
      } catch (e) {
        print("Errore caricamento immagine: $e");
        _errorMessage = 'Errore durante il caricamento dell\'immagine: $e';
        safeNotifyListeners();
      }
    }
  }

  Future<void> _checkFollowingStatus() async {
    if (_currentUser == null || _profileUserId.isEmpty || _profileUserId == _currentUser!.uid) {
      _isFollowing = false;
      safeNotifyListeners();
      return;
    }

    try {
      final followingDoc = await _firestore
          .collection('users')
          .doc(_currentUser!.uid)
          .collection('following')
          .doc(_profileUserId)
          .get();

      _isFollowing = followingDoc.exists;
    } catch (e) {
      print("Errore durante il controllo dello stato di follow: $e");
      _isFollowing = false;
      // Per questo errore specifico, potresti decidere di non mostrare un messaggio di errore all'utente,
      // in quanto è un controllo interno e non critico per la UI principale.
    }
    safeNotifyListeners();
  }

  Future<void> toggleFollow() async {
    if (_currentUser == null || _profileUserId.isEmpty) return;

    final currentUserId = _currentUser!.uid;
    final profileUserId = _profileUserId;

    if (currentUserId == profileUserId) return;

    try {
      if (_isFollowing) {
        // Logica per l'unfollow
        await _firestore
            .collection('users')
            .doc(profileUserId)
            .collection('followers')
            .doc(currentUserId)
            .delete();

        await _firestore
            .collection('users')
            .doc(currentUserId)
            .collection('following')
            .doc(profileUserId)
            .delete();

        await _firestore.collection('users').doc(profileUserId).update({
          'followersCount': FieldValue.increment(-1),
        });
        await _firestore.collection('users').doc(currentUserId).update({
          'followingCount': FieldValue.increment(-1),
        });

        _isFollowing = false;
        safeNotifyListeners();
      } else {
        // Logica per il follow
        await _firestore
            .collection('users')
            .doc(profileUserId)
            .collection('followers')
            .doc(currentUserId)
            .set({'timestamp': FieldValue.serverTimestamp()});

        await _firestore
            .collection('users')
            .doc(currentUserId)
            .collection('following')
            .doc(profileUserId)
            .set({'timestamp': FieldValue.serverTimestamp()});

        await _firestore.collection('users').doc(profileUserId).update({
          'followersCount': FieldValue.increment(1),
        });
        await _firestore.collection('users').doc(currentUserId).update({
          'followingCount': FieldValue.increment(1),
        });

        if (currentUserId != profileUserId) {
          // Invia notifica di follow
          await _notificationService.createNotification(
            recipientId: profileUserId,
            senderId: currentUserId,
            type: 'follow',
          );
        }

        _isFollowing = true;
        safeNotifyListeners();
      }
    } catch (e) {
      print("Errore nel toggleFollow: $e");
      _errorMessage = 'Errore durante il follow/unfollow: $e';
      safeNotifyListeners();
    }
  }

  Future<void> deletePost(String postId, String imageUrl) async {
    try {
      await _firestore.collection('posts').doc(postId).delete();

      if (imageUrl.isNotEmpty) {
        final ref = _storage.refFromURL(imageUrl);
        await ref.delete();
      }

      if (_profileUserId.isNotEmpty) {
        await _firestore.collection('users').doc(_profileUserId).update({
          'postsCount': FieldValue.increment(-1),
        });
      }
      // Il listener per i post aggiornerà automaticamente _publishedPosts e postsCount
    } catch (e) {
      print('DEBUG: Errore durante l\'eliminazione della foto: $e');
      _errorMessage = 'Errore durante l\'eliminazione del post: $e';
      safeNotifyListeners();
    }
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _userProfileSubscription?.cancel();
    _userPostsSubscription?.cancel();
    _debounce?.cancel(); // Annulla il timer di debounce
    super.dispose();
  }

  void safeNotifyListeners() {
    if (!_disposed) notifyListeners();
  }
}