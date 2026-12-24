import 'package:bb_app/admin_dashboard_page.dart';
import 'package:english_words/english_words.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'search_page.dart'; // Import the SearchPage
import 'screens/receipt_scan_page.dart';
import 'login_page.dart'; // Import the LoginPage
import 'map_page.dart'; // Import the MapPage
import 'dashboard_page.dart'; // Import the DashboardPage
import 'ai_chat_page.dart'; // Import the AI Chat Page
import 'database/app_database.dart';
import 'database/app_database_fooditem_crud.dart';
import 'widgets/enhanced_home_content.dart'; // Import enhanced home
import 'v2/services/motion_preference.dart';
import 'v2/shell.dart';
import 'v2/theme/bb_theme.dart';
import 'v2/data/bb_state.dart';
import 'v2/data/deals_repository.dart';
import 'v2/data/local_store.dart';
import 'v2/services/supabase_service.dart';

void main() async {
  MotionAwareBinding.ensureInitialized();
  // Flutter web draws to a canvas. This adds a DOM that screen readers and
  // search engines can read.
  if (kIsWeb) WidgetsBinding.instance.ensureSemantics();
  await SupabaseService.init();
  LocalStore? store;
  try {
    store = LocalStore(await SharedPreferences.getInstance());
  } catch (e) {
    debugPrint('Settings will not be saved: $e');
  }
  runApp(MyApp(store: store));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.store});

  final LocalStore? store;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => MyAppState()),
        Provider<DealsRepository>(create: (_) => DealsRepository()),
        ChangeNotifierProvider(
            create: (c) =>
                BBAppState(deals: c.read<DealsRepository>(), store: store)),
      ],
      child: Builder(builder: (context) {
        final dark = context.watch<BBAppState>().darkMode;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'BargainByte: cheap CSUN campus meals, planned by AI',
          theme: BBTheme.light(),
          darkTheme: BBTheme.dark(),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          initialRoute: '/',
          routes: {
            '/': (context) => const BBV2Shell(),
            '/legacy': (context) => const MyHomePage(),
            '/dashboard': (context) => const DashboardPage(),
          },
        );
      }),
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
      EnhancedHomeContent(
        onFindDealsPressed: () {
          setState(() {
            _selectedIndex = 1; // Set to the index of SearchPage
          });
        },
        onCategorySelected: (String searchTerm) {
          setState(() {
            _selectedIndex = 1; // Navigate to search tab
          });
          // TODO: Pass searchTerm to SearchPage when it supports filtering
        },
      ),
      const SearchPage(),
      const MapPage(),
      const ReceiptScanPage(),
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
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFD22630), // CSUN Red
                Color(0xFFB71C1C), // Dark Red
                Color(0xFF000000), // CSUN Black
              ],
            ),
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withAlpha(51),
                    Colors.white.withAlpha(26),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withAlpha(77),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.school_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'CSUN BargainBites',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 24,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFFFFFFF),
                    Color(0xFFFAF5FF),
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withAlpha(128),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(26),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: () => _handleAuthButtonPress(context),
                icon: Icon(
                  Provider.of<MyAppState>(context).isSignedIn
                      ? Icons.dashboard_rounded
                      : Icons.login_rounded,
                  size: 20,
                  color: const Color(0xFFD22630),
                ),
                label: Text(
                  Provider.of<MyAppState>(context).isSignedIn
                      ? 'Dashboard'
                      : 'Sign In',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: const Color(0xFFD22630),
                  shadowColor: Colors.transparent,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  elevation: 0,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFF5F5), // Light Red tint
              Color(0xFFFFEBEE), // Lighter Red
              Color(0xFFF5F5F5), // Light Grey
            ],
            stops: [0.0, 0.6, 1.0],
          ),
        ),
        child: SafeArea(
          child: _pages[_selectedIndex],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AIChatPage(
                availableFoods: _getAllAvailableFoods(),
              ),
            ),
          );
        },
        icon: const Icon(Icons.smart_toy),
        label: const Text('AI Assistant'),
        backgroundColor: const Color(0xFFD22630),
        foregroundColor: Colors.white,
        elevation: 8,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFFAF5FF),
            ],
          ),
          border: Border(
            top: BorderSide(
              color: const Color(0xFFD22630).withAlpha(26),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFD22630).withAlpha(51),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: NavigationBar(
          backgroundColor: Colors.transparent,
          selectedIndex: _selectedIndex,
          onDestinationSelected: _onItemTapped,
          height: 70,
          indicatorColor: const Color(0xFFD22630).withAlpha(51),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const <NavigationDestination>[
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon:
                  Icon(Icons.home_rounded, color: Color(0xFFD22630), size: 28),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.search_outlined),
              selectedIcon: Icon(Icons.search_rounded,
                  color: Color(0xFFD22630), size: 28),
              label: 'Search',
            ),
            NavigationDestination(
              icon: Icon(Icons.map_outlined),
              selectedIcon:
                  Icon(Icons.map_rounded, color: Color(0xFFD22630), size: 28),
              label: 'Map',
            ),
            NavigationDestination(
              icon: Icon(Icons.document_scanner_outlined),
              selectedIcon: Icon(Icons.document_scanner,
                  color: Color(0xFFD22630), size: 28),
              label: 'Scan',
            ),
          ],
        ),
      ),
    );
  }

  // Get all available foods from stores for AI context
  List<Map<String, dynamic>> _getAllAvailableFoods() {
    return [
      // Trader Joe's
      {
        'name': 'Organic Avocado Toast',
        'price': 8.99,
        'category': 'Breakfast',
        'rating': 4.7,
        'dealType': 'New Item',
        'store': "Trader Joe's"
      },
      {
        'name': 'California Burrito Bowl',
        'price': 10.99,
        'category': 'Lunch',
        'rating': 4.8,
        'dealType': 'Popular',
        'store': "Trader Joe's"
      },
      {
        'name': 'Mandarin Orange Chicken',
        'price': 6.99,
        'category': 'Lunch',
        'rating': 4.9,
        'dealType': 'Signature',
        'store': "Trader Joe's"
      },
      {
        'name': 'Quinoa Salad Bowl',
        'price': 7.49,
        'category': 'Lunch',
        'rating': 4.5,
        'dealType': 'Healthy',
        'store': "Trader Joe's"
      },
      {
        'name': 'Greek Yogurt Parfait',
        'price': 4.99,
        'category': 'Breakfast',
        'rating': 4.6,
        'dealType': 'Quick',
        'store': "Trader Joe's"
      },
      {
        'name': 'Cauliflower Gnocchi',
        'price': 9.49,
        'category': 'Dinner',
        'rating': 4.4,
        'dealType': 'Trending',
        'store': "Trader Joe's"
      },
      {
        'name': 'Chicken Shawarma Wrap',
        'price': 8.49,
        'category': 'Lunch',
        'rating': 4.7,
        'dealType': 'Popular',
        'store': "Trader Joe's"
      },
      {
        'name': 'Dark Chocolate Peanut Butter Cups',
        'price': 3.99,
        'category': 'Snack',
        'rating': 4.9,
        'dealType': 'Fan Favorite',
        'store': "Trader Joe's"
      },
      {
        'name': 'Everything But The Bagel Seasoning Blend',
        'price': 2.49,
        'category': 'Condiment',
        'rating': 4.8,
        'dealType': 'Best Seller',
        'store': "Trader Joe's"
      },
      {
        'name': 'Frozen Chicken Tikka Masala',
        'price': 5.99,
        'category': 'Dinner',
        'rating': 4.6,
        'dealType': 'Quick Meal',
        'store': "Trader Joe's"
      },

      // Whole Foods
      {
        'name': 'Kale Caesar Salad',
        'price': 11.99,
        'category': 'Lunch',
        'rating': 4.6,
        'dealType': 'Healthy Choice',
        'store': 'Whole Foods'
      },
      {
        'name': 'Grass-Fed Beef Burger',
        'price': 13.99,
        'category': 'Dinner',
        'rating': 4.8,
        'dealType': 'Premium',
        'store': 'Whole Foods'
      },
      {
        'name': 'Acai Bowl',
        'price': 9.99,
        'category': 'Breakfast',
        'rating': 4.7,
        'dealType': 'Superfood',
        'store': 'Whole Foods'
      },
      {
        'name': 'Organic Poke Bowl',
        'price': 14.99,
        'category': 'Lunch',
        'rating': 4.9,
        'dealType': 'Fresh Daily',
        'store': 'Whole Foods'
      },
      {
        'name': 'Vegan Buddha Bowl',
        'price': 10.49,
        'category': 'Lunch',
        'rating': 4.5,
        'dealType': 'Plant-Based',
        'store': 'Whole Foods'
      },

      // Chipotle
      {
        'name': 'Chicken Bowl',
        'price': 9.65,
        'category': 'Lunch',
        'rating': 4.5,
        'dealType': 'Classic',
        'store': 'Chipotle'
      },
      {
        'name': 'Steak Burrito',
        'price': 11.15,
        'category': 'Lunch',
        'rating': 4.7,
        'dealType': 'Popular',
        'store': 'Chipotle'
      },
      {
        'name': 'Veggie Bowl',
        'price': 8.65,
        'category': 'Lunch',
        'rating': 4.4,
        'dealType': 'Value',
        'store': 'Chipotle'
      },
      {
        'name': 'Carnitas Tacos',
        'price': 9.95,
        'category': 'Lunch',
        'rating': 4.6,
        'dealType': 'Signature',
        'store': 'Chipotle'
      },
      {
        'name': 'Barbacoa Burrito Bowl',
        'price': 11.15,
        'category': 'Lunch',
        'rating': 4.8,
        'dealType': 'Premium',
        'store': 'Chipotle'
      },

      // Subway
      {
        'name': 'Turkey Breast Sub',
        'price': 6.99,
        'category': 'Lunch',
        'rating': 4.3,
        'dealType': 'Classic',
        'store': 'Subway'
      },
      {
        'name': 'Italian BMT',
        'price': 7.49,
        'category': 'Lunch',
        'rating': 4.4,
        'dealType': 'Popular',
        'store': 'Subway'
      },
      {
        'name': 'Veggie Delite',
        'price': 5.99,
        'category': 'Lunch',
        'rating': 4.2,
        'dealType': 'Budget',
        'store': 'Subway'
      },
      {
        'name': 'Chicken Teriyaki',
        'price': 7.99,
        'category': 'Lunch',
        'rating': 4.5,
        'dealType': 'Featured',
        'store': 'Subway'
      },
      {
        'name': 'Tuna Sub',
        'price': 6.99,
        'category': 'Lunch',
        'rating': 4.3,
        'dealType': 'Value',
        'store': 'Subway'
      },

      // In-N-Out
      {
        'name': 'Double-Double',
        'price': 4.45,
        'category': 'Lunch',
        'rating': 4.9,
        'dealType': 'Iconic',
        'store': 'In-N-Out'
      },
      {
        'name': 'Cheeseburger',
        'price': 3.15,
        'category': 'Lunch',
        'rating': 4.8,
        'dealType': 'Classic',
        'store': 'In-N-Out'
      },
      {
        'name': 'Animal Style Fries',
        'price': 4.20,
        'category': 'Snack',
        'rating': 4.9,
        'dealType': 'Secret Menu',
        'store': 'In-N-Out'
      },
      {
        'name': 'Protein Style Burger',
        'price': 3.45,
        'category': 'Lunch',
        'rating': 4.7,
        'dealType': 'Low Carb',
        'store': 'In-N-Out'
      },
      {
        'name': 'Neapolitan Shake',
        'price': 2.95,
        'category': 'Dessert',
        'rating': 4.6,
        'dealType': 'Sweet',
        'store': 'In-N-Out'
      },

      // Starbucks
      {
        'name': 'Bacon Egg Bites',
        'price': 5.45,
        'category': 'Breakfast',
        'rating': 4.6,
        'dealType': 'Protein',
        'store': 'Starbucks'
      },
      {
        'name': 'Spinach Feta Wrap',
        'price': 4.95,
        'category': 'Breakfast',
        'rating': 4.5,
        'dealType': 'Veggie',
        'store': 'Starbucks'
      },
      {
        'name': 'Turkey Pesto Panini',
        'price': 7.45,
        'category': 'Lunch',
        'rating': 4.4,
        'dealType': 'Hot Food',
        'store': 'Starbucks'
      },
      {
        'name': 'Avocado Spread',
        'price': 6.95,
        'category': 'Breakfast',
        'rating': 4.3,
        'dealType': 'Healthy',
        'store': 'Starbucks'
      },
      {
        'name': 'Cake Pop',
        'price': 2.95,
        'category': 'Dessert',
        'rating': 4.7,
        'dealType': 'Treat',
        'store': 'Starbucks'
      },

      // Panda Express
      {
        'name': 'Orange Chicken Bowl',
        'price': 8.80,
        'category': 'Lunch',
        'rating': 4.7,
        'dealType': 'Signature',
        'store': 'Panda Express'
      },
      {
        'name': 'Beijing Beef',
        'price': 9.30,
        'category': 'Lunch',
        'rating': 4.6,
        'dealType': 'Popular',
        'store': 'Panda Express'
      },
      {
        'name': 'String Bean Chicken',
        'price': 8.30,
        'category': 'Lunch',
        'rating': 4.5,
        'dealType': 'Lighter',
        'store': 'Panda Express'
      },
      {
        'name': 'Honey Walnut Shrimp',
        'price': 10.30,
        'category': 'Lunch',
        'rating': 4.8,
        'dealType': 'Premium',
        'store': 'Panda Express'
      },
      {
        'name': 'Chow Mein',
        'price': 4.20,
        'category': 'Side',
        'rating': 4.6,
        'dealType': 'Classic',
        'store': 'Panda Express'
      },

      // Chick-fil-A
      {
        'name': 'Chicken Sandwich',
        'price': 4.75,
        'category': 'Lunch',
        'rating': 4.9,
        'dealType': 'Original',
        'store': 'Chick-fil-A'
      },
      {
        'name': 'Spicy Deluxe',
        'price': 5.85,
        'category': 'Lunch',
        'rating': 4.8,
        'dealType': 'Spicy',
        'store': 'Chick-fil-A'
      },
      {
        'name': 'Grilled Nuggets',
        'price': 5.45,
        'category': 'Lunch',
        'rating': 4.7,
        'dealType': 'Healthy',
        'store': 'Chick-fil-A'
      },
      {
        'name': 'Waffle Fries',
        'price': 2.45,
        'category': 'Side',
        'rating': 4.9,
        'dealType': 'Iconic',
        'store': 'Chick-fil-A'
      },
      {
        'name': 'Cobb Salad',
        'price': 9.19,
        'category': 'Lunch',
        'rating': 4.6,
        'dealType': 'Fresh',
        'store': 'Chick-fil-A'
      },

      // Blaze Pizza
      {
        'name': 'Build Your Own Pizza',
        'price': 9.65,
        'category': 'Dinner',
        'rating': 4.6,
        'dealType': 'Custom',
        'store': 'Blaze Pizza'
      },
      {
        'name': 'Meat Eater Pizza',
        'price': 9.65,
        'category': 'Dinner',
        'rating': 4.7,
        'dealType': 'Signature',
        'store': 'Blaze Pizza'
      },
      {
        'name': 'Veg Out Pizza',
        'price': 9.65,
        'category': 'Dinner',
        'rating': 4.5,
        'dealType': 'Veggie',
        'store': 'Blaze Pizza'
      },
      {
        'name': 'White Top Pizza',
        'price': 9.65,
        'category': 'Dinner',
        'rating': 4.6,
        'dealType': 'Gourmet',
        'store': 'Blaze Pizza'
      },
      {
        'name': 'BBQ Chicken Pizza',
        'price': 9.65,
        'category': 'Dinner',
        'rating': 4.8,
        'dealType': 'Popular',
        'store': 'Blaze Pizza'
      },

      // Sweetgreen
      {
        'name': 'Harvest Bowl',
        'price': 12.95,
        'category': 'Lunch',
        'rating': 4.7,
        'dealType': 'Seasonal',
        'store': 'Sweetgreen'
      },
      {
        'name': 'Kale Caesar',
        'price': 11.95,
        'category': 'Lunch',
        'rating': 4.6,
        'dealType': 'Classic',
        'store': 'Sweetgreen'
      },
      {
        'name': 'Crispy Rice Bowl',
        'price': 13.50,
        'category': 'Lunch',
        'rating': 4.8,
        'dealType': 'Trending',
        'store': 'Sweetgreen'
      },
      {
        'name': 'Fish Taco',
        'price': 12.50,
        'category': 'Lunch',
        'rating': 4.5,
        'dealType': 'Protein',
        'store': 'Sweetgreen'
      },
      {
        'name': 'Shroomami Bowl',
        'price': 12.95,
        'category': 'Lunch',
        'rating': 4.7,
        'dealType': 'Vegan',
        'store': 'Sweetgreen'
      },
    ];
  }
}

