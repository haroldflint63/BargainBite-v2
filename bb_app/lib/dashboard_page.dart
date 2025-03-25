import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Import Provider
import 'main.dart'; // Import MyAppState

class DashboardPage extends StatelessWidget {
  DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final userID = Provider.of<MyAppState>(context)
        .userID; // Retrieve userID from MyAppState
    final name =
        Provider.of<MyAppState>(context).name; // Retrieve name from MyAppState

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
            Text('Welcome, $name!'), // Display the user's name
            Text('User ID: $userID'), // Display the user's ID
            Text('Ranking: Copper'), // Display the user's ranking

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
