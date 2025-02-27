import 'package:flutter/material.dart';

class SearchPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.lightBlue[100],
      body: Stack(
        children: [
          Column(
            children: [
              AppBar(
                backgroundColor: Colors.white,
                title: Text('Search Page'),
                leading: IconButton(
                  icon: Icon(Icons.arrow_back),
                  onPressed: () {
                    Navigator.pop(context); // Navigate back to Home Page
                  },
                ),
                actions: [
                  IconButton(
                    icon: Icon(Icons.map), // Map icon
                    onPressed: () {
                      // Define the action for the map icon
                    },
                  ),
                ],
              ),
              Expanded(
                child: Column(
                  children: [
                    Center(
                      child: Text('Search functionality will be here.'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Removed the bottom menu bar
        ],
      ),
    );
  }
}
