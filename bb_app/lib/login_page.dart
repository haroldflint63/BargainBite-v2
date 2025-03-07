import 'package:flutter/material.dart';
import 'dashboard_page.dart'; // Import the DashboardPage

class User {
  String userID;
  String name;
  String password;

  User({required this.userID, required this.name, required this.password});
}

// Initialize a user instance
final User user = User(
  userID: "Jay12",
  name: "James Nill",
  password: "cheeseTacos14!",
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

                if (enteredUserID != user.userID &&
                    enteredPassword != user.password) {
                  errorMessage = 'Both User ID and Password are incorrect.';
                } else if (enteredUserID != user.userID) {
                  errorMessage = 'User ID is incorrect.';
                } else if (enteredPassword != user.password) {
                  errorMessage = 'Password is incorrect.';
                } else {
                  errorMessage = 'Login successful!';
                  // Navigate to the DashboardPage upon successful login
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => DashboardPage(
                        userID: user.userID,
                        name: user.name,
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
