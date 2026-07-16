import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:gem_app/services/post_services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NewPostViewModel extends ChangeNotifier {
  final PostService _postService;
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  NewPostViewModel({
    PostService? postService,
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _postService = postService ?? PostService(),
        _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  // Stato gestito dal ViewModel
  File? _pickedImage;
  File? get pickedImage => _pickedImage;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  LatLng? _selectedPlaceCoordinates;
  LatLng? get selectedPlaceCoordinates => _selectedPlaceCoordinates;

  String? _selectedPlaceDisplay;
  String? get selectedPlaceDisplay => _selectedPlaceDisplay;

  String? _selectedCategory;
  String? get selectedCategory => _selectedCategory;

  String? _currentUsername;
  String? get currentUsername => _currentUsername;

  final List<String> _categories = ['Ristoro', 'Natura', 'Monumento', 'Hotel', 'Altro'];
  List<String> get categories => _categories;

  // Inizializzazione del ViewModel
  // Questo metodo viene chiamato dalla View dopo che il ViewModel è stato creato.
  Future<void> init() async {
    await _getCurrentUsername();
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void safeNotifyListeners() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _getCurrentUsername() async {
    final currentUser = _auth.currentUser;
    if (currentUser != null) {
      final userDoc = await _firestore.collection('users').doc(currentUser.uid).get();
      _currentUsername = userDoc.data()?['username'];
      safeNotifyListeners(); // Modifica qui
    }
  }

  Future<void> pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: source);
    if (pickedFile != null) {
      _pickedImage = File(pickedFile.path);
      safeNotifyListeners(); // Modifica qui
    }
  }

  Future<void> selectPlace(LatLng coordinates) async {
    _selectedPlaceCoordinates = coordinates;
    safeNotifyListeners();

    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(coordinates.latitude, coordinates.longitude);
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        _selectedPlaceDisplay = "${place.street}, ${place.locality}, ${place.country}";
      } else {
        _selectedPlaceDisplay = "Luogo sconosciuto (${coordinates.latitude.toStringAsFixed(4)}, ${coordinates.longitude.toStringAsFixed(4)})";
      }
    } catch (e) {
      _selectedPlaceDisplay = "Errore geocodifica (${coordinates.latitude.toStringAsFixed(4)}, ${coordinates.longitude.toStringAsFixed(4)})";
      print('Errore durante la geocodifica: $e');
    }
    safeNotifyListeners();
  }

  void setSelectedCategory(String? category) {
    _selectedCategory = category;
    safeNotifyListeners(); // Modifica qui
  }

  Future<String?> publishPost({required String description}) async {
    _isLoading = true;
    safeNotifyListeners();

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _isLoading = false;
      safeNotifyListeners();
      return 'Sessione scaduta o nome utente non disponibile. Effettua di nuovo il login.';
    }

    if (_pickedImage == null || description.trim().isEmpty) {
      _isLoading = false;
      safeNotifyListeners();
      return 'Seleziona un\'immagine e scrivi una descrizione.';
    }

    if (_selectedCategory == null || _selectedCategory!.isEmpty) {
      _isLoading = false;
      safeNotifyListeners();
      return 'Seleziona una categoria per il post.';
    }

    try {
      await _postService.publishPost(
        description: description,
        imageFile: _pickedImage!,
        userId: user.uid,
        username: _currentUsername!,
        place: _selectedPlaceDisplay,
        latitude: _selectedPlaceCoordinates?.latitude,
        longitude: _selectedPlaceCoordinates?.longitude,
        category: _selectedCategory,
      );

      // Resetta lo stato dopo una pubblicazione riuscita
      _pickedImage = null;
      _selectedPlaceCoordinates = null;
      _selectedPlaceDisplay = null;
      _selectedCategory = null;

      _isLoading = false;
      safeNotifyListeners();
      return 'Post pubblicato con successo!';

    } catch (e) {
      _isLoading = false;
      safeNotifyListeners();
      return 'Errore durante la pubblicazione del post: $e';
    }
  }
}