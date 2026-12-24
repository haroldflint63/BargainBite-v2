import 'package:flutter/material.dart';
import 'package:postgres/postgres.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math';
import 'database/app_database_fooditem_crud.dart';
import 'database/app_database_storefooditem_crud.dart';
import 'database/app_database_foodstore_crud.dart';
import 'models/model_food_item.dart';
import 'models/model_storefooditem.dart';
import 'models/model_foodstore.dart';
import 'database/app_database_pricesubmission_crud.dart'; // Added import for price submission crud
import 'submit_change_page.dart'; // Import the SubmitChangePage

// Helper function to get food image URL from Unsplash (free API)
String getFoodImageUrl(String foodName) {
  final lowerName = foodName.toLowerCase();

  // Use Unsplash API with food-related images based on category
  if (lowerName.contains('burger')) {
    return 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=400&h=400&fit=crop';
  } else if (lowerName.contains('pizza')) {
    return 'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=400&h=400&fit=crop';
  } else if (lowerName.contains('salad')) {
    return 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=400&h=400&fit=crop';
  } else if (lowerName.contains('burrito') ||
      lowerName.contains('taco') ||
      lowerName.contains('quesadilla') ||
      lowerName.contains('nachos')) {
    return 'https://images.unsplash.com/photo-1565299507177-b0ac66763828?w=400&h=400&fit=crop';
  } else if (lowerName.contains('coffee') ||
      lowerName.contains('cappuccino') ||
      lowerName.contains('macchiato') ||
      lowerName.contains('espresso')) {
    return 'https://images.unsplash.com/photo-1511920170033-f8396924c348?w=400&h=400&fit=crop';
  } else if (lowerName.contains('cookie') ||
      lowerName.contains('brownie') ||
      lowerName.contains('cake') ||
      lowerName.contains('cheesecake')) {
    return 'https://images.unsplash.com/photo-1558961363-fa8fdf82db35?w=400&h=400&fit=crop';
  } else if (lowerName.contains('sandwich') || lowerName.contains('wrap')) {
    return 'https://images.unsplash.com/photo-1509722747041-616f39b57569?w=400&h=400&fit=crop';
  } else if (lowerName.contains('fries')) {
    return 'https://images.unsplash.com/photo-1573080496219-bb080dd4f877?w=400&h=400&fit=crop';
  } else if (lowerName.contains('teriyaki') ||
      lowerName.contains('pad thai') ||
      lowerName.contains('fried rice') ||
      lowerName.contains('spring roll')) {
    return 'https://images.unsplash.com/photo-1617093727343-374698b1b08d?w=400&h=400&fit=crop';
  } else if (lowerName.contains('smoothie') ||
      lowerName.contains('juice') ||
      lowerName.contains('fruit')) {
    return 'https://images.unsplash.com/photo-1505252585461-04db1eb84625?w=400&h=400&fit=crop';
  } else {
    // Default food image
    return 'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=400&h=400&fit=crop';
  }
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showNutritionalInfo = false;

  late PostgreSQLConnection connection;
  late AppDatabaseFoodItemCrud foodItemCrud;
  late AppDatabaseStoreFoodItemCrud storeFoodItemCrud;
  late AppDatabaseFoodStoreCrud foodStoreCrud;

  List<FoodItemDisplay> _foodItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSampleData(); // Load sample data first
    _fetchFoodFromAPI(); // Fetch from TheMealDB API
    _initDbAndLoadData();
  }

  void _loadSampleData() {
    // Sample real food items that display immediately
    _foodItems = [
      FoodItemDisplay(
        id: 1,
        name: 'Classic Burger',
        markets: ['The Arbor Grill', 'Sierra Center'],
        prices: {'The Arbor Grill': 5.99, 'Sierra Center': 6.49},
        stockStatus: {
          'The Arbor Grill': 'In Stock',
          'Sierra Center': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '650',
          'Protein': '28',
          'Fat': '35',
          'Carbohydrates': '48'
        },
      ),
      FoodItemDisplay(
        id: 2,
        name: 'Chicken Burrito Bowl',
        markets: ['Sierra Center', 'El Pollo Loco'],
        prices: {'Sierra Center': 7.49, 'El Pollo Loco': 8.99},
        stockStatus: {'Sierra Center': 'In Stock', 'El Pollo Loco': 'In Stock'},
        nutritionalValues: {
          'Calories': '480',
          'Protein': '30',
          'Fat': '14',
          'Carbohydrates': '58'
        },
      ),
      FoodItemDisplay(
        id: 3,
        name: 'Caesar Salad',
        markets: ['Freudian Sip', 'The Arbor Market'],
        prices: {'Freudian Sip': 6.99, 'The Arbor Market': 7.49},
        stockStatus: {
          'Freudian Sip': 'In Stock',
          'The Arbor Market': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '350',
          'Protein': '14',
          'Fat': '24',
          'Carbohydrates': '22'
        },
      ),
      FoodItemDisplay(
        id: 4,
        name: 'Pepperoni Pizza Slice',
        markets: ['The Arbor Market', 'Sierra Center'],
        prices: {'The Arbor Market': 3.99, 'Sierra Center': 4.49},
        stockStatus: {
          'The Arbor Market': 'In Stock',
          'Sierra Center': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '310',
          'Protein': '13',
          'Fat': '13',
          'Carbohydrates': '35'
        },
      ),
      FoodItemDisplay(
        id: 5,
        name: 'Veggie Burger',
        markets: ['The Arbor Grill', 'Freudian Sip'],
        prices: {'The Arbor Grill': 6.49, 'Freudian Sip': 6.99},
        stockStatus: {
          'The Arbor Grill': 'In Stock',
          'Freudian Sip': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '420',
          'Protein': '18',
          'Fat': '15',
          'Carbohydrates': '52'
        },
      ),
      FoodItemDisplay(
        id: 6,
        name: 'Chicken Taco',
        markets: ['Sierra Center', 'El Pollo Loco'],
        prices: {'Sierra Center': 3.25, 'El Pollo Loco': 2.99},
        stockStatus: {'Sierra Center': 'In Stock', 'El Pollo Loco': 'In Stock'},
        nutritionalValues: {
          'Calories': '170',
          'Protein': '12',
          'Fat': '7',
          'Carbohydrates': '18'
        },
      ),
      FoodItemDisplay(
        id: 7,
        name: 'Turkey Sandwich',
        markets: ['Freudian Sip', 'Subway'],
        prices: {'Freudian Sip': 6.49, 'Subway': 6.99},
        stockStatus: {'Freudian Sip': 'In Stock', 'Subway': 'In Stock'},
        nutritionalValues: {
          'Calories': '420',
          'Protein': '28',
          'Fat': '12',
          'Carbohydrates': '48'
        },
      ),
      FoodItemDisplay(
        id: 8,
        name: 'French Fries',
        markets: ['The Arbor Grill', 'Sierra Center', 'El Pollo Loco'],
        prices: {
          'The Arbor Grill': 2.99,
          'Sierra Center': 2.49,
          'El Pollo Loco': 2.99
        },
        stockStatus: {
          'The Arbor Grill': 'In Stock',
          'Sierra Center': 'In Stock',
          'El Pollo Loco': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '380',
          'Protein': '5',
          'Fat': '18',
          'Carbohydrates': '48'
        },
      ),
      FoodItemDisplay(
        id: 9,
        name: 'Iced Coffee',
        markets: ['Freudian Sip', 'The Arbor Grill'],
        prices: {'Freudian Sip': 3.49, 'The Arbor Grill': 2.49},
        stockStatus: {
          'Freudian Sip': 'In Stock',
          'The Arbor Grill': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '120',
          'Protein': '2',
          'Fat': '3',
          'Carbohydrates': '20'
        },
      ),
      FoodItemDisplay(
        id: 10,
        name: 'Breakfast Burrito',
        markets: ['The Arbor Market', 'Sierra Center'],
        prices: {'The Arbor Market': 4.99, 'Sierra Center': 5.49},
        stockStatus: {
          'The Arbor Market': 'In Stock',
          'Sierra Center': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '520',
          'Protein': '24',
          'Fat': '26',
          'Carbohydrates': '48'
        },
      ),
      FoodItemDisplay(
        id: 11,
        name: 'Greek Salad',
        markets: ['Freudian Sip'],
        prices: {'Freudian Sip': 7.49},
        stockStatus: {'Freudian Sip': 'In Stock'},
        nutritionalValues: {
          'Calories': '320',
          'Protein': '12',
          'Fat': '22',
          'Carbohydrates': '18'
        },
      ),
      FoodItemDisplay(
        id: 12,
        name: 'Bacon Cheeseburger',
        markets: ['The Arbor Grill'],
        prices: {'The Arbor Grill': 7.99},
        stockStatus: {'The Arbor Grill': 'In Stock'},
        nutritionalValues: {
          'Calories': '780',
          'Protein': '32',
          'Fat': '45',
          'Carbohydrates': '52'
        },
      ),
      FoodItemDisplay(
        id: 13,
        name: 'Chicken Caesar Wrap',
        markets: ['Freudian Sip', 'Subway'],
        prices: {'Freudian Sip': 6.99, 'Subway': 7.49},
        stockStatus: {'Freudian Sip': 'In Stock', 'Subway': 'In Stock'},
        nutritionalValues: {
          'Calories': '520',
          'Protein': '32',
          'Fat': '22',
          'Carbohydrates': '48'
        },
      ),
      FoodItemDisplay(
        id: 14,
        name: 'Cheese Pizza Slice',
        markets: ['The Arbor Market'],
        prices: {'The Arbor Market': 3.49},
        stockStatus: {'The Arbor Market': 'In Stock'},
        nutritionalValues: {
          'Calories': '285',
          'Protein': '12',
          'Fat': '10',
          'Carbohydrates': '36'
        },
      ),
      FoodItemDisplay(
        id: 15,
        name: 'Sweet Potato Fries',
        markets: ['The Arbor Grill'],
        prices: {'The Arbor Grill': 3.49},
        stockStatus: {'The Arbor Grill': 'In Stock'},
        nutritionalValues: {
          'Calories': '360',
          'Protein': '4',
          'Fat': '16',
          'Carbohydrates': '52'
        },
      ),
      // More Burgers
      FoodItemDisplay(
        id: 16,
        name: 'Double Bacon Burger',
        markets: ['The Arbor Grill', 'Sierra Center'],
        prices: {'The Arbor Grill': 8.99, 'Sierra Center': 9.49},
        stockStatus: {
          'The Arbor Grill': 'In Stock',
          'Sierra Center': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '920',
          'Protein': '45',
          'Fat': '58',
          'Carbohydrates': '52'
        },
      ),
      FoodItemDisplay(
        id: 17,
        name: 'Mushroom Swiss Burger',
        markets: ['The Arbor Grill'],
        prices: {'The Arbor Grill': 7.49},
        stockStatus: {'The Arbor Grill': 'In Stock'},
        nutritionalValues: {
          'Calories': '680',
          'Protein': '30',
          'Fat': '38',
          'Carbohydrates': '48'
        },
      ),
      // More Pizza
      FoodItemDisplay(
        id: 18,
        name: 'Supreme Pizza Slice',
        markets: ['The Arbor Market', 'Sierra Center'],
        prices: {'The Arbor Market': 4.49, 'Sierra Center': 4.99},
        stockStatus: {
          'The Arbor Market': 'In Stock',
          'Sierra Center': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '340',
          'Protein': '15',
          'Fat': '16',
          'Carbohydrates': '36'
        },
      ),
      FoodItemDisplay(
        id: 19,
        name: 'Veggie Pizza Slice',
        markets: ['The Arbor Market'],
        prices: {'The Arbor Market': 3.99},
        stockStatus: {'The Arbor Market': 'In Stock'},
        nutritionalValues: {
          'Calories': '270',
          'Protein': '11',
          'Fat': '9',
          'Carbohydrates': '38'
        },
      ),
      FoodItemDisplay(
        id: 20,
        name: 'BBQ Chicken Pizza Slice',
        markets: ['Sierra Center'],
        prices: {'Sierra Center': 4.99},
        stockStatus: {'Sierra Center': 'In Stock'},
        nutritionalValues: {
          'Calories': '320',
          'Protein': '18',
          'Fat': '12',
          'Carbohydrates': '38'
        },
      ),
      // More Salads
      FoodItemDisplay(
        id: 21,
        name: 'Cobb Salad',
        markets: ['Freudian Sip', 'The Arbor Market'],
        prices: {'Freudian Sip': 8.49, 'The Arbor Market': 7.99},
        stockStatus: {
          'Freudian Sip': 'In Stock',
          'The Arbor Market': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '480',
          'Protein': '28',
          'Fat': '32',
          'Carbohydrates': '22'
        },
      ),
      FoodItemDisplay(
        id: 22,
        name: 'Garden Salad',
        markets: ['Freudian Sip', 'Subway'],
        prices: {'Freudian Sip': 5.99, 'Subway': 6.49},
        stockStatus: {'Freudian Sip': 'In Stock', 'Subway': 'In Stock'},
        nutritionalValues: {
          'Calories': '180',
          'Protein': '8',
          'Fat': '8',
          'Carbohydrates': '24'
        },
      ),
      // More Mexican
      FoodItemDisplay(
        id: 23,
        name: 'Carne Asada Burrito',
        markets: ['El Pollo Loco', 'Sierra Center'],
        prices: {'El Pollo Loco': 9.49, 'Sierra Center': 8.99},
        stockStatus: {'El Pollo Loco': 'In Stock', 'Sierra Center': 'In Stock'},
        nutritionalValues: {
          'Calories': '620',
          'Protein': '35',
          'Fat': '22',
          'Carbohydrates': '65'
        },
      ),
      FoodItemDisplay(
        id: 24,
        name: 'Fish Taco',
        markets: ['El Pollo Loco'],
        prices: {'El Pollo Loco': 3.49},
        stockStatus: {'El Pollo Loco': 'In Stock'},
        nutritionalValues: {
          'Calories': '190',
          'Protein': '10',
          'Fat': '9',
          'Carbohydrates': '20'
        },
      ),
      FoodItemDisplay(
        id: 25,
        name: 'Quesadilla',
        markets: ['Sierra Center', 'El Pollo Loco'],
        prices: {'Sierra Center': 5.99, 'El Pollo Loco': 6.49},
        stockStatus: {'Sierra Center': 'In Stock', 'El Pollo Loco': 'In Stock'},
        nutritionalValues: {
          'Calories': '540',
          'Protein': '22',
          'Fat': '28',
          'Carbohydrates': '48'
        },
      ),
      FoodItemDisplay(
        id: 26,
        name: 'Nachos Grande',
        markets: ['Sierra Center'],
        prices: {'Sierra Center': 7.99},
        stockStatus: {'Sierra Center': 'In Stock'},
        nutritionalValues: {
          'Calories': '680',
          'Protein': '18',
          'Fat': '38',
          'Carbohydrates': '65'
        },
      ),
      // Coffee & Drinks
      FoodItemDisplay(
        id: 27,
        name: 'Cappuccino',
        markets: ['Freudian Sip'],
        prices: {'Freudian Sip': 4.49},
        stockStatus: {'Freudian Sip': 'In Stock'},
        nutritionalValues: {
          'Calories': '140',
          'Protein': '8',
          'Fat': '5',
          'Carbohydrates': '14'
        },
      ),
      FoodItemDisplay(
        id: 28,
        name: 'Caramel Macchiato',
        markets: ['Freudian Sip'],
        prices: {'Freudian Sip': 4.99},
        stockStatus: {'Freudian Sip': 'In Stock'},
        nutritionalValues: {
          'Calories': '240',
          'Protein': '10',
          'Fat': '7',
          'Carbohydrates': '34'
        },
      ),
      FoodItemDisplay(
        id: 29,
        name: 'Cold Brew Coffee',
        markets: ['Freudian Sip', 'The Arbor Grill'],
        prices: {'Freudian Sip': 3.99, 'The Arbor Grill': 2.99},
        stockStatus: {
          'Freudian Sip': 'In Stock',
          'The Arbor Grill': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '5',
          'Protein': '0',
          'Fat': '0',
          'Carbohydrates': '1'
        },
      ),
      FoodItemDisplay(
        id: 30,
        name: 'Smoothie Bowl',
        markets: ['Freudian Sip'],
        prices: {'Freudian Sip': 6.99},
        stockStatus: {'Freudian Sip': 'In Stock'},
        nutritionalValues: {
          'Calories': '320',
          'Protein': '8',
          'Fat': '6',
          'Carbohydrates': '58'
        },
      ),
      // Desserts
      FoodItemDisplay(
        id: 31,
        name: 'Chocolate Chip Cookie',
        markets: ['Freudian Sip', 'The Arbor Market'],
        prices: {'Freudian Sip': 2.49, 'The Arbor Market': 1.99},
        stockStatus: {
          'Freudian Sip': 'In Stock',
          'The Arbor Market': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '220',
          'Protein': '3',
          'Fat': '10',
          'Carbohydrates': '32'
        },
      ),
      FoodItemDisplay(
        id: 32,
        name: 'Brownie',
        markets: ['Freudian Sip', 'The Arbor Grill'],
        prices: {'Freudian Sip': 3.49, 'The Arbor Grill': 2.99},
        stockStatus: {
          'Freudian Sip': 'In Stock',
          'The Arbor Grill': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '280',
          'Protein': '4',
          'Fat': '14',
          'Carbohydrates': '38'
        },
      ),
      FoodItemDisplay(
        id: 33,
        name: 'Cheesecake Slice',
        markets: ['Freudian Sip'],
        prices: {'Freudian Sip': 4.99},
        stockStatus: {'Freudian Sip': 'In Stock'},
        nutritionalValues: {
          'Calories': '420',
          'Protein': '8',
          'Fat': '28',
          'Carbohydrates': '38'
        },
      ),
      FoodItemDisplay(
        id: 34,
        name: 'Fruit Cup',
        markets: ['Freudian Sip', 'The Arbor Market'],
        prices: {'Freudian Sip': 3.99, 'The Arbor Market': 3.49},
        stockStatus: {
          'Freudian Sip': 'In Stock',
          'The Arbor Market': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '80',
          'Protein': '1',
          'Fat': '0',
          'Carbohydrates': '20'
        },
      ),
      // Asian
      FoodItemDisplay(
        id: 35,
        name: 'Chicken Teriyaki Bowl',
        markets: ['Sierra Center'],
        prices: {'Sierra Center': 8.49},
        stockStatus: {'Sierra Center': 'In Stock'},
        nutritionalValues: {
          'Calories': '520',
          'Protein': '32',
          'Fat': '14',
          'Carbohydrates': '68'
        },
      ),
      FoodItemDisplay(
        id: 36,
        name: 'Veggie Spring Rolls',
        markets: ['Sierra Center'],
        prices: {'Sierra Center': 4.99},
        stockStatus: {'Sierra Center': 'In Stock'},
        nutritionalValues: {
          'Calories': '240',
          'Protein': '6',
          'Fat': '10',
          'Carbohydrates': '32'
        },
      ),
      FoodItemDisplay(
        id: 37,
        name: 'Pad Thai',
        markets: ['Sierra Center'],
        prices: {'Sierra Center': 9.49},
        stockStatus: {'Sierra Center': 'In Stock'},
        nutritionalValues: {
          'Calories': '680',
          'Protein': '28',
          'Fat': '24',
          'Carbohydrates': '88'
        },
      ),
      FoodItemDisplay(
        id: 38,
        name: 'Fried Rice',
        markets: ['Sierra Center'],
        prices: {'Sierra Center': 6.99},
        stockStatus: {'Sierra Center': 'In Stock'},
        nutritionalValues: {
          'Calories': '480',
          'Protein': '12',
          'Fat': '16',
          'Carbohydrates': '72'
        },
      ),
    ];
  }

  // Fetch food items from TheMealDB API (completely free, no API key needed)
  Future<void> _fetchFoodFromAPI() async {
    try {
      final categories = ['Beef', 'Chicken', 'Dessert', 'Pasta', 'Seafood', 'Vegetarian', 'Breakfast'];
      List<FoodItemDisplay> apiFoodItems = [];
      int idCounter = 100; // Start from 100 to avoid conflicts with sample data

      for (var category in categories) {
        try {
          final response = await http.get(
            Uri.parse('https://www.themealdb.com/api/json/v1/1/filter.php?c=$category'),
          );

          if (response.statusCode == 200) {
            final data = json.decode(response.body);
            final meals = data['meals'] as List<dynamic>?;

            if (meals != null && meals.isNotEmpty) {
              // Take first 3-5 meals from each category
              final mealsToAdd = meals.take(4).toList();
              
              for (var meal in mealsToAdd) {
                final mealName = meal['strMeal'] as String;
                final mealImage = meal['strMealThumb'] as String;
                
                // Generate random prices for different markets
                final random = Random();
                final basePrice = 4.99 + random.nextDouble() * 8; // \$4.99 - \$12.99
                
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
                  name: mealName,
                  markets: selectedMarkets,
                  prices: prices,
                  stockStatus: stockStatus,
                  nutritionalValues: {
                    'Calories': '${300 + random.nextInt(500)}',
                    'Protein': '${10 + random.nextInt(30)}',
                    'Fat': '${8 + random.nextInt(35)}',
                    'Carbohydrates': '${20 + random.nextInt(60)}'
                  },
                  imageUrl: mealImage,
                ));
              }
            }
          }
        } catch (e) {
          debugPrint('Error fetching category $category: $e');
        }
      }

      if (apiFoodItems.isNotEmpty) {
        setState(() {
          // Combine sample data with API data
          _foodItems = [..._foodItems, ...apiFoodItems];
        });
        debugPrint('Successfully loaded ${apiFoodItems.length} items from TheMealDB API');
      }
    } catch (e) {
      debugPrint('Error fetching food from API: $e');
    }
  }

  Future<void> _initDbAndLoadData() async {
    // TODO: Replace with your database credentials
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
      debugPrint('ERROR: Failed to open database connection: $e');
      debugPrint('Using sample data instead');
      // Keep sample data if database fails
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _loadFoodItems({String? searchQuery}) async {
    try {
      List<FoodItem> foodItems;
      if (searchQuery == null || searchQuery.isEmpty) {
        foodItems = await foodItemCrud.getFirstTenFoodItems();
      } else {
        foodItems = await foodItemCrud.searchFoodItemsByName(searchQuery);
      }
      debugPrint(
          'DEBUG: Fetched ${foodItems.length} food items from database.');

      if (foodItems.isEmpty) {
        debugPrint(
            'DEBUG: No food items found in the database. Using sample data.');
        // Keep sample data if database is empty
        return;
      }

      List<StoreFoodItem> storeFoodItems =
          await storeFoodItemCrud.getAllStoreFoodItems();
      List<FoodStore> foodStores = await foodStoreCrud.getAllFoodStores();

      Map<int, String> storeIdToName = {
        for (var store in foodStores) store.id!: store.name
      };

      List<FoodItemDisplay> displayItems = [];

      for (var foodItem in foodItems) {
        try {
          List<String> markets = [];
          Map<String, double> prices = {};
          Map<String, String> stockStatus = {};

          for (var sfi in storeFoodItems) {
            if (sfi.id.foodId == foodItem.id) {
              String storeName =
                  storeIdToName[sfi.id.storeId] ?? 'Unknown Store';
              markets.add(storeName);
              prices[storeName] = sfi.price ?? 0.0;
              stockStatus[storeName] =
                  sfi.available == true ? 'In Stock' : 'Out of Stock';
            }
          }

          Map<String, String> nutritionalValues = {
            'Calories': foodItem.calories?.toString() ?? 'N/A',
            'Protein': foodItem.protein?.toString() ?? 'N/A',
            'Fat': foodItem.fat?.toString() ?? 'N/A',
            'Carbohydrates': foodItem.carbohydrates?.toString() ?? 'N/A',
          };

          displayItems.add(FoodItemDisplay(
            id: foodItem.id,
            name: foodItem.name,
            markets: markets,
            prices: prices,
            stockStatus: stockStatus,
            nutritionalValues: nutritionalValues,
          ));
        } catch (e) {
          debugPrint(
              'ERROR: Failed to process FoodItem: ${foodItem.name}, error: $e');
        }
      }

      setState(() {
        _foodItems = displayItems;
      });
    } catch (e, stacktrace) {
      debugPrint('ERROR: Failed to load food items: $e');
      debugPrint(stacktrace.toString());
      debugPrint('Keeping sample data');
      // Keep sample data on error
    }
  }

  // Method to filter food items based on search query
  List<FoodItemDisplay> _getFilteredFoodItems() {
    if (_searchQuery.isEmpty) {
      return _foodItems;
    }

    return _foodItems
        .where((item) =>
            item.name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final List<FoodItemDisplay> filteredItems = _getFilteredFoodItems();

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF5F7FA),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF8FAFC), // Slate-50
              Color(0xFFE0E7FF), // Indigo-100
              Color(0xFFFAE8FF), // Fuchsia-100
            ],
            stops: [0.0, 0.6, 1.0],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF6366F1), // Indigo-500
                          Color(0xFF8B5CF6), // Violet-500
                          Color(0xFFEC4899), // Pink-500
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6366F1).withAlpha(76),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.white.withAlpha(51),
                                Colors.white.withAlpha(26),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.restaurant_menu_rounded,
                              color: Colors.white, size: 24),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'Find Your Food',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 22,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        // Stats Banner
                        if (_searchQuery.isEmpty && !_isLoading) ...[
                          Container(
                            margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFFFFFFFF),
                                  Color(0xFFFAF5FF),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFF8B5CF6).withAlpha(76),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF6366F1).withAlpha(51),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildStatItem(
                                  Icons.restaurant_menu,
                                  '${_foodItems.length}',
                                  'Food Items',
                                ),
                                Container(
                                  height: 40,
                                  width: 1,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        const Color(0xFF8B5CF6).withAlpha(76),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                                _buildStatItem(
                                  Icons.store,
                                  '6',
                                  'Locations',
                                ),
                                Container(
                                  height: 40,
                                  width: 1,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        const Color(0xFF8B5CF6).withAlpha(76),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                                _buildStatItem(
                                  Icons.local_offer,
                                  'Live',
                                  'Deals Now',
                                ),
                              ],
                            ),
                          ),
                        ],
                        // Search bar
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF6366F1).withAlpha(51),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: TextField(
                              controller: _searchController,
                              decoration: InputDecoration(
                                hintText: 'Search burgers, pizza, salads...',
                                hintStyle: TextStyle(
                                    color: Colors.grey[400], fontSize: 15),
                                prefixIcon: Container(
                                  margin: const EdgeInsets.all(12),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF6366F1),
                                        Color(0xFF8B5CF6),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.search_rounded,
                                      color: Colors.white, size: 20),
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  borderSide: BorderSide(
                                    color:
                                        const Color(0xFF8B5CF6).withAlpha(51),
                                    width: 1.5,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF6366F1),
                                    width: 2.5,
                                  ),
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding:
                                    const EdgeInsets.symmetric(vertical: 18),
                                suffixIcon: _searchQuery.isNotEmpty
                                    ? IconButton(
                                        icon: Icon(Icons.clear_rounded,
                                            color: Colors.grey[400]),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() {
                                            _searchQuery = '';
                                          });
                                        },
                                      )
                                    : null,
                              ),
                              onChanged: (value) async {
                                setState(() {
                                  _searchQuery = value;
                                  _isLoading = true;
                                });
                                await _loadFoodItems(searchQuery: value);
                                setState(() {
                                  _isLoading = false;
                                });
                              },
                            ),
                          ),
                        ),
                        // Filter chips
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                _buildFilterChip('🍔 Burgers', false),
                                const SizedBox(width: 8),
                                _buildFilterChip('🍕 Pizza', false),
                                const SizedBox(width: 8),
                                _buildFilterChip('🥗 Salads', false),
                                const SizedBox(width: 8),
                                _buildFilterChip('🌮 Mexican', false),
                                const SizedBox(width: 8),
                                _buildFilterChip('🍜 Asian', false),
                                const SizedBox(width: 8),
                                _buildFilterChip('💰 Best Deals', false),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Featured Deals Banner
                        if (_searchQuery.isEmpty) ...[
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 5,
                                          height: 24,
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              colors: [
                                                Color(0xFFEC4899),
                                                Color(0xFFF472B6),
                                              ],
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(3),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        const Text(
                                          '🔥 Today\'s Best Deals',
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF4C1D95),
                                            letterSpacing: 0.3,
                                          ),
                                        ),
                                      ],
                                    ),
                                    TextButton(
                                      onPressed: () {},
                                      child: const Text(
                                        'See All',
                                        style: TextStyle(
                                          color: Color(0xFF6366F1),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      _buildFeaturedDeal(
                                        'Classic Burger',
                                        'The Arbor Grill',
                                        5.99,
                                        'Student Special',
                                        Icons.lunch_dining,
                                      ),
                                      const SizedBox(width: 12),
                                      _buildFeaturedDeal(
                                        'Pizza Slice',
                                        'The Arbor Market',
                                        3.49,
                                        'Lunch Deal',
                                        Icons.local_pizza,
                                      ),
                                      const SizedBox(width: 12),
                                      _buildFeaturedDeal(
                                        'Burrito Bowl',
                                        'Sierra Center',
                                        7.49,
                                        'Combo',
                                        Icons.dinner_dining,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Divider(),
                                const SizedBox(height: 8),
                              ],
                            ),
                          ),
                        ],
                        // Food items list
                        Expanded(
                          child: _isLoading
                              ? const Center(
                                  child: CircularProgressIndicator(
                                    color: Color(0xFF2E8B57),
                                  ),
                                )
                              : filteredItems.isEmpty
                                  ? Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.search_off,
                                            size: 64,
                                            color: Colors.grey[400],
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            'No food items found',
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.all(16),
                                      itemCount: filteredItems.length,
                                      itemBuilder: (context, index) {
                                        return FoodItemCard(
                                          foodItem: filteredItems[index],
                                          showNutritionalInfo:
                                              _showNutritionalInfo,
                                          onToggleNutritionalInfo: () {
                                            setState(() {
                                              _showNutritionalInfo =
                                                  !_showNutritionalInfo;
                                            });
                                          },
                                          foodItemCrud: foodItemCrud,
                                          foodStoreCrud: foodStoreCrud,
                                          priceSubmissionCrud:
                                              AppDatabasePriceSubmissionCrud(
                                                  connection),
                                        );
                                      },
                                    ),
                        ),
                      ],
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

  Widget _buildFilterChip(String label, bool selected) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: const Color(0xFF6366F1).withAlpha(51),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (bool value) {
          // TODO: Implement filter logic
        },
        backgroundColor: Colors.white,
        selectedColor: const Color(0xFF6366F1).withAlpha(51),
        checkmarkColor: const Color(0xFF6366F1),
        side: BorderSide(
          color: selected ? const Color(0xFF6366F1) : Colors.grey.shade200,
          width: selected ? 2 : 1,
        ),
        labelStyle: TextStyle(
          color: selected ? const Color(0xFF6366F1) : Colors.grey[700],
          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          fontSize: 13,
        ),
        elevation: selected ? 2 : 0,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
    );
  }

  Widget _buildFeaturedDeal(
      String name, String store, double price, String tag, IconData icon) {
    return Container(
      width: 170,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFFAF5FF),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF8B5CF6).withAlpha(76),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withAlpha(51),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF6366F1),
                      Color(0xFF8B5CF6),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6366F1).withAlpha(76),
                      blurRadius: 6,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFEC4899),
                      Color(0xFFF472B6),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFEC4899).withAlpha(76),
                      blurRadius: 4,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Text(
                  tag,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            name,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Color(0xFF2C3E50),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.store, size: 12, color: Colors.grey[600]),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  store,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '\$${price.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF6366F1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF6366F1),
                Color(0xFF8B5CF6),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6366F1).withAlpha(76),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: 24,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF6366F1),
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