class HomeContent extends StatelessWidget {
  final VoidCallback onFindDealsPressed;
  final Function(String) onCategorySelected;

  const HomeContent({
    super.key,
    required this.onFindDealsPressed,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Card
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFD22630), // CSUN Red
                  Color(0xFFB71C1C), // Dark Red
                  Color(0xFF000000), // CSUN Black
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFD22630).withAlpha(102),
                  blurRadius: 20,
                  spreadRadius: 2,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Card(
              elevation: 0,
              color: Colors.transparent,
              child: Padding(
                padding: const EdgeInsets.all(28.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withAlpha(77),
                                Colors.white.withAlpha(51),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withAlpha(128),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(26),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.savings_rounded,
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
                                'Welcome to',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              Text(
                                'BargainBites!',
                                style: TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Find the best food deals on campus and save money on every meal!',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withAlpha(77),
                            blurRadius: 12,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: onFindDealsPressed,
                          icon: const Icon(Icons.search_rounded,
                              color: Color(0xFFD22630), size: 24),
                          label: const Text(
                            'Find Deals Now',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFFD22630),
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 28),

          // Savings Spotlight
          Row(
            children: [
              Container(
                width: 5,
                height: 28,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFD22630),
                      Color(0xFF000000),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Savings Spotlight',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF4C1D95),
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            elevation: 6,
            shadowColor: const Color(0xFFD22630).withAlpha(76),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFFFFFFFF),
                    Color(0xFFFAF5FF),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFD22630).withAlpha(51),
                  width: 1.5,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18.0),
                child: Row(
                  children: [
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFD22630),
                            Color(0xFF000000),
                          ],
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFD22630).withAlpha(102),
                            blurRadius: 12,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.savings_rounded,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                    const SizedBox(width: 18),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Weekly Savings Alert',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFD22630),
                              letterSpacing: 0.3,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Up to 30% off fresh produce at local markets this week!',
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 28),

