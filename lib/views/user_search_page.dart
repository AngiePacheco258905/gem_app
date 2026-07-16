import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gem_app/viewmodels/user_search_viewmodel.dart';
import 'package:gem_app/views/user_profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gem_app/viewmodels/user_profile_viewmodel.dart'; 
class UserSearchPage extends StatefulWidget {
  const UserSearchPage({Key? key}) : super(key: key);

  @override
  State<UserSearchPage> createState() => _UserSearchPageState();
}

class _UserSearchPageState extends State<UserSearchPage> {
  final TextEditingController _searchController = TextEditingController();

  late UserSearchViewModel _viewModel;
  bool _viewModelInitialized = false; // Flag per inizializzare una sola volta

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_viewModelInitialized) {
      _viewModel = Provider.of<UserSearchViewModel>(context, listen: false);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _viewModel.init(); // Inizializza il ViewModel dopo la build
      });
      _viewModelInitialized = true;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = Provider.of<UserSearchViewModel>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Cerca utenti')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController, // Collega il controller
              decoration: const InputDecoration(
                labelText: 'Cerca per username', // Ho cambiato 'name' in 'username'
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                // Chiama il metodo del ViewModel per aggiornare la query di ricerca
                viewModel.setSearchQuery(value);
              },
            ),
          ),
          Expanded(
            // Usa Consumer per reagire ai cambiamenti nello stream del ViewModel
            child: Consumer<UserSearchViewModel>(
              builder: (context, viewModel, child) {
                if (viewModel.usersStream == null) {
                  return Center(
                      child: Text(viewModel.errorMessage.isNotEmpty
                          ? viewModel.errorMessage
                          : 'Caricamento...'));
                }

                return StreamBuilder<QuerySnapshot>(
                  stream: viewModel.usersStream, // Lo stream viene dal ViewModel
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text('Errore: ${snapshot.error}'));
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(child: Text('Nessun utente trovato.'));
                    }

                    final users = snapshot.data!.docs;

                    return ListView.builder(
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        final user = users[index];
                        final userData = user.data() as Map<String, dynamic>?;
                        final username = userData != null && userData.containsKey('username')
                            ? userData['username']
                            : 'Senza username';

                        final profileImageUrl = userData != null && userData.containsKey('profileImageUrl') && userData['profileImageUrl'] != ''
                            ? userData['profileImageUrl']
                            : null;

                        return ListTile(
                          leading: CircleAvatar(
                            backgroundImage: profileImageUrl != null
                                ? NetworkImage(profileImageUrl)
                                : const AssetImage('assets/default_profile.png') as ImageProvider,
                          ),
                          title: Text(username),
                          subtitle: Text(userData != null && userData.containsKey('email') ? userData['email'] : ''),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ChangeNotifierProvider(
                                  create: (context) => UserProfileViewModel(userId: user.id),
                                  child: UserProfilePage(userId: user.id,),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}