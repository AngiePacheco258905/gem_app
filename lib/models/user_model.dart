import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String username;
  final String bio;
  final String profileImageUrl;
  final int followersCount;
  final int followingCount;
  final int postsCount;

  UserModel({
    required this.uid,
    required this.username,
    this.bio = '',
    this.profileImageUrl = '',
    this.followersCount = 0,
    this.followingCount = 0,
    this.postsCount = 0,
  });

  // Factory constructor per creare un UserModel da un DocumentSnapshot
  factory UserModel.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      username: data['username'] ?? 'Nome Utente',
      bio: data['bio'] ?? '',
      profileImageUrl: data['profileImageUrl'] ?? '',
      followersCount: data['followersCount'] ?? 0,
      followingCount: data['followingCount'] ?? 0,
      postsCount: data['postsCount'] ?? 0,
    );
  }

  // Metodo copyWith per creare una nuova istanza di UserModel con campi modificati
  UserModel copyWith({
    String? uid,
    String? username,
    String? bio,
    String? profileImageUrl,
    int? followersCount,
    int? followingCount,
    int? postsCount,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      username: username ?? this.username,
      bio: bio ?? this.bio,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount ?? this.followingCount,
      postsCount: postsCount ?? this.postsCount,
    );
  }
}