import 'package:flutter/material.dart';
import 'dashboard_page.dart';
import 'admin_dashboard_page.dart';
import 'package:provider/provider.dart';
import 'main.dart';
import 'signup_page.dart';
import 'database/app_database_admin_crud.dart';
import 'database/app_database_user_crud.dart';
import 'package:postgres/postgres.dart';

class LoginPage extends StatefulWidget {
  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController userIDController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool _obscureText = true;
  String errorMessage = '';

  late PostgreSQLConnection connection;
  late AppDatabaseAdminCrud adminCrud;
  late AppDatabaseUserCrud userCrud;

  @override
  void initState() {
    super.initState();
    // Initialize your PostgreSQL connection here
    connection = PostgreSQLConnection(
      '192.168.1.125', // replace with your host
      5432, // replace with your port
      'local_BB', // replace with your database name
      username: 'postgres', // replace with your username
      password: 'tiredspider', // replace with your password
    );
    connection.open().then((_) {
      adminCrud = AppDatabaseAdminCrud(connection);
      userCrud = AppDatabaseUserCrud(connection);
    }).catchError((error) {
      print('Error connecting to database: $error');
    });
  }

  void _togglePasswordVisibility() {
    setState(() {
      _obscureText = !_obscureText;
    });
  }

  Future<void> _handleLogin(BuildContext context) async {
    String enteredUserID = userIDController.text;
    String enteredPassword = passwordController.text;

    try {
      // First check Admin table
      final admin = await adminCrud.getAdminByUsernameAndPassword(
          enteredUserID, enteredPassword);
      if (admin != null) {
        Provider.of<MyAppState>(context, listen: false)
            .signIn(admin.username, 'Admin', true);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => AdminDashboardPage()),
        );
        return;
      }

      // Then check User table
      final user = await userCrud.getUserByUsernameAndPassword(
          enteredUserID, enteredPassword);
      if (user != null) {
        Provider.of<MyAppState>(context, listen: false)
            .signIn(user.username, 'User', false);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => DashboardPage()),
        );
        return;
      }

      // If neither found
      _showErrorDialog('Invalid UserID or Password');
    } catch (e) {
      print('Login error: $e');
      _showErrorDialog('An error occurred during login. Please try again.');
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Login Error',
          style: TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('OK'),
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Text(''),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Logo or App Name
                Text(
                  'Bargain Bites',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF2C3E50),
                  ),
                ),
                SizedBox(height: 40),

                // Login Card
                Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      children: [
                        Text(
                          'Login',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF2C3E50),
                          ),
                        ),
                        SizedBox(height: 20),

                        // UserID TextField
                        TextField(
                          controller: userIDController,
                          decoration: InputDecoration(
                            labelText: 'User ID',
                            prefixIcon: Icon(Icons.person),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        SizedBox(height: 16),

                        // Password TextField
                        TextField(
                          controller: passwordController,
                          obscureText: _obscureText,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: Icon(Icons.lock),
                            suffixIcon: IconButton(
                              icon: Icon(_obscureText
                                  ? Icons.visibility
                                  : Icons.visibility_off),
                              onPressed: _togglePasswordVisibility,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        SizedBox(height: 24),

                        // Login Button
                        ElevatedButton(
                          onPressed: () => _handleLogin(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF3498DB),
                            padding: EdgeInsets.symmetric(
                                horizontal: 50, vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            'Login',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Sign Up option
                SizedBox(height: 16),
                Center(
                  child: TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => SignUpPage()),
                      );
                    },
                    child: Text(
                      'Sign Up',
                      style: TextStyle(
                        color: const Color(0xFF3498DB),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
