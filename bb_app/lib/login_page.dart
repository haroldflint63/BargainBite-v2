import 'package:flutter/material.dart';
import 'dashboard_page.dart'; // Import the DashboardPage
import 'package:provider/provider.dart'; // Import Provider
import 'main.dart'; // Import MyAppState

class User {
  String userID;
  String name;
  String password;
  String rank;

  User(
      {required this.userID,
      required this.name,
      required this.password,
      required this.rank});
}

// Initialize a user instance
final User user = User(
  userID: "Jay12",
  name: "James Nill",
  password: "cheeseTacos14!",
  rank: "Admin",
);

class LoginPage extends StatelessWidget {
  final TextEditingController userIDController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  String errorMessage = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Login Page'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: userIDController,
              decoration: InputDecoration(labelText: 'User ID'),
            ),
            TextField(
              controller: passwordController,
              decoration: InputDecoration(labelText: 'Password'),
              obscureText: true,
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                String enteredUserID = userIDController.text;
                String enteredPassword = passwordController.text;

                if (enteredUserID != user.userID ||
                    enteredPassword != user.password) {
                  errorMessage =
                      'The UserID or Password is incorrect. Please try again';
                } else {
                  errorMessage = 'Login successful!';
                  // Call signIn method to update the sign-in status
                  Provider.of<MyAppState>(context, listen: false).signIn(
                      user.userID,
                      user.name); // Update sign-in status with user info
                  // Navigate to the DashboardPage upon successful login
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => DashboardPage(
                          // No longer passing userID and name as parameters

                          ),
                    ),
                  );
                }

                // Show the error message
                showDialog(
                  context: context,
                  builder: (context) {
                    return AlertDialog(
                      content: Text(errorMessage),
                      actions: [
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          child: Text('OK'),
                        ),
                      ],
                    );
                  },
                );
              },
              child: Text('Login'),
            ),
          ],
        ),
      ),
    );
  }
}
