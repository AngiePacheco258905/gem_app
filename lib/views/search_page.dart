// lib/ricerca_page.dart (o search_page.dart)
// ignore_for_file: use_key_in_widget_constructors, library_private_types_in_public_api, avoid_print

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gem_app/viewmodels/search_viewmodel.dart';
import 'package:gem_app/models/post_model.dart';
import 'package:gem_app/widgets/post_card.dart'; // Assicurati che il percorso sia corretto

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Non è più necessario alcun blocco if o chiamata .init() qui.
    // Il ViewModel viene creato e inizializzato dal ChangeNotifierProvider in main.dart.
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Usa Consumer per ascoltare i cambiamenti nel ViewModel e ricostruire solo la parte necessaria.
    return Consumer<SearchViewModel>(
      builder: (context, viewModel, child) {
        return Scaffold(
          appBar: AppBar(
            title: _buildSearchField(viewModel),
            backgroundColor: Colors.pink[100],
          ),
          body: viewModel.isLoading
              ? const Center(child: CircularProgressIndicator())
              : viewModel.searchResults.isEmpty
                  ? Center(
                      child: Text(viewModel.errorMessage.isNotEmpty
                          ? viewModel.errorMessage
                          : 'Nessun risultato trovato.'),
                    )
                  : GridView.builder(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3, // 3 colonne come Instagram
                        crossAxisSpacing: 2.0,
                        mainAxisSpacing: 2.0,
                      ),
                      itemCount: viewModel.searchResults.length,
                      itemBuilder: (context, index) {
                        final post = viewModel.searchResults[index];
                        // Assicurati che currentUserId sia valido. Se il SearchViewModel lo espone, usalo.
                        // Altrimenti, potresti dover passare l'UID dal contesto se strettamente necessario qui.
                        // Dal tuo codice HomeViewModel, sembra che tu stia gestendo l'UID dell'utente corrente nel ViewModel stesso.
                        return _buildGridItem(post, viewModel.currentUserId ?? '');
                      },
                    ),
        );
      },
    );
  }

  Widget _buildSearchField(SearchViewModel viewModel) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Cerca per username, luogo o #category:nome',
          hintStyle: TextStyle(color: Colors.grey[600]),
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 10.0),
        ),
        onChanged: (value) {
          viewModel.performSearch(value); // Chiama il metodo di ricerca sul ViewModel
        },
      ),
    );
  }

  // Modificato per mostrare il PostCard in un Dialog
  Widget _buildGridItem(PostModel post, String currentUserId) {
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (BuildContext dialogContext) {
            return Dialog(
              insetPadding: const EdgeInsets.all(16.0),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Align(
                      alignment: Alignment.topRight,
                      child: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                        },
                      ),
                    ),
                    PostCard(
                      post: post, // Passa l'intero PostModel come richiesto dal costruttore di PostCard
                      currentUserId: currentUserId,
                      
                      postUsername: post.username ?? 'Utente Sconosciuto', // Utilizza i dati arricchiti del post
                      postUserProfileImageUrl: post.userProfileImageUrl ?? 'https://via.placeholder.com/150', // Utilizza i dati arricchiti del post
                      onTapLike: () {
                        // Accedi al SearchViewModel per gestire il like
                        final searchViewModel = Provider.of<SearchViewModel>(context, listen: false);
                        searchViewModel.toggleLikePost(post.postId);
                      },
                      onTapComment: () {
                        // Implementa la logica per i commenti. Potrebbe navigare ad una pagina di dettaglio post.
                        print('Commenta sul post: ${post.postId}');
                      },
                    ),
                    const SizedBox(height: 16.0),
                  ],
                ),
              ),
            );
          },
        );
      },
      child: Image.network(
        post.imageUrl,
        fit: BoxFit.cover,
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
            const Center(child: Icon(Icons.broken_image, size: 40, color: Colors.grey)), // Aggiunto colore per coerenza
      ),
    );
  }
}