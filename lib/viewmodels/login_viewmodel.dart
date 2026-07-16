import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Se hai bisogno di Firestore nel VM

class LoginViewModel extends ChangeNotifier {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore; //dipendenza di LoginPage

  // Stato esposto alla UI
  String _errorMessage = "";
  bool _isLoading = false;
  bool _obscurePassword = true;

  bool _disposed = false;

  String get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get obscurePassword => _obscurePassword;

  // Costruttore con Dependency Injection
  LoginViewModel({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void safeNotifyListeners() {
    if (!_disposed) notifyListeners();
  }

  // Metodo per il login
  Future<User?> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = ""; // Resetta il messaggio di errore ad ogni tentativo di login
    safeNotifyListeners();

    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      _isLoading = false;
      safeNotifyListeners();
      return userCredential.user;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      String message;
      if (e.code == 'invalid-email') {
        message = "L'indirizzo email non è valido.";
      } else if (e.code == 'user-disabled') {
        message = "L'utente è stato disabilitato.";
      } else if (e.code == 'user-not-found') {
        message = "Nessun utente trovato con questa email.";
      } else if (e.code == 'wrong-password') {
        message = "Password errata.";
      } else if (e.code == 'invalid-credential') {
        message = "Le credenziali fornite non sono corrette, malformate o scadute.";
      } else {
        message = "Login fallito. Riprova.";
        print("Login error: ${e.code}"); // Per debug
      }
      _errorMessage = message;
      safeNotifyListeners();
      return null;
    } catch (e) {
      _isLoading = false;
      _errorMessage = "Login fallito. Controlla email e password.";
      print("Login error: $e");
      safeNotifyListeners();
      return null;
    }
  }

  // Metodo per il reset della password
  Future<bool> sendPasswordResetEmail(String email) async {
    _errorMessage = ""; // Resetta il messaggio di errore
    _isLoading = true;
    safeNotifyListeners();

    try {
      await _auth.sendPasswordResetEmail(email: email);
      _isLoading = false;
      safeNotifyListeners();
      return true; // Successo
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      String message;
      if (e.code == 'invalid-email') {
        message = "L'indirizzo email non è valido.";
      } else if (e.code == 'user-not-found') {
        message = "Nessun utente trovato con questa email.";
      } else {
        message = "Errore durante l'invio dell'email di reset: ${e.message}";
        print("Password reset error: ${e.code}");
      }
      _errorMessage = message;
      safeNotifyListeners();
      return false; // Fallimento
    } catch (e) {
      _isLoading = false;
      _errorMessage = "Errore sconosciuto durante il reset della password.";
      print("Password reset error: $e");
      safeNotifyListeners();
      return false; // Fallimento
    }
  }

  // Metodo per cambiare la visibilità della password
  void toggleObscurePassword() {
    _obscurePassword = !_obscurePassword;
    safeNotifyListeners();
  }
}