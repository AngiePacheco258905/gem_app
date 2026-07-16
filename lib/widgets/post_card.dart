// lib/widgets/post_card.dart
import 'package:flutter/material.dart';
import 'package:gem_app/models/post_model.dart';
import 'package:share_plus/share_plus.dart'; // Importa la libreria di condivisione

class PostCard extends StatelessWidget {
  final PostModel post;
  final String currentUserId;
  final VoidCallback? onTapLike;
  final VoidCallback? onTapComment;
  final VoidCallback? onPostDeleted;
  final VoidCallback? onShareTap;
  final String postUsername;
  final String postUserProfileImageUrl;
  final VoidCallback? onPostTap;
  final ValueChanged<String>? onPlaceTap;

  const PostCard({
    Key? key,
    required this.post,
    required this.currentUserId,
    this.onTapLike,
    this.onTapComment,
    this.onPostDeleted,
    this.onShareTap,
    required this.postUsername,
    required this.postUserProfileImageUrl,
    this.onPostTap,
    this.onPlaceTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPostTap,
      child: Card(
        margin: const EdgeInsets.all(10.0),
        elevation: 5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundImage: postUserProfileImageUrl.isNotEmpty
                        ? NetworkImage(postUserProfileImageUrl)
                        : const AssetImage('assets/default_profile.png') as ImageProvider,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          postUsername,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (post.place != null && post.place!.isNotEmpty) // Mostra il luogo
                          GestureDetector( // Rendi il luogo cliccabile
                            onTap: () => onPlaceTap?.call(post.place!),
                            child: Padding(
                              padding: const EdgeInsets.only(top: 2.0),
                              child: Text(
                                post.place!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.blue, // Per indicare che è cliccabile
                                  decoration: TextDecoration.underline, // Per indicare che è cliccabile
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (currentUserId == post.userId && onPostDeleted != null)
                    IconButton(
                      icon: const Icon(Icons.more_vert),
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          builder: (context) {
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ListTile(
                                  leading: const Icon(Icons.delete),
                                  title: const Text('Elimina Post'),
                                  onTap: () {
                                    Navigator.pop(context);
                                    onPostDeleted?.call();
                                  },
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                ],
              ),
            ),
            Image.network(
              post.imageUrl,
              fit: BoxFit.cover,
              width: double.infinity,
              height: 250,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Center(
                  child: CircularProgressIndicator(
                    value: loadingProgress.expectedTotalBytes != null
                        ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                        : null,
                  ),
                );
              },
              errorBuilder: (context, error, stackTrace) =>
                  const Center(child: Icon(Icons.broken_image, size: 100, color: Colors.grey)),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(
                      post.isLikedBy(currentUserId) ? Icons.favorite : Icons.favorite_border,
                      color: post.isLikedBy(currentUserId) ? Colors.red : null,
                    ),
                    onPressed: onTapLike,
                  ),
                  Text('${post.likesCount} Mi piace'),
                  const SizedBox(width: 20),
                  IconButton(
                    icon: const Icon(Icons.comment),
                    onPressed: onTapComment,
                  ),
                  Text('${post.commentsCount} Commenti'),
                  const Spacer(), // Aggiunto Spacer per spingere il pulsante Condividi a destra
                  if (onShareTap != null) // Mostra il pulsante solo se il callback è fornito
                    IconButton(
                      icon: const Icon(Icons.share),
                      onPressed: onShareTap,
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
              child: Text(
                post.description,
                style: const TextStyle(fontSize: 16),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
              child: Text(
                post.timestamp.toDate().toString(),
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}