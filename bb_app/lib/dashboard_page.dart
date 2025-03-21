import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Import Provider
import 'main.dart'; // Import MyAppState

class DashboardPage extends StatelessWidget {
  final String userID;
  final String name;

  DashboardPage({required this.userID, required this.name});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Dashboard'),
        leading: IconButton(
          icon: Icon(Icons.home), // Homepage icon
          onPressed: () {
            Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => MyHomePage()),
                (route) =>
                    false); // Navigate to homepage and remove all previous routes
          },
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Welcome, $name!'),
            Text('User ID: $userID'),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Provider.of<MyAppState>(context, listen: false)
                    .signOut(); // Sign out the user and set isSignedIn to false

                Navigator.pushReplacementNamed(
                    context, '/'); // Redirect to the homepage
              },
              child: Text('Logout'),
            ),
          ],
        ),
      ),
    );
  }
}
