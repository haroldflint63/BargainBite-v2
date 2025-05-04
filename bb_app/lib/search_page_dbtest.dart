import 'package:flutter/material.dart';
import 'backend_service.dart';

class SearchPage extends StatefulWidget {
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showNutritionalInfo = false;

  List<FoodItem> _foodItems = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchFoodItems();
  }

  Future<void> _fetchFoodItems() async {
    try {
      final items = await BackendService().fetchItems();
      setState(() {
        _foodItems = items;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  List<FoodItem> _getFilteredFoodItems() {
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
    final filteredItems = _getFilteredFoodItems();

    return Scaffold(
      backgroundColor: Colors.lightBlue[100],
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('What Would you like to eat?'),
      ),
      body: Column(
        children: [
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
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? Center(child: Text('Error: $_errorMessage'))
                    : filteredItems.isEmpty
                        ? const Center(child: Text('No food items found'))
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
    );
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
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(8),
                  ),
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
                        'Available at \${foodItem.markets.length} markets',
                        style: TextStyle(
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'From \$\${_getLowestPrice(foodItem.prices)}',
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
                        '\$\${foodItem.prices[market]?.toStringAsFixed(2) ?? "N/A"}',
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

class FoodItem {
  final String name;
  final String imageUrl;
  final List<String> markets;
  final Map<String, double> prices;
  final Map<String, String> stockStatus;
  final Map<String, String> nutritionalValues;

  FoodItem({
    required this.name,
    required this.imageUrl,
    required this.markets,
    required this.prices,
    required this.stockStatus,
    required this.nutritionalValues,
  });

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    return FoodItem(
      name: json['name'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      markets: List<String>.from(json['markets'] ?? []),
      prices: Map<String, double>.from((json['prices'] ?? {})
          .map((k, v) => MapEntry(k, (v as num).toDouble()))),
      stockStatus: Map<String, String>.from(json['stockStatus'] ?? {}),
      nutritionalValues:
          Map<String, String>.from(json['nutritionalValues'] ?? {}),
    );
  }
}
