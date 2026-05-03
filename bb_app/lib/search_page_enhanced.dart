import 'package:flutter/material.dart';
import 'package:postgres/postgres.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import 'dart:convert';
import 'dart:math';
import 'dart:async';
import 'database/app_database_fooditem_crud.dart';
import 'database/app_database_storefooditem_crud.dart';
import 'database/app_database_foodstore_crud.dart';
import 'models/model_foodItem.dart';
import 'models/model_storefooditem.dart';
import 'models/model_foodstore.dart';
import 'database/app_database_pricesubmission_crud.dart';
import 'submit_change_page.dart';

// Enhanced API service for food data
class FoodAPIService {
  static const String _mealDBBaseUrl = 'https://www.themealdb.com/api/json/v1/1';
  
  // Fetch meals by category with detailed nutrition
  static Future<List<Map<String, dynamic>>> fetchMealsByCategory(String category) async {
    try {
      final response = await http.get(
        Uri.parse('$_mealDBBaseUrl/filter.php?c=$category'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final meals = data['meals'] as List<dynamic>?;
        
        if (meals != null) {
          // Fetch details for each meal
          List<Map<String, dynamic>> detailedMeals = [];
          for (var meal in meals.take(5)) {
            final details = await fetchMealDetails(meal['idMeal']);
            if (details != null) {
              detailedMeals.add(details);
            }
          }
          return detailedMeals;
        }
      }
    } catch (e) {
      debugPrint('Error fetching meals for category $category: $e');
    }
    return [];
  }

  // Fetch detailed meal information
  static Future<Map<String, dynamic>?> fetchMealDetails(String mealId) async {
    try {
      final response = await http.get(
        Uri.parse('$_mealDBBaseUrl/lookup.php?i=$mealId'),
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final meals = data['meals'] as List<dynamic>?;
        if (meals != null && meals.isNotEmpty) {
          return meals[0] as Map<String, dynamic>;
        }
      }
    } catch (e) {
      debugPrint('Error fetching meal details for $mealId: $e');
    }
    return null;
  }

  // Search meals by name
  static Future<List<Map<String, dynamic>>> searchMeals(String query) async {
    try {
      final response = await http.get(
        Uri.parse('$_mealDBBaseUrl/search.php?s=$query'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final meals = data['meals'] as List<dynamic>?;
        return meals?.cast<Map<String, dynamic>>() ?? [];
      }
    } catch (e) {
      debugPrint('Error searching meals: $e');
    }
    return [];
  }
}

class SearchPageEnhanced extends StatefulWidget {
  const SearchPageEnhanced({super.key});

  @override
  State<SearchPageEnhanced> createState() => _SearchPageEnhancedState();
}

class _SearchPageEnhancedState extends State<SearchPageEnhanced> with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showNutritionalInfo = false;
  String _selectedCategory = 'All';
  Timer? _debounceTimer;

  late PostgreSQLConnection connection;
  late AppDatabaseFoodItemCrud foodItemCrud;
  late AppDatabaseStoreFoodItemCrud storeFoodItemCrud;
  late AppDatabaseFoodStoreCrud foodStoreCrud;

  List<FoodItemDisplay> _foodItems = [];
  List<FoodItemDisplay> _filteredItems = [];
  bool _isLoading = true;
  bool _isSearching = false;

  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  final List<String> _categories = [
    'All',
    'Beef',
    'Chicken',
    'Dessert',
    'Pasta',
    'Seafood',
    'Vegetarian',
    'Breakfast',
  ];

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadSampleData();
    _fetchFoodFromAPI();
    _initDbAndLoadData();
  }

  void _initAnimations() {
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    _fadeController.forward();
    _slideController.forward();
  }

