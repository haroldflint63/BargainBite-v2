import 'package:flutter/material.dart';
import 'submit_change_page.dart'; // Import the SubmitChangePage

class SearchPage extends StatefulWidget {
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showNutritionalInfo =
      false; // State variable to track nutritional info visibility

  // TODO: Replace with actual API/database call
  // This will be replaced with a call to fetch data from the backend
  List<FoodItem> _getFoodItems() {
    // Hardcoded data that will eventually come from the database
    return [
      FoodItem(
        name: 'French Fries',
        imageUrl: 'assets/images/fries.jpg',
        markets: ['Arbor Grill', 'Pollo Loco'],
        prices: {'Arbor Grill': 2.99, 'Pollo Loco': 3.49},
        stockStatus: {'Arbor Grill': 'In Stock', 'Pollo Loco': 'Low Stock'},
        nutritionalValues: {
          'Calories': '365',
          'Protein': '3g',
          'Fat': '17g',
          'Carbohydrates': '63g',
        },
      ),
      FoodItem(
        name: 'Fresh Bread',
        imageUrl: 'assets/images/bread.jpg',
        markets: ['Freudian Sip 1', 'Arbor Grill', 'Sierra Marketplace'],
        prices: {
          'Freudian Sip 1': 4.99,
          'Arbor Grill': 5.49,
          'Sierra Marketplace': 4.79
        },
        stockStatus: {
          'Freudian Sip 1': 'In Stock',
          'Arbor Grill': 'In Stock',
          'Sierra Marketplace': 'Out of Stock'
        },
        nutritionalValues: {
          'Calories': '80',
          'Protein': '3g',
          'Fat': '1g',
          'Carbohydrates': '15g',
        },
      ),
      FoodItem(
        name: 'Organic Milk',
        imageUrl: 'assets/images/milk.jpg',
        markets: ['Pollo Loco', 'Sierra Marketplace'],
        prices: {'Pollo Loco': 3.99, 'Sierra Marketplace': 3.89},
        stockStatus: {
          'Pollo Loco': 'In Stock',
          'Sierra Marketplace': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '150',
          'Protein': '8g',
          'Fat': '8g',
          'Carbohydrates': '12g',
        },
      ),
      FoodItem(
        name: 'Pizza',
        imageUrl: 'assets/images/pizza.jpg',
        markets: ['Arbor Grill', 'Juice It Up!'],
        prices: {'Arbor Grill': 7.99, 'Juice It Up!': 6.99},
        stockStatus: {'Arbor Grill': 'In Stock', 'Juice It Up!': 'Low Stock'},
        nutritionalValues: {
          'Calories': '285',
          'Protein': '12g',
          'Fat': '10g',
          'Carbohydrates': '36g',
        },
      ),
      FoodItem(
        name: 'Fresh Tomatoes',
        imageUrl: 'assets/images/tomato.jpg',
        markets: ['Arbor Grill', 'Pollo Loco', 'Juice It Up!'],
        prices: {'Arbor Grill': 2.49, 'Pollo Loco': 2.99, 'Juice It Up!': 1.99},
        stockStatus: {
          'Arbor Grill': 'In Stock',
          'Pollo Loco': 'In Stock',
          'Juice It Up!': 'In Stock'
        },
        nutritionalValues: {
          'Calories': '22',
          'Protein': '1g',
          'Fat': '0g',
          'Carbohydrates': '5g',
        },
      ),
    ];
  }

  // Method to filter food items based on search query
  List<FoodItem> _getFilteredFoodItems() {
    final List<FoodItem> allItems = _getFoodItems();
    if (_searchQuery.isEmpty) {
      return allItems;
    }

    return allItems
        .where((item) =>
            item.name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final List<FoodItem> filteredItems = _getFilteredFoodItems();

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
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value;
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

class FoodItemCard extends StatelessWidget {
  final FoodItem foodItem;
  final bool showNutritionalInfo;
  final VoidCallback onToggleNutritionalInfo;

  const FoodItemCard({
    super.key,
    required this.foodItem,
    required this.showNutritionalInfo,
    required this.onToggleNutritionalInfo,
  });

  @override
  Widget build(BuildContext context) {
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
                        'From \$${_getLowestPrice(foodItem.prices)}',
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
              child: TextButton(
                onPressed: onToggleNutritionalInfo,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('View Details'),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SubmitChangePage(
                              foodItemName: foodItem.name,
                              currentPrice: _getLowestPrice(foodItem.prices),
                              locations: foodItem
                                  .markets, // Pass the markets as locations
                            ),
                          ),
                        );
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: Colors
                            .lightBlue, // Set the button color to light blue
                      ),
                      child: const Text('Submit Change'),
                    ),
                  ],
                ),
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

  double _getLowestPrice(Map<String, double> prices) {
    if (prices.isEmpty) return 0.0;
    return prices.values
        .reduce((value, element) => value < element ? value : element);
  }
}

// Model class for food items
class FoodItem {
  final String name;
  final String imageUrl;
  final List<String> markets;
  final Map<String, double> prices; // Market name -> price
  final Map<String, String> stockStatus; // Market name -> stock status
  final Map<String, String>
      nutritionalValues; // New property for nutritional values

  FoodItem({
    required this.name,
    required this.imageUrl,
    required this.markets,
    required this.prices,
    required this.stockStatus,
    required this.nutritionalValues, // Initialize nutritional values
  });

  // TODO: Add methods to fetch data from the backend
  // This would include converting JSON responses to FoodItem objects
}
