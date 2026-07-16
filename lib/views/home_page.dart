// lib/home_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';

import 'package:gem_app/models/post_model.dart';
import 'package:gem_app/widgets/post_card.dart';
import 'package:gem_app/views/post_detail_page.dart';
import 'package:gem_app/viewmodels/home_viewmodel.dart';
import 'package:gem_app/views/login_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with AutomaticKeepAliveClientMixin {
  @override
  void initState() {
    super.initState();
  }

  // Funzione per lanciare le mappe
  Future<void> _launchMap(String placeName) async {
    // Codifica il nome del luogo per l'URL
    final encodedPlaceName = Uri.encodeComponent(placeName);

    // URL corretto per Google Maps con ricerca per nome luogo
    final String googleMapsUrl = 'https://www.google.com/maps/search/?api=1&query=$encodedPlaceName';

    final Uri url = Uri.parse(googleMapsUrl);

    if (await canLaunchUrl(url)) { // Usa canLaunchUrl per verificare prima
      await launchUrl(url);
    } else {
      // Se non è possibile lanciare l'URL
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossibile aprire le mappe per questo luogo.')),
        );
      }
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Consumer<HomeViewModel>(
      builder: (context, homeViewModel, child) {
        if (homeViewModel.currentUser == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => const LoginPage()),
              (Route<dynamic> route) => false,
            );
          });
          return const SizedBox.shrink();
        }

        final String currentUserId = homeViewModel.currentUser!.uid;

        return Scaffold(
          appBar: AppBar(
            title: Text('GEM - ${homeViewModel.currentUsername ?? "Caricamento..."}'),
            backgroundColor: Colors.pink[100],
            actions: [
              IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () async {
                  await homeViewModel.signOut();
                },
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () => homeViewModel.refreshFeed(),
            child: StreamBuilder<List<PostModel>>(
              stream: homeViewModel.postsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  print('Errore StreamBuilder in HomePage: ${snapshot.error}');
                  return Center(
                    child: Text('Errore nel caricamento dei post: ${snapshot.error}', textAlign: TextAlign.center),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting || homeViewModel.currentUsername == null) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 50),
                      Center(
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Text(
                            'Nessun post disponibile. Inizia a seguire qualcuno o pubblica il tuo primo GEM!',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ),
                      ),
                    ],
                  );
                }

                final posts = snapshot.data!;

                return ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: posts.length,
                  itemBuilder: (context, index) {
                    final PostModel post = posts[index];
                    print('DEBUG: Immagine profilo utente post (${post.username}): ${post.userProfileImageUrl}');
                    return PostCard(
                      post: post,
                      currentUserId: currentUserId,
                      onPostTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PostDetailPage(post: post),
                          ),
                        );
                      },
                      onTapLike: () async {
                        await homeViewModel.toggleLike(
                          post.postId,
                          currentUserId,
                          post.userId,
                          post.imageUrl, // Aggiunto imageUrl qui, se necessario per la notifica
                        );
                      },
                      onTapComment: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PostDetailPage(post: post),
                          ),
                        );
                      },
                      onPostDeleted: () async {
                        bool? confirmDelete = await showDialog<bool>(
                          context: context,
                          builder: (BuildContext dialogContext) {
                            return AlertDialog(
                              title: const Text('Conferma Eliminazione'),
                              content: const Text('Sei sicuro di voler eliminare questo post? Questa azione è irreversibile.'),
                              actions: <Widget>[
                                TextButton(
                                  child: const Text('Annulla'),
                                  onPressed: () => Navigator.of(dialogContext).pop(false),
                                ),
                                TextButton(
                                  child: const Text('Elimina', style: TextStyle(color: Colors.red)),
                                  onPressed: () => Navigator.of(dialogContext).pop(true),
                                ),
                              ],
                            );
                          },
                        );

                        if (confirmDelete == true) {
                          await homeViewModel.deletePost(post.postId);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Post eliminato con successo!')),
                          );
                        }
                      },
                      // Implementazione della condivisione per la homepage
                      onShareTap: () async {
                        final String textToShare =
                            "Guarda questo GEM di ${post.username ?? 'un utente'} su GemApp!\n"
                            "Descrizione: ${post.description}\n"
                            "Luogo: ${post.place ?? 'Nessun luogo specificato.'}\n"
                            "Immagine: ${post.imageUrl}"; // O solo l'URL se preferisci

                        try {
                          await Share.share(textToShare);
                        } catch (e) {
                          print('Errore durante la condivisione: $e');
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Impossibile condividere il post.')),
                            );
                          }
                        }
                      },
                      postUsername: post.username ?? 'Utente Sconosciuto',
                      postUserProfileImageUrl: post.userProfileImageUrl ?? 'https://firebasestorage.googleapis.com/v0/b/gem-project-56903.firebasestorage.app/o/profile_images%2FBDfNulHAzuacCKAesVCkkdCi9b82%2F1750273123473.jpg?alt=media&token=aae7ea6e-1e14-4380-a690-1a0548742775',
                      onPlaceTap: (placeName) {
                        _launchMap(placeName); // CHIAMA LA FUNZIONE PER APRIRE LE MAPPE
                      },
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  bool get wantKeepAlive => true;
}