import 'package:flutter/material.dart';
import 'search_page.dart'; // Import the SearchPage

class MapPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.lightBlue[100],
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text('Map Page'),
        leading: Padding(
          padding:
              const EdgeInsets.only(left: 16.0), // Add padding for back button
          child: IconButton(
            icon: Icon(Icons.arrow_back),
            onPressed: () {
              Navigator.pop(context); // Navigate back to Home Page
            },
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(
                right: 16.0), // Add padding for search icon
            child: IconButton(
              icon: Icon(Icons.search), // Search icon
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) =>
                          SearchPage()), // Navigate to Search Page
                );
              },
            ),
          ),
        ],
      ),
      body: Center(
        child: Text('Map functionality will be here.'),
      ),
    );
  }
}
