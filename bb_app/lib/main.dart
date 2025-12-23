import 'package:bb_app/admin_dashboard_page.dart';
import 'package:english_words/english_words.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'search_page.dart'; // Import the SearchPage
import 'login_page.dart'; // Import the LoginPage
import 'map_page.dart'; // Import the MapPage
import 'dashboard_page.dart'; // Import the DashboardPage
import 'database/app_database.dart';
import 'database/app_database_fooditem_crud.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => MyAppState(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false, // Remove the debug banner
        title: 'BargainBites App',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2E8B57), // Sea Green
            primary: const Color(0xFF2E8B57),
            secondary: const Color(0xFF4CB0AF), // Teal
            tertiary: const Color(0xFF3A6EA5), // Steel Blue
            surface: Colors.white,
          ),
          fontFamily: 'Roboto',
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF2E8B57), width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          appBarTheme: const AppBarTheme(
            elevation: 2,
            backgroundColor: Colors.white,
            iconTheme: IconThemeData(color: Color(0xFF2E8B57)),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E8B57),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          cardTheme: CardTheme(
            color: Colors.white,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        initialRoute: '/',
        routes: {
          '/': (context) => const MyHomePage(),
          '/dashboard': (context) =>
              const DashboardPage(), // Define the route for DashboardPage without parameters
        },
      ),
    );
  }
}

class MyAppState extends ChangeNotifier {
  var current = WordPair.random();
  String userID = 'Anon'; // Store user ID
  String name = ''; // Store user name
  bool isSignedIn = false; // Track if the user is signed in
  bool isAdmin = false; // Track if the user is admin

  final AppDatabase _appDatabase = AppDatabase();
  late final AppDatabaseFoodItemCrud _foodItemCrud;

  MyAppState() {
    initDatabase();
  }

  Future<void> initDatabase() async {
    try {
      await _appDatabase.open();
      _foodItemCrud = AppDatabaseFoodItemCrud(_appDatabase.connection);
      debugPrint('Database connection opened');
    } catch (e) {
      debugPrint('Error opening database connection: $e');
    }
  }

  AppDatabaseFoodItemCrud get foodItemCrud => _foodItemCrud;

  @override
  void dispose() {
    _appDatabase.close().then((_) {
      debugPrint('Database connection closed');
    }).catchError((e) {
      debugPrint('Error closing database connection: $e');
    });
    super.dispose();
  }

  void signIn(String userID, String name, bool isAdmin) {
    this.userID = userID; // Store userID
    this.name = name; // Store name
    this.isAdmin = isAdmin; // Store admin status

    isSignedIn = true; // Set the sign-in status to true
    notifyListeners(); // Notify listeners of the change
  }

  void signOut() {
    isSignedIn = false; // Set the sign-in status to false
    userID = 'Anon'; // Set userID to 'Anon' when signed out
    name = ''; // Clear name on sign out
    isAdmin = false; // Reset admin status on sign out
    notifyListeners(); // Notify listeners of the change
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _selectedIndex = 0;

  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      HomeContent(onFindDealsPressed: () {
        setState(() {
          _selectedIndex = 1; // Set to the index of SearchPage
        });
      }),
      const SearchPage(),
      const MapPage(),
    ];
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _handleAuthButtonPress(BuildContext context) {
    final appState = Provider.of<MyAppState>(context, listen: false);
    if (appState.isSignedIn) {
      if (appState.isAdmin) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const AdminDashboardPage()),
        );
      } else {
        Navigator.pushReplacementNamed(
            context, '/dashboard'); // Navigate to user dashboard
      }
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => const LoginPage()), // Navigate to login page
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.lightBlue[100],
      appBar: AppBar(
        title: const Text(
          'BargainBites',
          style: TextStyle(
            color: Color(0xFF2E8B57),
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: ElevatedButton(
              onPressed: () => _handleAuthButtonPress(context),
              child: Text(
                Provider.of<MyAppState>(context).isSignedIn
                    ? 'MyDash'
                    : 'Sign In',
              ),
            ),
          ),
        ],
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Search',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Map',
          ),
        ],
      ),
    );
  }
}

class HomeContent extends StatelessWidget {
  final VoidCallback onFindDealsPressed;

  const HomeContent({super.key, required this.onFindDealsPressed});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Welcome to BargainBites!',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2E8B57),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Find the best food deals around you and save on your grocery bills.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: onFindDealsPressed,
                    icon: const Icon(Icons.search, color: Colors.white),
                    label: const Text('Find Deals'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Savings Spotlight
          const Text(
            'Savings Spotlight',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF3A6EA5), // Steel Blue
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: const Color(0xFFE0F2F1), // Very Light Teal
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      color: Color(0xFF4CB0AF), // Teal
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.savings,
                      color: Colors.white,
                      size: 36,
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Weekly Savings Alert',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2E8B57),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Up to 30% off fresh produce at local markets this week!',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF4D4D4D),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Popular Categories
          const Text(
            'Popular Categories',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF3A6EA5), // Steel Blue
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildCategoryCard(
                    'Fruits', Icons.apple, const Color(0xFF2E8B57)),
                _buildCategoryCard(
                    'Vegetables', Icons.eco, const Color(0xFF4CB0AF)),
                _buildCategoryCard(
                    'Meat', Icons.set_meal, const Color(0xFF3A6EA5)),
                _buildCategoryCard('Dairy', Icons.egg, const Color(0xFF2E8B57)),
                _buildCategoryCard(
                    'Bakery', Icons.breakfast_dining, const Color(0xFF4CB0AF)),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Featured Deals
          const Text(
            'Best Price Deals',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF3A6EA5), // Steel Blue
            ),
          ),
          const SizedBox(height: 12),
          _buildDealCard('The Arbor Market', 'Organic Apples', '20% off',
              '\$2.80 each', const Color(0xFF2E8B57)),
          _buildDealCard('Fry Shack', 'French Fries', 'Buy 1 Get 1',
              '\$3.45 each', const Color(0xFF4CB0AF)),
          _buildDealCard('The Arbor Grill', 'Veggie Burger', '15% off',
              '\$6.99 each', const Color(0xFF3A6EA5)),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(String title, IconData icon, Color iconColor) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(right: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        width: 100,
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 32,
              color: iconColor,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDealCard(
      String store, String item, String deal, String price, Color storeColor) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: storeColor.withAlpha(50),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  store.substring(0, 1),
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: storeColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        item,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF7EE), // Light Green
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: const Color(0xFF2E8B57).withAlpha(100),
                          ),
                        ),
                        child: Text(
                          deal,
                          style: const TextStyle(
                            color: Color(0xFF2E8B57),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        store,
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      Text(
                        price,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E8B57),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
