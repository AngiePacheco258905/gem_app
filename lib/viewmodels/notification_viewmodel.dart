import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gem_app/models/post_model.dart';
import 'package:gem_app/services/notification_item.dart';
import 'dart:async'; // Importa per StreamSubscription

class NotificationViewModel extends ChangeNotifier {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  // Inizializza lo stream con un valore vuoto per evitare errori di "late initialization"
  // e per gestire lo stato iniziale prima che l'utente sia loggato.
  late Stream<List<NotificationItem>> _notificationsStream;
  Stream<List<NotificationItem>> get notificationsStream => _notificationsStream;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _currentUserId; // L'ID dell'utente corrente
  String? get currentUserId => _currentUserId;

  bool _disposed = false;
  StreamSubscription? _authStateSubscription; // Per ascoltare i cambiamenti di autenticazione

  NotificationViewModel({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance {
    _notificationsStream = Stream.value([]); // Inizializza con uno stream vuoto
    _listenToAuthChanges(); // Inizia ad ascoltare i cambiamenti di autenticazione
  }

  // Metodo per ascoltare i cambiamenti dello stato di autenticazione
  void _listenToAuthChanges() {
    _authStateSubscription = _auth.authStateChanges().listen((user) {
      _currentUserId = user?.uid; // Aggiorna l'ID utente
      _setupNotificationsStream(); // Riconfigura lo stream delle notifiche
      safeNotifyListeners(); // Notifica i listener ogni volta che lo stato di autenticazione cambia
    });
  }

  // Metodo per configurare lo stream delle notifiche in base all'ID utente corrente
  void _setupNotificationsStream() {
    if (_currentUserId == null) {
      // Se l'utente non è loggato, imposta un messaggio di errore e uno stream vuoto
      _errorMessage = 'Accedi per visualizzare le notifiche.';
      _notificationsStream = Stream.value([]);
      // Non chiamare safeNotifyListeners qui, perché _listenToAuthChanges lo farà già
      return;
    }

    // Se l'utente è loggato, resetta l'errore e imposta lo stream reale
    _errorMessage = null;

    _notificationsStream = _firestore
        .collection('users')
        .doc(_currentUserId) // Usa l'ID utente corrente per accedere alla sottocollezione
        .collection('notifications')
        .orderBy('timestamp', descending: true) // Ordina per timestamp più recente
        .snapshots() // Ottieni lo stream di snapshot
        .map((snapshot) {
          // Mappa ogni documento in un oggetto NotificationItem
          return snapshot.docs
              .map((doc) => NotificationItem.fromDocument(doc))
              .toList();
        });
    // Non chiamare safeNotifyListeners qui, perché _listenToAuthChanges lo farà già
  }

  // Metodo per marcare una notifica come letta
  Future<void> markNotificationAsRead(String notificationId) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      _errorMessage = 'ID utente non disponibile per marcare la notifica come letta.';
      safeNotifyListeners();
      return;
    }
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId)
          .update({'read': true});
    } catch (e) {
      _errorMessage = 'Errore nel marcare la notifica come letta: $e';
      safeNotifyListeners();
    }
  }

  // Metodo per recuperare un post tramite ID
  Future<PostModel?> getPostById(String postId) async {
    _isLoading = true;
    safeNotifyListeners();

    try {
      final doc = await _firestore.collection('posts').doc(postId).get();
      _isLoading = false;
      if (doc.exists) {
        return PostModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Errore nel recupero del post: $e';
      safeNotifyListeners();
      return null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _authStateSubscription?.cancel(); // Annulla la sottoscrizione per evitare memory leaks
    super.dispose();
  }

  // Metodo per notificare i listener in modo sicuro (solo se il ViewModel non è stato smaltito)
  void safeNotifyListeners() {
    if (!_disposed) notifyListeners();
  }
}