          // Popular Categories
          Row(
            children: [
              Container(
                width: 5,
                height: 28,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFD22630),
                      Color(0xFF000000),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Popular Categories',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF4C1D95),
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildCategoryCard('Burgers', Icons.lunch_dining,
                    const Color(0xFFE74C3C), 'burger'),
                _buildCategoryCard('Pizza', Icons.local_pizza,
                    const Color(0xFFF39C12), 'pizza'),
                _buildCategoryCard('Salads', Icons.eco_outlined,
                    const Color(0xFF27AE60), 'salad'),
                _buildCategoryCard('Mexican', Icons.restaurant_menu,
                    const Color(0xFFE67E22), 'burrito'),
                _buildCategoryCard(
                    'Coffee', Icons.coffee, const Color(0xFF8B4513), 'coffee'),
                _buildCategoryCard(
                    'Desserts', Icons.cake, const Color(0xFFE91E63), 'cookie'),
                _buildCategoryCard('Asian', Icons.ramen_dining,
                    const Color(0xFF9B59B6), 'taco'),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // Best Price Deals
          Row(
            children: [
              Container(
                width: 5,
                height: 28,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFD22630),
                      Color(0xFFFF6B6B),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                '🔥 Best Deals Today',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF4C1D95),
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildDealCard(
            'The Arbor Grill',
            'Classic Burger',
            'Student Special',
            '\$5.99',
            const Color(0xFF2E8B57),
            Icons.lunch_dining,
          ),
          _buildDealCard(
            'Sierra Center',
            'Chicken Burrito Bowl',
            'Combo Deal',
            '\$7.49',
            const Color(0xFF4CB0AF),
            Icons.dinner_dining,
          ),
          _buildDealCard(
            'Freudian Sip',
            'Fresh Salad & Drink',
            'Healthy Choice',
            '\$6.25',
            const Color(0xFF3A6EA5),
            Icons.emoji_food_beverage,
          ),
          _buildDealCard(
            'El Pollo Loco',
            'Fire-Grilled Chicken',
            'Weekly Special',
            '\$8.99',
            const Color(0xFF2E8B57),
            Icons.restaurant,
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(
      String title, IconData icon, Color iconColor, String searchTerm) {
    return InkWell(
      onTap: () {
        // Navigate to search tab with category filter
        onCategorySelected(searchTerm);
      },
      borderRadius: BorderRadius.circular(12),
      child: Card(
        elevation: 2,
        margin: const EdgeInsets.only(right: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Container(
          width: 100,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                iconColor.withAlpha(26),
                iconColor.withAlpha(13),
              ],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 36,
                color: iconColor,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: iconColor.withAlpha(38),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'View',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF2C3E50),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDealCard(String store, String item, String deal, String price,
      Color storeColor, IconData foodIcon) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              Colors.white,
              storeColor.withAlpha(5),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      storeColor.withAlpha(204),
                      storeColor,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: storeColor.withAlpha(77),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  foodIcon,
                  color: Colors.white,
                  size: 36,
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
                        Expanded(
                          child: Text(
                            item,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: Color(0xFF2C3E50),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2E8B57).withAlpha(26),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFF2E8B57).withAlpha(77),
                            ),
                          ),
                          child: Text(
                            deal,
                            style: const TextStyle(
                              color: Color(0xFF2E8B57),
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.store, size: 14, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          store,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      price,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Color(0xFF2E8B57),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
