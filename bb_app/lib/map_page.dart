import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
// Import the SearchPage

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  GoogleMapController? _googleMapController;

  final Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _markers.add(
      const Marker(
        markerId: MarkerId('marker1'),
        position: LatLng(34.2374, -118.5279),
        infoWindow: InfoWindow(
          title: 'CSUN Bookstore',
          snippet: 'University bookstore with supplies and snacks',
        ),
      )
    );
    _markers.add(
      const Marker(
        markerId: MarkerId('marker2'),
        position: LatLng(34.23907, -118.53124),
        infoWindow: InfoWindow(
          title: 'Sierra Center',
          snippet: 'Student dining and food services',
        ),
      )
    );
    _markers.add(
      const Marker(
        markerId: MarkerId('marker3'),
        position: LatLng(34.241235, -118.529778),
        infoWindow: InfoWindow(
          title: 'Arbor Court',
          snippet: 'Food court with multiple dining options',
        ),
      )
    );
    _markers.add(
      const Marker(
        markerId: MarkerId('marker4'),
        position: LatLng(34.23957, -118.52704),
        infoWindow: InfoWindow(
          title: 'Southwest Addition',
          snippet: 'Campus marketplace and dining',
        ),
      )
    );
    _markers.add(
      const Marker(
        markerId: MarkerId('marker5'),
        position: LatLng(34.24021, -118.52930),
        infoWindow: InfoWindow(
          title: 'University Library',
          snippet: 'Campus library with café',
        ),
      )
    );
  }

  @override
  void dispose() {
    _googleMapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.lightBlue[100],
        title: const Text('CSUN Campus'),
      ),
      body: GoogleMap(
        initialCameraPosition: const CameraPosition(
          target: LatLng(34.2383, -118.53), // CSUN Campus coordinates
          zoom: 16,
        ),
        markers: _markers,
        onMapCreated: (controller) => _googleMapController = controller,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.black,
        onPressed: () => _googleMapController?.animateCamera(
          CameraUpdate.newCameraPosition(const CameraPosition(
            target: LatLng(34.2383, -118.53), // CSUN Campus coordinates
            zoom: 16,
          ))
        ),
        child: const Icon(Icons.center_focus_strong),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.miniEndTop,
    );
  }
}
