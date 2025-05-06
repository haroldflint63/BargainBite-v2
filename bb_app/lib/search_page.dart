import 'package:flutter/material.dart';
import 'package:postgres/postgres.dart';
import 'database/app_database_fooditem_crud.dart';
import 'database/app_database_storefooditem_crud.dart';
import 'database/app_database_foodstore_crud.dart';
import 'models/model_foodItem.dart';
import 'models/model_storefooditem.dart';
import 'models/model_foodstore.dart';
import 'database/app_database_pricesubmission_crud.dart'; // Added import for price submission crud
import 'submit_change_page.dart'; // Import the SubmitChangePage

class SearchPage extends StatefulWidget {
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
    _initDbAndLoadData();
  }

  Future<void> _initDbAndLoadData() async {
    // Initialize your PostgreSQL connection here
    connection = PostgreSQLConnection(
      '192.168.1.125', // replace with actual host
      5432, // replace with actual port
      'local_BB', // replace with actual database name
      username: 'postgres', // replace with actual username
      password: 'tiredspider', // replace with actual password
    );
    try {
      await connection.open();

      foodItemCrud = AppDatabaseFoodItemCrud(connection);
      storeFoodItemCrud = AppDatabaseStoreFoodItemCrud(connection);
      foodStoreCrud = AppDatabaseFoodStoreCrud(connection);

      await _loadFoodItems();
    } catch (e) {
      print('ERROR: Failed to open database connection: \$e');
      setState(() {
        _foodItems = [];
      });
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
      print('DEBUG: Fetched \${foodItems.length} food items from database.');
      if (foodItems.isEmpty) {
        print('DEBUG: No food items found in the database.');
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
          print(
              'ERROR: Failed to process FoodItem: \${foodItem.name}, error: \$e');
        }
      }

      setState(() {
        _foodItems = displayItems;
      });
    } catch (e, stacktrace) {
      print('ERROR: Failed to load food items: \$e');
      print(stacktrace);
      setState(() {
        _foodItems = [];
      });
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
      backgroundColor: Colors.lightBlue[100],
      body: Stack(
        children: [
          Column(
            children: [
              AppBar(
                backgroundColor: Colors.white,
                title: Text('What Would you like to eat?'),
                actions: [
                  // Removed the map icon
                ],
              ),
              Expanded(
                child: Column(
                  children: [
                    // Search bar
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search for food items...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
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
                    // Filter chips
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            FilterChip(
                              label: const Text('In Stock'),
                              onSelected: (bool selected) {
                                // TODO: Implement filter by stock status
                              },
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              label: const Text('Price: Low to High'),
                              onSelected: (bool selected) {
                                // TODO: Implement price sorting
                              },
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              label: const Text('Arbor Grill'),
                              onSelected: (bool selected) {
                                // TODO: Implement filter by market
                              },
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              label: const Text('Pollo Loco'),
                              onSelected: (bool selected) {
                                // TODO: Implement filter by market
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Food items list
                    Expanded(
                      child: filteredItems.isEmpty
                          ? const Center(
                              child: Text('No food items found'),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: filteredItems.length,
                              itemBuilder: (context, index) {
                                return FoodItemCard(
                                  foodItem: filteredItems[index],
                                  showNutritionalInfo: _showNutritionalInfo,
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

  FoodItemDisplay({
    required this.id,
    required this.name,
    required this.markets,
    required this.prices,
    required this.stockStatus,
    required this.nutritionalValues,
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

  @override
  Widget build(BuildContext context) {
    double getLowestPrice(Map<String, double> prices) {
      if (prices.isEmpty) return 0.0;
      return prices.values
          .reduce((value, element) => value < element ? value : element);
    }

    Widget _buildStockIndicator(String stockStatus) {
      Color color;
      IconData icon;

      switch (stockStatus) {
        case 'In Stock':
          color = Colors.green;
          icon = Icons.check_circle;
          break;
        case 'Low Stock':
          color = Colors.orange;
          icon = Icons.warning;
          break;
        case 'Out of Stock':
          color = Colors.red;
          icon = Icons.cancel;
          break;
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
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image placeholder
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  // TODO: Replace with actual image loading from network or assets
                  child: const Icon(Icons.image, size: 40, color: Colors.grey),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        foodItem.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Available at ${foodItem.markets.length} markets',
                        style: TextStyle(
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'From \$${getLowestPrice(foodItem.prices)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Available at:',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            // Market availability section
            ...foodItem.markets.map((market) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          market,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                      Text(
                        '\$${foodItem.prices[market]?.toStringAsFixed(2) ?? "N/A"}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 16),
                      _buildStockIndicator(
                          foodItem.stockStatus[market] ?? 'Unknown'),
                    ],
                  ),
                )),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: onToggleNutritionalInfo,
                    child: const Text('View Details'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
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
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.lightBlue,
                    ),
                    child: const Text('Submit Change'),
                  ),
                ],
              ),
            ),
            if (showNutritionalInfo) ...[
              const SizedBox(height: 8),
              Text(
                'Nutritional Information:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('Calories: ${foodItem.nutritionalValues['Calories']}'),
              Text('Protein: ${foodItem.nutritionalValues['Protein']}'),
              Text('Fat: ${foodItem.nutritionalValues['Fat']}'),
              Text(
                  'Carbohydrates: ${foodItem.nutritionalValues['Carbohydrates']}'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStockIndicator(String stockStatus) {
    Color color;
    IconData icon;

    switch (stockStatus) {
      case 'In Stock':
        color = Colors.green;
        icon = Icons.check_circle;
        break;
      case 'Low Stock':
        color = Colors.orange;
        icon = Icons.warning;
        break;
      case 'Out of Stock':
        color = Colors.red;
        icon = Icons.cancel;
        break;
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
}