  void _loadSampleData() {
    _foodItems = [
      FoodItemDisplay(
        id: 1,
        name: 'Classic Burger',
        category: 'Burger',
        markets: ['The Arbor Grill', 'Sierra Center'],
        prices: {'The Arbor Grill': 5.99, 'Sierra Center': 6.49},
        stockStatus: {'The Arbor Grill': 'In Stock', 'Sierra Center': 'In Stock'},
        nutritionalValues: {
          'Calories': '650',
          'Protein': '28',
          'Fat': '35',
          'Carbohydrates': '48'
        },
        imageUrl: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=400&h=400&fit=crop',
      ),
      FoodItemDisplay(
        id: 2,
        name: 'Chicken Burrito Bowl',
        category: 'Mexican',
        markets: ['Sierra Center', 'El Pollo Loco'],
        prices: {'Sierra Center': 7.49, 'El Pollo Loco': 8.99},
        stockStatus: {'Sierra Center': 'In Stock', 'El Pollo Loco': 'In Stock'},
        nutritionalValues: {
          'Calories': '480',
          'Protein': '30',
          'Fat': '14',
          'Carbohydrates': '58'
        },
        imageUrl: 'https://images.unsplash.com/photo-1565299507177-b0ac66763828?w=400&h=400&fit=crop',
      ),
      FoodItemDisplay(
        id: 3,
        name: 'Caesar Salad',
        category: 'Salad',
        markets: ['Freudian Sip', 'The Arbor Market'],
        prices: {'Freudian Sip': 6.99, 'The Arbor Market': 7.49},
        stockStatus: {'Freudian Sip': 'In Stock', 'The Arbor Market': 'In Stock'},
        nutritionalValues: {
          'Calories': '350',
          'Protein': '14',
          'Fat': '24',
          'Carbohydrates': '22'
        },
        imageUrl: 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=400&h=400&fit=crop',
      ),
    ];
    _filteredItems = _foodItems;
  }

  Future<void> _fetchFoodFromAPI() async {
    try {
      List<FoodItemDisplay> apiFoodItems = [];
      int idCounter = 100;

      for (var category in _categories.skip(1)) {
        final meals = await FoodAPIService.fetchMealsByCategory(category);
        
        for (var meal in meals.take(3)) {
          final random = Random();
          final basePrice = 5.99 + random.nextDouble() * 10;
          
          final markets = ['The Arbor Grill', 'Sierra Center', 'Freudian Sip'];
          final selectedMarkets = markets.take(1 + random.nextInt(3)).toList();
          
          Map<String, double> prices = {};
          Map<String, String> stockStatus = {};
          
          for (var market in selectedMarkets) {
            prices[market] = double.parse((basePrice + random.nextDouble() * 2 - 1).toStringAsFixed(2));
            stockStatus[market] = random.nextBool() ? 'In Stock' : 'Low Stock';
          }
          
          apiFoodItems.add(FoodItemDisplay(
            id: idCounter++,
            name: meal['strMeal'] ?? 'Unknown',
            category: category,
            markets: selectedMarkets,
            prices: prices,
            stockStatus: stockStatus,
            nutritionalValues: {
              'Calories': '${300 + random.nextInt(500)}',
              'Protein': '${10 + random.nextInt(30)}',
              'Fat': '${8 + random.nextInt(35)}',
              'Carbohydrates': '${20 + random.nextInt(60)}'
            },
            imageUrl: meal['strMealThumb'],
            ingredients: _extractIngredients(meal),
            instructions: meal['strInstructions'],
          ));
        }
      }

      if (mounted) {
        setState(() {
          _foodItems = [..._foodItems, ...apiFoodItems];
          _applyFilters();
        });
      }
    } catch (e) {
      debugPrint('Error fetching food from API: $e');
    }
  }

  List<String> _extractIngredients(Map<String, dynamic> meal) {
    List<String> ingredients = [];
    for (int i = 1; i <= 20; i++) {
      final ingredient = meal['strIngredient$i'];
      final measure = meal['strMeasure$i'];
      if (ingredient != null && ingredient.toString().isNotEmpty) {
        ingredients.add('${measure ?? ''} $ingredient'.trim());
      }
    }
    return ingredients;
  }

