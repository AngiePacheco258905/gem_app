import 'package:flutter/material.dart';
import 'package:gem_app/models/post_model.dart';
import 'package:gem_app/models/comment_model.dart';
import 'package:gem_app/viewmodels/post_detail_viewmodel.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;

class PostDetailPage extends StatefulWidget {
  final PostModel post;

  const PostDetailPage({Key? key, required this.post}) : super(key: key);

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final TextEditingController _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Fornisci il ViewModel a questa View
    return ChangeNotifierProvider(
      create: (_) => PostDetailViewModel(post: widget.post),
      child: Consumer<PostDetailViewModel>(
        builder: (context, viewModel, child) {
          final currentUser = viewModel.currentUser; // Accesso all'utente tramite ViewModel

          return Scaffold(
            appBar: AppBar(title: Text('Post di ${viewModel.post.username}')),
            body: Column(
              children: [
                // Dettagli del Post
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (viewModel.post.imageUrl.isNotEmpty)
                          Image.network(viewModel.post.imageUrl),
                        const SizedBox(height: 16),
                        Text(
                          viewModel.post.description,
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Pubblicato: ${viewModel.post.timestamp != null ? timeago.format(viewModel.post.timestamp!.toDate(), locale: 'it') : 'Data non disponibile'}',
                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text('Like: ${viewModel.post.likesCount}'),
                            const SizedBox(width: 10),
                            Text('Commenti: ${viewModel.post.commentsCount}'),
                          ],
                        ),
                        if (viewModel.post.place != null && viewModel.post.place!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text('Luogo: ${viewModel.post.place!}'),
                          ),
                        if (viewModel.post.category != null && viewModel.post.category!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text('Categoria: ${viewModel.post.category!}'),
                          ),
                        const Divider(height: 30, thickness: 1),
                        const Text('Commenti:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),

                        // StreamBuilder per visualizzare i commenti
                        StreamBuilder<List<CommentModel>>(
                          stream: viewModel.commentsStream, // Usa lo stream dal ViewModel
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Center(child: Text('Errore nel caricamento commenti: ${snapshot.error}'));
                            }
                            if (snapshot.connectionState == ConnectionState.waiting || viewModel.isLoadingComments) {
                              return const Center(child: CircularProgressIndicator());
                            }
                            if (!snapshot.hasData || snapshot.data!.isEmpty) {
                              return const Center(child: Text('Nessun commento ancora. Sii il primo a commentare!'));
                            }

                            final comments = snapshot.data!;
                            return ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: comments.length,
                              itemBuilder: (context, index) {
                                final comment = comments[index];
                                final isAuthor = currentUser?.uid == comment.userId;

                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            comment.username,
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              timeago.format(comment.timestamp.toDate(), locale: 'it'),
                                              style: const TextStyle(color: Colors.grey, fontSize: 12),
                                            ),
                                          ),
                                          if (isAuthor) ...[
                                            IconButton(
                                              icon: const Icon(Icons.edit, size: 16),
                                              onPressed: () {
                                                _showEditCommentDialog(
                                                    context, viewModel, comment.commentId, comment.text); // Passa il ViewModel
                                              },
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.delete, size: 16),
                                              onPressed: () async {
                                                await viewModel.deleteComment(comment.commentId); // Chiama il ViewModel
                                              },
                                            ),
                                          ],
                                        ],
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.only(left: 8.0),
                                        child: Text(comment.text),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                // Messaggio di errore del ViewModel
                if (viewModel.commentErrorMessage != null)
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Text(
                      viewModel.commentErrorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                // Sezione per scrivere un nuovo commento
                if (currentUser != null)
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _commentController,
                            decoration: InputDecoration(
                              hintText: 'Aggiungi un commento...',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(20.0),
                              ),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16.0),
                            ),
                            maxLines: null,
                          ),
                        ),
                        const SizedBox(width: 8.0),
                        FloatingActionButton(
                          onPressed: () {
                            viewModel.submitComment(_commentController.text); // Chiama il ViewModel
                            _commentController.clear(); // La View gestisce l'UI
                          },
                          mini: true,
                          child: const Icon(Icons.send),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // Dialog per modificare un commento (passando il ViewModel)
  void _showEditCommentDialog(
      BuildContext context, PostDetailViewModel viewModel, String commentId, String currentText) {
    TextEditingController editController = TextEditingController(text: currentText);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifica commento'),
        content: TextField(
          controller: editController,
          decoration: const InputDecoration(hintText: 'Modifica il commento...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () async {
              if (editController.text.trim().isNotEmpty) {
                await viewModel.editComment(commentId, editController.text.trim()); // Chiama il ViewModel
              }
              Navigator.pop(context);
            },
            child: const Text('Salva'),
          ),
        ],
      ),
    );
  }
}