class FoodItemDisplay {
  final int? id;
  final String name;
  final List<String> markets;
  final Map<String, double> prices;
  final Map<String, String> stockStatus;
  final Map<String, String> nutritionalValues;
  final String? imageUrl;

  FoodItemDisplay({
    required this.id,
    required this.name,
    required this.markets,
    required this.prices,
    required this.stockStatus,
    required this.nutritionalValues,
    this.imageUrl,
  });
}

class FoodItemCard extends StatelessWidget {
  final FoodItemDisplay foodItem;
  final bool showNutritionalInfo;
  final VoidCallback onToggleNutritionalInfo;
  final AppDatabaseFoodItemCrud foodItemCrud;
  final AppDatabaseFoodStoreCrud foodStoreCrud;
  final AppDatabasePriceSubmissionCrud priceSubmissionCrud;

  const FoodItemCard({
    super.key,
    required this.foodItem,
    required this.showNutritionalInfo,
    required this.onToggleNutritionalInfo,
    required this.foodItemCrud,
    required this.foodStoreCrud,
    required this.priceSubmissionCrud,
  });

  Widget _buildNutritionItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Color(0xFF2C3E50),
          ),
        ),
        const SizedBox(height: 4),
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
  Widget build(BuildContext context) {
    double getLowestPrice(Map<String, double> prices) {
      if (prices.isEmpty) return 0.0;
      return prices.values
          .reduce((value, element) => value < element ? value : element);
    }

    // Get food icon based on name
    IconData getFoodIcon() {
      final name = foodItem.name.toLowerCase();
      if (name.contains('burger')) return Icons.lunch_dining;
      if (name.contains('pizza')) return Icons.local_pizza;
      if (name.contains('salad')) return Icons.emoji_food_beverage;
      if (name.contains('taco') || name.contains('burrito')) {
        return Icons.dinner_dining;
      }
      if (name.contains('fries') || name.contains('fry')) return Icons.fastfood;
      if (name.contains('sandwich')) return Icons.bakery_dining;
      if (name.contains('chicken')) return Icons.restaurant;
      if (name.contains('coffee') || name.contains('drink')) {
        return Icons.local_cafe;
      }
      return Icons.restaurant_menu;
    }

    Widget buildStockIndicator(String stockStatus) {
      Color color;
      IconData icon;

      switch (stockStatus) {
        case 'In Stock':
          color = Colors.green;
          icon = Icons.check_circle;
        case 'Low Stock':
          color = Colors.orange;
          icon = Icons.warning;
        case 'Out of Stock':
          color = Colors.red;
          icon = Icons.cancel;
        default:
          color = Colors.grey;
          icon = Icons.help;
      }

      return Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Text(
            stockStatus,
            style: TextStyle(
              color: color,
              fontSize: 12,
            ),
          ),
        ],
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shadowColor: Colors.black.withAlpha(26),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image with cached network image
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: getFoodImageUrl(foodItem.name),
                    width: 90,
                    height: 90,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Shimmer.fromColors(
                      baseColor: Color(0xFF2E8B57).withAlpha(77),
                      highlightColor: Color(0xFF4CB0AF).withAlpha(128),
                      child: Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: Colors.white,
                        ),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF2E8B57).withAlpha(179),
                            const Color(0xFF4CB0AF).withAlpha(179),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2E8B57).withAlpha(77),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(getFoodIcon(), size: 48, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        foodItem.name,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2C3E50),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.store, size: 14, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Text(
                            '${foodItem.markets.length} location${foodItem.markets.length > 1 ? 's' : ''}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E8B57).withAlpha(26),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFF2E8B57).withAlpha(77),
                          ),
                        ),
                        child: Text(
                          'From \$${getLowestPrice(foodItem.prices).toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2E8B57),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.location_on,
                          size: 16, color: Colors.grey[700]),
                      const SizedBox(width: 4),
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
                  // Market availability section
                  ...foodItem.markets.map((market) => Padding(
                        padding: const EdgeInsets.only(bottom: 10.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                market,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF2C3E50),
                                ),
                              ),
                            ),
                            Text(
                              '\$${foodItem.prices[market]?.toStringAsFixed(2) ?? "N/A"}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: Color(0xFF2E8B57),
                              ),
                            ),
                            const SizedBox(width: 16),
                            buildStockIndicator(
                                foodItem.stockStatus[market] ?? 'Unknown'),
                          ],
                        ),
                      )),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onToggleNutritionalInfo,
                    icon: const Icon(Icons.info_outline, size: 18),
                    label: const Text('Nutrition'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF2E8B57),
                      side: const BorderSide(color: Color(0xFF2E8B57)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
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
                            foodItemName: foodItem.name,
                            currentPrice: getLowestPrice(foodItem.prices),
                            locations: foodItem.markets,
                            foodItemCrud: foodItemCrud,
                            foodStoreCrud: foodStoreCrud,
                            priceSubmissionCrud: priceSubmissionCrud,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('Update Price'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E8B57),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 2,
                    ),
                  ),
                ),
              ],
            ),
            if (showNutritionalInfo) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2E8B57).withAlpha(13),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF2E8B57).withAlpha(51),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.fitness_center,
                            size: 16, color: Colors.grey[700]),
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
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildNutritionItem('🔥 Calories',
                            foodItem.nutritionalValues['Calories'] ?? 'N/A'),
                        _buildNutritionItem('💪 Protein',
                            '${foodItem.nutritionalValues['Protein']}g'),
                        _buildNutritionItem(
                            '🥑 Fat', '${foodItem.nutritionalValues['Fat']}g'),
                        _buildNutritionItem('🌾 Carbs',
                            '${foodItem.nutritionalValues['Carbohydrates']}g'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