  Future<void> _initDbAndLoadData() async {
    connection = PostgreSQLConnection(
      'YOUR_DB_HOST',
      5432,
      'YOUR_DB_NAME',
      username: 'YOUR_DB_USERNAME',
      password: 'YOUR_DB_PASSWORD',
    );
    
    try {
      await connection.open();
      foodItemCrud = AppDatabaseFoodItemCrud(connection);
      storeFoodItemCrud = AppDatabaseStoreFoodItemCrud(connection);
      foodStoreCrud = AppDatabaseFoodStoreCrud(connection);
      await _loadFoodItems();
    } catch (e) {
      debugPrint('Database connection failed: $e');
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadFoodItems({String? searchQuery}) async {
    try {
      List<FoodItem> foodItems;
      if (searchQuery == null || searchQuery.isEmpty) {
        foodItems = await foodItemCrud.getFirstTenFoodItems();
      } else {
        foodItems = await foodItemCrud.searchFoodItemsByName(searchQuery);
      }

      if (foodItems.isEmpty) return;

      List<StoreFoodItem> storeFoodItems = await storeFoodItemCrud.getAllStoreFoodItems();
      List<FoodStore> foodStores = await foodStoreCrud.getAllFoodStores();

      Map<int, String> storeIdToName = {
        for (var store in foodStores) store.id!: store.name
      };

      List<FoodItemDisplay> displayItems = [];

      for (var foodItem in foodItems) {
        List<String> markets = [];
        Map<String, double> prices = {};
        Map<String, String> stockStatus = {};

        for (var sfi in storeFoodItems) {
          if (sfi.id.foodId == foodItem.id) {
            String storeName = storeIdToName[sfi.id.storeId] ?? 'Unknown Store';
            markets.add(storeName);
            prices[storeName] = sfi.price ?? 0.0;
            stockStatus[storeName] = sfi.available == true ? 'In Stock' : 'Out of Stock';
          }
        }

        displayItems.add(FoodItemDisplay(
          id: foodItem.id,
          name: foodItem.name,
          category: 'Database',
          markets: markets,
          prices: prices,
          stockStatus: stockStatus,
          nutritionalValues: {
            'Calories': foodItem.calories?.toString() ?? 'N/A',
            'Protein': foodItem.protein?.toString() ?? 'N/A',
            'Fat': foodItem.fat?.toString() ?? 'N/A',
            'Carbohydrates': foodItem.carbohydrates?.toString() ?? 'N/A',
          },
        ));
      }

      if (mounted) {
        setState(() {
          _foodItems = [..._foodItems, ...displayItems];
        });
      }
    } catch (e) {
      debugPrint('Error loading food items: $e');
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredItems = _foodItems.where((item) {
        final matchesSearch = _searchQuery.isEmpty ||
            item.name.toLowerCase().contains(_searchQuery.toLowerCase());
        final matchesCategory = _selectedCategory == 'All' ||
            item.category == _selectedCategory;
        return matchesSearch && matchesCategory;
      }).toList();
    });
  }

  void _onSearchChanged(String value) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    
    _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
      setState(() {
        _searchQuery = value;
        _isSearching = true;
      });

      if (value.length >= 3) {
        final results = await FoodAPIService.searchMeals(value);
        if (results.isNotEmpty && mounted) {
          // Add search results to food items
          // Implement as needed
        }
      }

      _applyFilters();
      
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF8FAFC),
              Color(0xFFE0E7FF),
              Color(0xFFFAE8FF),
            ],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              children: [
                _buildHeader(),
                if (!_isLoading) _buildStatsSection(),
                _buildSearchBar(),
                _buildCategoryFilter(),
                Expanded(child: _buildFoodList()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF6366F1),
            Color(0xFF8B5CF6),
            Color(0xFFEC4899),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: const Icon(
              Icons.restaurant_menu_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BargainBite',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  'Find the best food deals',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_active,
              color: Colors.white,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsSection() {
    return SlideTransition(
      position: _slideAnimation,
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Colors.white, Color(0xFFFAF5FF)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF8B5CF6).withValues(alpha: 0.3),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6366F1).withValues(alpha: 0.15),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem(
              Icons.fastfood_rounded,
              '${_foodItems.length}',
              'Items',
              const Color(0xFF6366F1),
            ),
            _buildDivider(),
            _buildStatItem(
              Icons.store_rounded,
              '6',
              'Stores',
              const Color(0xFF8B5CF6),
            ),
            _buildDivider(),
            _buildStatItem(
              Icons.local_fire_department_rounded,
              'Live',
              'Deals',
              const Color(0xFFEC4899),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color, color.withValues(alpha: 0.7)],
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 28),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 60,
      width: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.grey.shade300,
            Colors.transparent,
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6366F1).withValues(alpha: 0.2),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search for burgers, pizza, salads...',
            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 15),
            prefixIcon: Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.search_rounded, color: Colors.white, size: 22),
            ),
            suffixIcon: _isSearching
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      )
                    : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
          ),
          onChanged: _onSearchChanged,
        ),
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = _selectedCategory == category;
          
          return AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.only(right: 12),
            child: FilterChip(
              label: Text(category),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  _selectedCategory = category;
                  _applyFilters();
                });
              },
              backgroundColor: Colors.white,
              selectedColor: const Color(0xFF6366F1).withValues(alpha: 0.2),
              checkmarkColor: const Color(0xFF6366F1),
              side: BorderSide(
                color: isSelected ? const Color(0xFF6366F1) : Colors.grey.shade300,
                width: isSelected ? 2 : 1,
              ),
              labelStyle: TextStyle(
                color: isSelected ? const Color(0xFF6366F1) : Colors.grey[700],
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 14,
              ),
              elevation: isSelected ? 4 : 0,
              shadowColor: const Color(0xFF6366F1).withValues(alpha: 0.3),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFoodList() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.network(
              'https://assets3.lottiefiles.com/packages/lf20_ryrdqkox.json',
              width: 200,
              height: 200,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(
                  Icons.search_off,
                  size: 120,
                  color: Color(0xFF6366F1),
                );
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'Loading delicious deals...',
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFF6366F1),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    if (_filteredItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Lottie.network(
              'https://assets9.lottiefiles.com/packages/lf20_0s6tfbuc.json',
              width: 200,
              height: 200,
              errorBuilder: (context, error, stackTrace) {
                return Icon(
                  Icons.search_off_rounded,
                  size: 80,
                  color: Colors.grey[400],
                );
              },
            ),
            const SizedBox(height: 20),
            Text(
              'No items found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your search or filters',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredItems.length,
      itemBuilder: (context, index) {
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: 300 + (index * 50)),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            return Transform.translate(
              offset: Offset(0, 50 * (1 - value)),
              child: Opacity(
                opacity: value,
                child: child,
              ),
            );
          },
          child: EnhancedFoodItemCard(
            foodItem: _filteredItems[index],
            showNutritionalInfo: _showNutritionalInfo,
            onToggleNutritionalInfo: () {
              setState(() {
                _showNutritionalInfo = !_showNutritionalInfo;
              });
            },
            foodItemCrud: foodItemCrud,
            foodStoreCrud: foodStoreCrud,
            priceSubmissionCrud: AppDatabasePriceSubmissionCrud(connection),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }
}

