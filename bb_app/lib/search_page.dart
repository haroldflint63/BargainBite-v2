import 'package:flutter/material.dart';
import 'map_page.dart'; // Import the MapPage

class SearchPage extends StatefulWidget {
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // TODO: Replace with actual API/database call
  // This will be replaced with a call to fetch data from the backend
  List<FoodItem> _getFoodItems() {
    // Hardcoded data that will eventually come from the database
    return [
      FoodItem(
        name: 'Organic Apples',
        imageUrl: 'assets/images/apple.jpg',
        markets: ['Green Market', 'Fresh Foods'],
        prices: {'Green Market': 2.99, 'Fresh Foods': 3.49},
        stockStatus: {'Green Market': 'In Stock', 'Fresh Foods': 'Low Stock'},
      ),
      FoodItem(
        name: 'Fresh Bread',
        imageUrl: 'assets/images/bread.jpg',
        markets: ['Baker\'s Corner', 'Green Market', 'City Grocery'],
        prices: {
          'Baker\'s Corner': 4.99,
          'Green Market': 5.49,
          'City Grocery': 4.79
        },
        stockStatus: {
          'Baker\'s Corner': 'In Stock',
          'Green Market': 'In Stock',
          'City Grocery': 'Out of Stock'
        },
      ),
      FoodItem(
        name: 'Organic Milk',
        imageUrl: 'assets/images/milk.jpg',
        markets: ['Fresh Foods', 'City Grocery'],
        prices: {'Fresh Foods': 3.99, 'City Grocery': 3.89},
        stockStatus: {'Fresh Foods': 'In Stock', 'City Grocery': 'In Stock'},
      ),
      FoodItem(
        name: 'Local Honey',
        imageUrl: 'assets/images/honey.jpg',
        markets: ['Green Market', 'Farmer\'s Collective'],
        prices: {'Green Market': 7.99, 'Farmer\'s Collective': 6.99},
        stockStatus: {
          'Green Market': 'In Stock',
          'Farmer\'s Collective': 'Low Stock'
        },
      ),
      FoodItem(
        name: 'Fresh Tomatoes',
        imageUrl: 'assets/images/tomato.jpg',
        markets: ['Green Market', 'Fresh Foods', 'Farmer\'s Collective'],
        prices: {
          'Green Market': 2.49,
          'Fresh Foods': 2.99,
          'Farmer\'s Collective': 1.99
        },
        stockStatus: {
          'Green Market': 'In Stock',
          'Fresh Foods': 'In Stock',
          'Farmer\'s Collective': 'In Stock'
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
                title: Text('Search Page'),
                leading: IconButton(
                  icon: Icon(Icons.arrow_back),
                  onPressed: () {
                    Navigator.pop(context); // Navigate back to Home Page
                  },
                ),
                actions: [
                  IconButton(
                    icon: Icon(Icons.map), // Map icon
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) =>
                                MapPage()), // Navigate to Map Page
                      );
                    },
                  ),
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
                              label: const Text('Green Market'),
                              onSelected: (bool selected) {
                                // TODO: Implement filter by market
                              },
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              label: const Text('Fresh Foods'),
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
                                    foodItem: filteredItems[index]);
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

  const FoodItemCard({Key? key, required this.foodItem}) : super(key: key);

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
                onPressed: () {
                  // TODO: Implement view details functionality
                  // This will navigate to a detailed page for this food item
                },
                child: const Text('View Details'),
              ),
            ),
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

  FoodItem({
    required this.name,
    required this.imageUrl,
    required this.markets,
    required this.prices,
    required this.stockStatus,
  });

  // TODO: Add methods to fetch data from the backend
  // This would include converting JSON responses to FoodItem objects
}
