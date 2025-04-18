import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_maps_flutter_android/google_maps_flutter_android.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'search_page.dart'; // Import the SearchPage

class MapPage extends StatefulWidget {
  @override
  // ignore: library_private_types_in_public_api
  _MapPageState createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  late GoogleMapController _googleMapController;

  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _markers.add(
      Marker(
        markerId: MarkerId('marker1'),
        position: LatLng(34.2374, -118.5279),
        infoWindow: InfoWindow(title: 'CSUN Bookstore')
      )
    );
    _markers.add(
      Marker(
        markerId: MarkerId('marker2'),
        position: LatLng(34.23907, -118.53124),
        infoWindow: InfoWindow(title: 'Sierra Center')
      )
    );
    _markers.add(
      Marker(
        markerId: MarkerId('marker3'),
        position: LatLng(34.241235, -118.529778),
        infoWindow: InfoWindow(title: 'Arbor Court')
      )
    );
    _markers.add(
      Marker(
        markerId: MarkerId('marker4'),
        position: LatLng(34.23957, -118.52704),
        infoWindow: InfoWindow(title: 'Southwest Addition')
      )
    );
    _markers.add(
      Marker(
        markerId: MarkerId('marker5'),
        position: LatLng(34.24021, -118.52930),
        infoWindow: InfoWindow(title: 'University Library')
      )
    );
  }

  @override
  void dispose() {
    _googleMapController.dispose();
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
        initialCameraPosition: CameraPosition(
          target: LatLng(34.2383, -118.53), //san francisco apparently
          zoom: 16,
        ),
        markers: _markers,
        onMapCreated: (controller) => _googleMapController = controller,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.black,
        onPressed: () => _googleMapController.animateCamera(
          CameraUpdate.newCameraPosition(CameraPosition(
            target: LatLng(34.2383, -118.53), //san francisco apparently
            zoom: 16,
          ))
        ),
        child: const Icon(Icons.center_focus_strong),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.miniEndTop,
    );
  }
}