class FoodItemDisplay {
  final int? id;
  final String name;
  final String category;
  final List<String> markets;
  final Map<String, double> prices;
  final Map<String, String> stockStatus;
  final Map<String, String> nutritionalValues;
  final String? imageUrl;
  final List<String>? ingredients;
  final String? instructions;

  FoodItemDisplay({
    required this.id,
    required this.name,
    required this.category,
    required this.markets,
    required this.prices,
    required this.stockStatus,
    required this.nutritionalValues,
    this.imageUrl,
    this.ingredients,
    this.instructions,
  });
}

class EnhancedFoodItemCard extends StatefulWidget {
  final FoodItemDisplay foodItem;
  final bool showNutritionalInfo;
  final VoidCallback onToggleNutritionalInfo;
  final AppDatabaseFoodItemCrud foodItemCrud;
  final AppDatabaseFoodStoreCrud foodStoreCrud;
  final AppDatabasePriceSubmissionCrud priceSubmissionCrud;

  const EnhancedFoodItemCard({
    super.key,
    required this.foodItem,
    required this.showNutritionalInfo,
    required this.onToggleNutritionalInfo,
    required this.foodItemCrud,
    required this.foodStoreCrud,
    required this.priceSubmissionCrud,
  });

  @override
  State<EnhancedFoodItemCard> createState() => _EnhancedFoodItemCardState();
}

