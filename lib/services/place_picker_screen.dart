import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';

class PlacePickerScreen extends StatefulWidget {
  @override
  _PlacePickerScreenState createState() => _PlacePickerScreenState();
}

class _PlacePickerScreenState extends State<PlacePickerScreen> {
  LatLng? _pickedLocation;
  GoogleMapController? _mapController;
  final TextEditingController _searchController = TextEditingController();

  static const CameraPosition _kInitialPosition = CameraPosition(
    target: LatLng(41.9028, 12.4964),
    zoom: 10,
  );

  @override
  void dispose() {
    _mapController?.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // Funzione per la ricerca del luogo
  Future<void> _searchLocation() async {
    final String searchText = _searchController.text.trim();
    if (searchText.isEmpty) return;

    try {
      //libreria geocoding per convertire il testo in coordinate
      List<Location> locations = await locationFromAddress(searchText);

      if (locations.isNotEmpty) {
        final Location firstLocation = locations.first;
        final LatLng newPosition = LatLng(firstLocation.latitude, firstLocation.longitude);

        // Aggiorna la posizione della telecamera
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(newPosition, 14.0), // Zoom 14.0 è un buon livello di dettaglio
        );

        // Aggiorna il marcatore sulla posizione trovata dalla ricerca
        setState(() {
          _pickedLocation = newPosition; // Imposta la posizione trovata come location selezionata
        });

      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nessun luogo trovato per questa ricerca.')),
        );
      }
    } catch (e) {
      print('Errore durante la ricerca del luogo: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore durante la ricerca: ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Seleziona luogo')),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: _kInitialPosition,
            onMapCreated: (controller) {
              _mapController = controller;
              print('Mappa inizializzata');
            },
            onTap: (position) {
              setState(() {
                _pickedLocation = position; // Aggiorna la posizione selezionata manualmente
              });
            },
            markers: _pickedLocation != null
                ? {
                    Marker(
                      markerId: const MarkerId('picked'),
                      position: _pickedLocation!,
                    ),
                  }
                : {},
            mapType: MapType.normal,
            myLocationButtonEnabled: true,
            myLocationEnabled: true,
            zoomControlsEnabled: true,
          ),
          // Barra di ricerca posizionata in alto sulla mappa
          Positioned(
            top: 10.0,
            left: 10.0,
            right: 10.0,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 6.0,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Cerca un luogo...',
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 10.0),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: _searchLocation,
                  ),
                ),
                onSubmitted: (value) {
                  _searchLocation();
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: _pickedLocation != null
          ? FloatingActionButton(
              tooltip: 'Conferma luogo',
              child: const Icon(Icons.check),
              onPressed: () {
                // Restituisci _pickedLocation al widget chiamante
                Navigator.pop(context, _pickedLocation);
              },
            )
          : null,
    );
  }
}