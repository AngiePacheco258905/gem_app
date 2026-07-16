import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:gem_app/viewmodels/new_post_viewmodel.dart';
import 'package:gem_app/services/place_picker_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class NewPostScreen extends StatefulWidget {
  const NewPostScreen({super.key});

  @override
  State<NewPostScreen> createState() => _NewPostScreenState();
}

class _NewPostScreenState extends State<NewPostScreen> {
  // Il TextEditingController rimane nella View perché è uno stato specifico del widget UI.
  final TextEditingController _descriptionController = TextEditingController();

  // Aggiungi una variabile per il ViewModel
  late NewPostViewModel _viewModel;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Inizializza il ViewModel solo una volta
    if (!_viewModelInitialized) {
      _viewModel = Provider.of<NewPostViewModel>(context, listen: false);
      _viewModel.init(); // Chiama il metodo di inizializzazione del ViewModel
      _viewModelInitialized = true;
    }
  }
  bool _viewModelInitialized = false;


  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _showImageSourceActionSheet(BuildContext context) async {
    await showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galleria'),
              onTap: () {
                _viewModel.pickImage(ImageSource.gallery);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Fotocamera'),
              onTap: () {
                _viewModel.pickImage(ImageSource.camera);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSelectPlace() async {
    final LatLng? result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PlacePickerScreen(),
      ),
    );
    if (result != null) {
      _viewModel.selectPlace(result);
    }
  }

  Future<void> _handlePublishPost() async {
    // La logica di validazione e pubblicazione è nel ViewModel
    final String? message = await _viewModel.publishPost(
      description: _descriptionController.text,
    );

    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      // Se il post è stato pubblicato con successo, pulisci la descrizione
      if (message.contains('successo')) {
        _descriptionController.clear();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NewPostViewModel>(
      builder: (context, viewModel, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Crea Nuovo Post'),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Display dell'immagine selezionata
                viewModel.pickedImage == null
                    ? Container(
                        height: 200,
                        width: double.infinity,
                        color: Colors.grey[200],
                        child: Center(
                          child: TextButton.icon(
                            icon: const Icon(Icons.add_a_photo),
                            label: const Text('Seleziona Immagine'),
                            onPressed: () => _showImageSourceActionSheet(context),
                          ),
                        ),
                      )
                    : Image.file(viewModel.pickedImage!, height: 300, fit: BoxFit.cover),
                const SizedBox(height: 16.0),
                TextField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Scrivi una descrizione...',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 20.0),
                ElevatedButton(
                  onPressed: _handleSelectPlace,
                  child: Text(
                    viewModel.selectedPlaceDisplay == null
                        ? 'Seleziona un luogo'
                        : 'Luogo selezionato: ${viewModel.selectedPlaceDisplay}',
                  ),
                ),
                const SizedBox(height: 20.0),
                DropdownButtonFormField<String>(
                  value: viewModel.selectedCategory,
                  hint: const Text('Seleziona una categoria'),
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Categoria',
                  ),
                  items: viewModel.categories.map((String category) {
                    return DropdownMenuItem<String>(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: viewModel.setSelectedCategory,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Per favore seleziona una categoria';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20.0),
                viewModel.isLoading
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                        onPressed: viewModel.isLoading ? null : _handlePublishPost,
                        child: const Text('Pubblica Post'),
                      ),
              ],
            ),
          ),
        );
      },
    );
  }
}