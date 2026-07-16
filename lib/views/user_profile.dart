// lib/views/user_profile_page.dart
import 'package:flutter/material.dart';
import 'package:gem_app/views/post_detail_page.dart';
import 'package:gem_app/views/user_search_page.dart';
import 'package:provider/provider.dart';
import 'package:gem_app/viewmodels/user_profile_viewmodel.dart';
import 'package:gem_app/models/post_model.dart'; // Assicurati che esista e sia corretto
import 'package:gem_app/models/user_model.dart'; // Importa UserModel
import 'package:timeago/timeago.dart' as timeago;
// import 'package:flutter_localizations/flutter_localizations.dart'; // Non necessario qui

class UserProfilePage extends StatefulWidget {
  final String userId;

  const UserProfilePage({Key? key, required this.userId}) : super(key: key);

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  late TextEditingController _nameController;
  late TextEditingController _bioController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _bioController = TextEditingController();
    timeago.setLocaleMessages('it', timeago.ItMessages());
   
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _showEditDialog(
      BuildContext context, UserProfileViewModel viewModel, String initialText, String field) {
    TextEditingController controller;
    if (field == 'name') {
      controller = _nameController..text = initialText;
    } else {
      controller = _bioController..text = initialText;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Modifica ${field == 'name' ? 'Nome' : 'Biografia'}'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Inserisci il nuovo ${field == 'name' ? 'nome' : 'biografia'}',
          ),
          maxLines: field == 'bio' ? 3 : 1,
          keyboardType: field == 'bio' ? TextInputType.multiline : TextInputType.text,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('Annulla'),
          ),
          TextButton(
            onPressed: () async {
              if (field == 'name') {
                await viewModel.updateProfile(newName: controller.text.trim());
                viewModel.toggleEditName();
              } else {
                await viewModel.updateProfile(newBio: controller.text.trim());
                viewModel.toggleEditBio();
              }
              Navigator.pop(context);
            },
            child: const Text('Salva'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => UserProfileViewModel(userId: widget.userId),
      child: Consumer<UserProfileViewModel>(
        builder: (context, viewModel, child) {
          // Gestisci lo stato di caricamento e errore del profilo
          if (viewModel.isLoading && viewModel.user == null) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (viewModel.errorMessage != null) {
            return Scaffold(
              appBar: AppBar(
                title: const Text('Errore'),
                backgroundColor: Colors.blueGrey[900],
              ),
              body: Center(child: Text(viewModel.errorMessage!)),
            );
          }
          // Se l'utente è nullo dopo il caricamento (es. ID non trovato)
          if (viewModel.user == null) {
            return Scaffold(
              appBar: AppBar(
                title: const Text('Profilo non trovato'),
                backgroundColor: Colors.blueGrey[900],
              ),
              body: const Center(
                child: Text('Impossibile caricare il profilo utente.'),
              ),
            );
          }


          return Scaffold(
            appBar: AppBar(
              title: Text(viewModel.name),
              backgroundColor:Color.fromARGB(255, 248, 187, 208),
              actions: [
                if (viewModel.isCurrentUserProfile)
                  IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: () {
                       Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const UserSearchPage(), // Assicurati che SearchPage sia accessibile e non richieda argomenti diretti per l'inizializzazione
                        ),
                      );
                    },
                  ),
              ],
            ),
            body: RefreshIndicator(
              onRefresh: viewModel.refreshProfile,
              // Contenuto principale del profilo
              child: SingleChildScrollView( // Torna a SingleChildScrollView
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: viewModel.isCurrentUserProfile
                                ? () => viewModel.pickAndUploadImage()
                                : null,
                            child: CircleAvatar(
                              radius: 50,
                              backgroundImage: viewModel.profileImageUrl.isNotEmpty
                                  ? NetworkImage(viewModel.profileImageUrl)
                                  : const AssetImage('assets/default_profile_image.png')
                                      as ImageProvider,
                              child: viewModel.profileImageUrl.isEmpty && !viewModel.isLoading
                                  ? const Icon(Icons.person, size: 50, color: Colors.white70)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      viewModel.name,
                                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                                    ),
                                    if (viewModel.isCurrentUserProfile)
                                      IconButton(
                                        icon: const Icon(Icons.edit, size: 18),
                                        onPressed: () {
                                          _showEditDialog(
                                              context, viewModel, viewModel.name, 'name');
                                        },
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        viewModel.bio,
                                        style: const TextStyle(fontSize: 14, color: Colors.grey),
                                        maxLines: viewModel.isEditingBio ? null : 3,
                                        overflow: viewModel.isEditingBio
                                            ? TextOverflow.visible
                                            : TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (viewModel.isCurrentUserProfile)
                                      IconButton(
                                        icon: const Icon(Icons.edit, size: 18),
                                        onPressed: () {
                                          _showEditDialog(
                                              context, viewModel, viewModel.bio, 'bio');
                                        },
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                if (viewModel.isCurrentUserProfile)
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: () {
                                        viewModel.pickAndUploadImage();
                                      },
                                      child: const Text('Cambia immagine profilo'),
                                    ),
                                  )
                                else
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: viewModel.isLoading
                                          ? null
                                          : () async {
                                              await viewModel.toggleFollow();
                                            },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: viewModel.isFollowing
                                            ? Colors.grey[300]
                                            : Colors.blue,
                                        foregroundColor: viewModel.isFollowing
                                            ? Colors.black
                                            : Colors.white,
                                      ),
                                      child: viewModel.isLoading
                                          ? const CircularProgressIndicator.adaptive()
                                          : Text(viewModel.isFollowing ? 'Seguito' : 'Segui'),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatColumn('Post', viewModel.postsCount),
                          _buildStatColumn('Follower', viewModel.followersCount),
                          _buildStatColumn('Seguiti', viewModel.followingCount),
                        ],
                      ),
                      const Divider(height: 30, thickness: 1),
                      Text(
                        'Post di ${viewModel.name}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      viewModel.isLoading && viewModel.publishedPosts.isEmpty
                          ? const Center(child: CircularProgressIndicator())
                          : viewModel.publishedPosts.isEmpty
                                ? const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(20.0),
                                      child: Text(
                                        'Ancora nessun post pubblicato.',
                                        style: TextStyle(color: Colors.grey),
                                      ),
                                    ),
                                  )
                                : GridView.builder(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      crossAxisSpacing: 4.0,
                                      mainAxisSpacing: 4.0,
                                    ),
                                    itemCount: viewModel.publishedPosts.length,
                                    itemBuilder: (context, index) {
                                      final post = viewModel.publishedPosts[index];
                                      return GestureDetector(
                                        onTap: () {
                                          Navigator.push(
                                           context,
                                          MaterialPageRoute(
                                           builder: (context) => PostDetailPage(post: post),
                                             ),
                                           );
                                        },
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            Image.network(
                                              post.imageUrl,
                                              fit: BoxFit.cover,
                                              loadingBuilder: (context, child, loadingProgress) {
                                                if (loadingProgress == null) return child;
                                                return Center(
                                                  child: CircularProgressIndicator(
                                                    value: loadingProgress.cumulativeBytesLoaded /
                                                        loadingProgress.expectedTotalBytes!,
                                                  ),
                                                );
                                              },
                                              errorBuilder: (context, error, stackTrace) =>
                                                  const Center(
                                                      child: Icon(Icons.broken_image,
                                                          color: Colors.grey)),
                                            ),
                                            if (viewModel.isCurrentUserProfile)
                                              Positioned(
                                                top: 0,
                                                right: 0,
                                                child: IconButton(
                                                  icon: const Icon(Icons.delete,
                                                      color: Colors.red, size: 20),
                                                  onPressed: () async {
                                                    // TODO: Implementa un dialog di conferma per l'eliminazione
                                                    await viewModel.deletePost(
                                                        post.postId, post.imageUrl);
                                                  },
                                                ),
                                              ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatColumn(String label, int count) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: Colors.grey),
        ),
      ],
    );
  }
}