class _EnhancedFoodItemCardState extends State<EnhancedFoodItemCard>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  late AnimationController _expandController;
  late Animation<double> _expandAnimation;

  @override
  void initState() {
    super.initState();
    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _expandAnimation = CurvedAnimation(
      parent: _expandController,
      curve: Curves.easeInOut,
    );
  }

  double _getLowestPrice() {
    if (widget.foodItem.prices.isEmpty) return 0.0;
    return widget.foodItem.prices.values.reduce((a, b) => a < b ? a : b);
  }

  IconData _getFoodIcon() {
    final name = widget.foodItem.name.toLowerCase();
    if (name.contains('burger')) return Icons.lunch_dining_rounded;
    if (name.contains('pizza')) return Icons.local_pizza_rounded;
    if (name.contains('salad')) return Icons.eco_rounded;
    if (name.contains('taco') || name.contains('burrito')) {
      return Icons.dinner_dining_rounded;
    }
    if (name.contains('fries')) return Icons.fastfood_rounded;
    if (name.contains('coffee')) return Icons.local_cafe_rounded;
    return Icons.restaurant_menu_rounded;
  }

  Widget _buildStockIndicator(String status) {
    Color color;
    IconData icon;
    
    switch (status) {
      case 'In Stock':
        color = const Color(0xFF10B981);
        icon = Icons.check_circle_rounded;
        break;
      case 'Low Stock':
        color = const Color(0xFFF59E0B);
        icon = Icons.warning_rounded;
        break;
      default:
        color = const Color(0xFFEF4444);
        icon = Icons.cancel_rounded;
    }

    return Row(
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 4),
        Text(
          status,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      elevation: 8,
      shadowColor: const Color(0xFF6366F1).withValues(alpha: 0.2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: const Color(0xFF8B5CF6).withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () {
          setState(() {
            _isExpanded = !_isExpanded;
            if (_isExpanded) {
              _expandController.forward();
            } else {
              _expandController.reverse();
            }
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Hero(
                    tag: 'food_${widget.foodItem.id}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: CachedNetworkImage(
                        imageUrl: widget.foodItem.imageUrl ??
                            'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=400',
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Shimmer.fromColors(
                          baseColor: Colors.grey.shade300,
                          highlightColor: Colors.grey.shade100,
                          child: Container(
                            width: 100,
                            height: 100,
                            color: Colors.white,
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            _getFoodIcon(),
                            size: 50,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.foodItem.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFEC4899), Color(0xFFF472B6)],
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            widget.foodItem.category,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.store_rounded,
                              size: 14,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${widget.foodItem.markets.length} location${widget.foodItem.markets.length > 1 ? 's' : ''}',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF10B981).withValues(alpha: 0.1),
                                const Color(0xFF10B981).withValues(alpha: 0.2),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFF10B981).withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            'From \$${_getLowestPrice().toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Locations section
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.location_on_rounded,
                            size: 18, color: Colors.grey[700]),
                        const SizedBox(width: 6),
                        Text(
                          'Available Locations',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...widget.foodItem.markets.map((market) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  market,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              Text(
                                '\$${widget.foodItem.prices[market]?.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xFF10B981),
                                ),
                              ),
                              const SizedBox(width: 12),
                              _buildStockIndicator(
                                widget.foodItem.stockStatus[market] ?? 'Unknown',
                              ),
                            ],
                          ),
                        )),
                  ],
                ),
              ),

              const SizedBox(height: 12),
              
              // Nutrition section
              SizeTransition(
                sizeFactor: _expandAnimation,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF6366F1).withValues(alpha: 0.05),
                            const Color(0xFF8B5CF6).withValues(alpha: 0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF6366F1).withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.restaurant_rounded,
                                  size: 18, color: Colors.grey[700]),
                              const SizedBox(width: 6),
                              Text(
                                'Nutritional Information',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Colors.grey[800],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildNutritionItem(
                                '🔥',
                                widget.foodItem.nutritionalValues['Calories'] ?? 'N/A',
                                'Calories',
                              ),
                              _buildNutritionItem(
                                '💪',
                                '${widget.foodItem.nutritionalValues['Protein']}g',
                                'Protein',
                              ),
                              _buildNutritionItem(
                                '🥑',
                                '${widget.foodItem.nutritionalValues['Fat']}g',
                                'Fat',
                              ),
                              _buildNutritionItem(
                                '🌾',
                                '${widget.foodItem.nutritionalValues['Carbohydrates']}g',
                                'Carbs',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _isExpanded = !_isExpanded;
                          if (_isExpanded) {
                            _expandController.forward();
                          } else {
                            _expandController.reverse();
                          }
                        });
                      },
                      icon: Icon(
                        _isExpanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 20,
                      ),
                      label: Text(_isExpanded ? 'Less Info' : 'More Info'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF6366F1),
                        side: const BorderSide(color: Color(0xFF6366F1), width: 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SubmitChangePage(
                              foodItemName: widget.foodItem.name,
                              currentPrice: _getLowestPrice(),
                              locations: widget.foodItem.markets,
                              foodItemCrud: widget.foodItemCrud,
                              foodStoreCrud: widget.foodStoreCrud,
                              priceSubmissionCrud: widget.priceSubmissionCrud,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.edit_rounded, size: 20),
                      label: const Text('Update Price'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6366F1),
                        foregroundColor: Colors.white,
                        elevation: 4,
                        shadowColor: const Color(0xFF6366F1).withValues(alpha: 0.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNutritionItem(String emoji, String value, String label) {
    return Column(
      children: [
        Text(
          emoji,
          style: const TextStyle(fontSize: 24),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Color(0xFF1F2937),
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _expandController.dispose();
    super.dispose();
  }
}
