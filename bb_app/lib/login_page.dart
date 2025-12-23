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
  const LoginPage({super.key});

  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController userIDController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool _obscureText = true;
  bool _isLoading = false;
  String errorMessage = '';

  late PostgreSQLConnection connection;
  late AppDatabaseAdminCrud adminCrud;
  late AppDatabaseUserCrud userCrud;
  bool _isConnectionOpen = false;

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
      if (mounted) {
        setState(() {
          _isConnectionOpen = true;
        });
      }
      adminCrud = AppDatabaseAdminCrud(connection);
      userCrud = AppDatabaseUserCrud(connection);
    }).catchError((error) {
      debugPrint('Error connecting to database: $error');
    });
  }

  @override
  void dispose() {
    userIDController.dispose();
    passwordController.dispose();
    if (_isConnectionOpen) {
      connection.close().catchError((e) {
        debugPrint('Error closing database connection: $e');
      });
    }
    super.dispose();
  }

  void _togglePasswordVisibility() {
    setState(() {
      _obscureText = !_obscureText;
    });
  }

  Future<void> _handleLogin(BuildContext context) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
    });

    String enteredUserID = userIDController.text;
    String enteredPassword = passwordController.text;

    try {
      // First check Admin table
      final admin = await adminCrud.getAdminByUsernameAndPassword(
          enteredUserID, enteredPassword);
      if (admin != null) {
        if (!mounted) return;
        Provider.of<MyAppState>(context, listen: false)
            .signIn(admin.username, 'Admin', true);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const AdminDashboardPage()),
        );
        return;
      }

      // Then check User table
      final user = await userCrud.getUserByUsernameAndPassword(
          enteredUserID, enteredPassword);
      if (user != null) {
        if (!mounted) return;
        Provider.of<MyAppState>(context, listen: false)
            .signIn(user.username, 'User', false);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const DashboardPage()),
        );
        return;
      }

      // If neither found
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      _showErrorDialog('Invalid UserID or Password');
    } catch (e) {
      debugPrint('Login error: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      _showErrorDialog('An error occurred during login. Please try again.');
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.error_outline,
          color: Colors.red,
          size: 48,
        ),
        title: const Text(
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
            child: const Text('OK'),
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
        title: const Text(''),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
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
                const Text(
                  'Bargain Bites',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2C3E50),
                  ),
                ),
                const SizedBox(height: 40),

                // Login Card
                Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          const Text(
                            'Login',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2C3E50),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // UserID TextField
                          TextFormField(
                            controller: userIDController,
                            decoration: InputDecoration(
                              labelText: 'User ID',
                              prefixIcon: const Icon(Icons.person),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your User ID';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Password TextField
                          TextFormField(
                            controller: passwordController,
                            obscureText: _obscureText,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock),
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
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your password';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),

                          // Login Button
                          _isLoading
                              ? const CircularProgressIndicator()
                              : ElevatedButton(
                                  onPressed: () => _handleLogin(context),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF3498DB),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 50, vertical: 15),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: const Text(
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
                ),

                // Sign Up option
                const SizedBox(height: 16),
                Center(
                  child: TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const SignUpPage()),
                      );
                    },
                    child: const Text(
                      'Sign Up',
                      style: TextStyle(
                        color: Color(0xFF3498DB),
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
