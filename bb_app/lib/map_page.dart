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
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context); // Navigate back to Home Page
          },
        ),
        actions: [
          IconButton(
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
        ],
      ),
      body: Center(
        child: Text('Map functionality will be here.'),
      ),
    );
  }
}
