import 'package:flutter/material.dart';

class DashboardPage extends StatelessWidget {
  final String userID;
  final String name;

  DashboardPage({required this.userID, required this.name});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Dashboard'),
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
                // Logic to log out and navigate back to the MyHomePage
                Navigator.popUntil(context, (route) => route.isFirst);

                Navigator.pop(context);
              },
              child: Text('Logout'),
            ),
          ],
        ),
      ),
    );
  }
}
