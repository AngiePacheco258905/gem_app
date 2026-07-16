import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegisterViewModel extends ChangeNotifier {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void safeNotifyListeners() {
    if (!_disposed) notifyListeners();
  }

  RegisterViewModel({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  String _errorMessage = "";
  String get errorMessage => _errorMessage;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<bool> registerUser({
    required String email,
    required String password,
    required String confirmPassword,
    required String username,
  }) async {
    _errorMessage = ""; // Resetta l'errore all'inizio di ogni tentativo
    _isLoading = true;
    safeNotifyListeners(); // Notifica la UI per mostrare il caricamento

    if (email.isEmpty || password.isEmpty || username.isEmpty) {
      _errorMessage = "Please fill in all fields (email, password, username).";
      _isLoading = false;
      safeNotifyListeners();
      return false;
    }
    if (password != confirmPassword) {
      _errorMessage = "Passwords do not match.";
      _isLoading = false;
      safeNotifyListeners();
      return false;
    }

    try {
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Salva le informazioni utente in Firestore
      await _firestore.collection('users').doc(userCredential.user!.uid).set({
        'username': username.trim(),
        'email': email.trim(),
        'profileImageUrl': '', // Aggiungi un'URL immagine di profilo predefinita
        'bio': '', // Aggiungi una bio predefinita
        'followers': [], // Lista vuota per i follower
        'following': [], // Lista vuota per gli utenti seguiti
        'timestamp': FieldValue.serverTimestamp(), // Data di creazione dell'account
      });

      _isLoading = false;
      safeNotifyListeners(); // Notifica la UI che il caricamento è finito
      return true; // Registrazione riuscita

    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        _errorMessage = "The email address is already in use.";
      } else if (e.code == 'invalid-email') {
        _errorMessage = "The email address is not valid.";
      } else if (e.code == 'operation-not-allowed') {
        _errorMessage = "Email/password accounts are not enabled.";
      } else if (e.code == 'weak-password') {
        _errorMessage = "The password is too weak.";
      } else {
        _errorMessage = "Registration failed: ${e.message ?? 'Unknown error'}.";
      }
      _isLoading = false;
      safeNotifyListeners(); // Notifica la UI con l'errore
      return false; // Registrazione fallita
    } catch (e) {
      _errorMessage = "An unexpected error occurred: $e";
      _isLoading = false;
      safeNotifyListeners();
      return false; // Registrazione fallita
    }
  }
}