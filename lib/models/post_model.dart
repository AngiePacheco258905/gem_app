// lib/models/post_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class PostModel {
  final String postId;
  final String userId; // ID dell'utente che ha creato il post
  final String description;
  final String imageUrl;
  final Timestamp timestamp;
  final List<String> likedBy; // Lista di user IDs che hanno messo like
  final int likesCount;
  final int commentsCount;
  final String? username; // Nome utente dell'autore
  final String? userProfileImageUrl; // URL immagine profilo dell'autore
  final String? place; //Luogo del post
  final String? category; // Categoria del post

  PostModel({
    required this.postId,
    required this.userId,
    required this.description,
    required this.imageUrl,
    required this.timestamp,
    this.likedBy = const [],
    this.likesCount = 0,
    this.commentsCount = 0,
    this.username,
    this.userProfileImageUrl,
    this.place, 
    this.category,
  });

  bool isLikedBy(String? currentUserId) {
    if (currentUserId == null) return false;
    return likedBy.contains(currentUserId);
  }

  String get displayUserProfileImageUrl {
    return userProfileImageUrl?.isNotEmpty == true
        ? userProfileImageUrl!
        : 'https://via.placeholder.com/150'; // URL di fallback
  }

  factory PostModel.fromMap(Map<String, dynamic> data, String postId) {
    return PostModel(
      postId: postId,
      userId: data['userId'] ?? '',
      description: data['description'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      timestamp: data['timestamp'] as Timestamp,
      likedBy: List<String>.from(data['likedBy'] ?? []),
      likesCount: data['likesCount'] ?? 0,
      commentsCount: data['commentsCount'] ?? 0,
      username: data['username'],
      userProfileImageUrl: data['userProfileImageUrl'],
      place: data['place'], // campo 'place' da Firestore
      category: data['category'], //Legge il campo 'category' da Firestore
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'description': description,
      'imageUrl': imageUrl,
      'timestamp': timestamp,
      'likedBy': likedBy,
      'likesCount': likesCount,
      'commentsCount': commentsCount,
      'username': username,
      'userProfileImageUrl': userProfileImageUrl,
      'place': place, //campo 'place' per il salvataggio
      'category': category, //campo 'category' per il salvataggio
    };
  }

  PostModel copyWith({
    String? postId,
    String? userId,
    String? description,
    String? imageUrl,
    Timestamp? timestamp,
    List<String>? likedBy,
    int? likesCount,
    int? commentsCount,
    String? username,
    String? userProfileImageUrl,
    String? place,
    String? category,
  }) {
    return PostModel(
      postId: postId ?? this.postId,
      userId: userId ?? this.userId,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      timestamp: timestamp ?? this.timestamp,
      likedBy: likedBy ?? this.likedBy,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      username: username ?? this.username,
      userProfileImageUrl: userProfileImageUrl ?? this.userProfileImageUrl,
      place: place ?? this.place,
      category: category ?? this.category,
    );
  }
}