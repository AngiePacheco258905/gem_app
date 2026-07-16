import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserSearchViewModel extends ChangeNotifier {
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

  UserSearchViewModel({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  // Stream che fornisce la lista degli utenti
  Stream<QuerySnapshot>? _usersStream;
  Stream<QuerySnapshot>? get usersStream => _usersStream;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String _errorMessage = '';
  String get errorMessage => _errorMessage;

  void init() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateUsersStream('');
    });
  }

  void setSearchQuery(String query) {
    _searchQuery = query.trim().toLowerCase();
    _updateUsersStream(_searchQuery);
    safeNotifyListeners();
  }

  void _updateUsersStream(String query) {
    _isLoading = true;
    _errorMessage = '';

    if (query.isEmpty) {
      _usersStream = _firestore.collection('users').snapshots();
    } else {
      _usersStream = _firestore
          .collection('users')
          .where('username', isGreaterThanOrEqualTo: query)
          .where('username', isLessThan: query + '\uf8ff')
          .snapshots();
    }
    safeNotifyListeners();
  }
}