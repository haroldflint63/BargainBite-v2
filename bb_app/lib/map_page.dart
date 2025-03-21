import 'package:flutter/material.dart';
import 'search_page.dart'; // Import the SearchPage

class MapPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.lightBlue[100],
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text('CSUN Campus'),
        actions: [
          // Removed the search icon
        ],
      ),
      body: Center(
        child: Text('Map functionality will be here.'),
      ),
    );
  }
}
