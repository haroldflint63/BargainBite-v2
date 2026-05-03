import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:math' show cos, sqrt, asin;

// Note: Google Maps requires API key configuration
// For development without API key, we show a list view
const bool USE_GOOGLE_MAPS = false; // Set to true when API key is configured

// Store model with location data
class StoreLocation {
  final String id;
  final String name;
  final LatLng position;
  final String category;
  final List<String> foodItems;
  final Map<String, double> prices;
  final Map<String, String> dealTypes;
  final String hours;
  final double rating;
  final String phone;
  final bool hasDeals;

  const StoreLocation({
    required this.id,
    required this.name,
    required this.position,
    required this.category,
    required this.foodItems,
    required this.prices,
    required this.dealTypes,
    required this.hours,
    required this.rating,
    required this.phone,
    required this.hasDeals,
  });

  // Calculate distance from user location (in miles)
  double distanceFrom(LatLng userLocation) {
    const double earthRadiusMiles = 3959.0;
    double lat1 = userLocation.latitude * 0.017453292519943295; // Convert to radians
    double lat2 = position.latitude * 0.017453292519943295;
    double dLat = (position.latitude - userLocation.latitude) * 0.017453292519943295;
    double dLon = (position.longitude - userLocation.longitude) * 0.017453292519943295;
    
    double a = (dLat / 2).abs() * (dLat / 2).abs() +
        cos(lat1) * cos(lat2) * (dLon / 2).abs() * (dLon / 2).abs();
    double c = 2 * asin(sqrt(a));
    return earthRadiusMiles * c;
  }
}

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> with SingleTickerProviderStateMixin {
  GoogleMapController? _googleMapController;
  MapType _currentMapType = MapType.normal;
  final Set<Marker> _markers = {};
  bool _showLegend = true;
  bool _isMapLoading = true;
  late AnimationController _animationController;
  StoreLocation? _selectedStore;
  String _selectedCategory = 'All';
  LatLng? _userLocation;
  bool _showDealsOnly = false;

  // Store locations data with realistic CSUN area coordinates
  final List<StoreLocation> _stores = const [
    StoreLocation(
      id: 'arbor_grill',
      name: 'The Arbor Grill',
      position: LatLng(34.2371, -118.5302),
      category: 'Dining',
      foodItems: [
        'Classic Burger', 'Bacon Cheeseburger', 'Veggie Burger', 'Turkey Burger',
        'Crispy Fries', 'Sweet Potato Fries', 'Onion Rings', 'Garlic Fries',
        'Pepperoni Pizza', 'Margherita Pizza', 'BBQ Chicken Pizza', 'Veggie Pizza',
        'Caesar Salad', 'Greek Salad', 'Cobb Salad', 'Garden Salad',
        'Grilled Chicken Sandwich', 'Crispy Chicken Sandwich', 'Fish Sandwich',
        'Chicken Wings', 'Mozzarella Sticks', 'Loaded Nachos', 'Quesadilla',
        'Milkshake', 'Smoothie', 'Iced Tea', 'Lemonade', 'Craft Soda'
      ],
      prices: {
        'Classic Burger': 8.99, 'Bacon Cheeseburger': 10.99, 'Veggie Burger': 9.49, 'Turkey Burger': 9.99,
        'Crispy Fries': 3.99, 'Sweet Potato Fries': 4.99, 'Onion Rings': 4.49, 'Garlic Fries': 5.49,
        'Pepperoni Pizza': 6.99, 'Margherita Pizza': 7.49, 'BBQ Chicken Pizza': 8.99, 'Veggie Pizza': 7.99,
        'Caesar Salad': 7.99, 'Greek Salad': 8.49, 'Cobb Salad': 9.99, 'Garden Salad': 6.99,
        'Grilled Chicken Sandwich': 9.49, 'Crispy Chicken Sandwich': 8.99, 'Fish Sandwich': 9.99,
        'Chicken Wings': 10.99, 'Mozzarella Sticks': 6.49, 'Loaded Nachos': 8.99, 'Quesadilla': 7.49,
        'Milkshake': 4.99, 'Smoothie': 5.49, 'Iced Tea': 2.49, 'Lemonade': 2.99, 'Craft Soda': 3.49
      },
      dealTypes: {
        'Classic Burger': '25% OFF Student',
        'Pepperoni Pizza': '20% OFF Happy Hour',
        'Crispy Fries': 'BOGO 50%',
        'Chicken Wings': '30% OFF Tuesday',
      },
      hours: '7:00 AM - 8:00 PM',
      rating: 4.5,
      phone: '(818) 677-2345',
      hasDeals: true,
    ),
    StoreLocation(
      id: 'sierra_center',
      name: 'Sierra Center Mexican Kitchen',
      position: LatLng(34.2395, -118.5274),
      category: 'Dining',
      foodItems: [
        'Street Tacos', 'Fish Tacos', 'Carnitas Tacos', 'Al Pastor Tacos',
        'Carne Asada Burrito', 'Chicken Burrito', 'Veggie Burrito', 'California Burrito',
        'Cheese Quesadilla', 'Chicken Quesadilla', 'Steak Quesadilla', 'Shrimp Quesadilla',
        'Loaded Nachos', 'Nachos Supreme', 'Guacamole & Chips', 'Queso Fundido',
        'Churros', 'Tres Leches Cake', 'Flan', 'Sopapillas',
        'Horchata', 'Jamaica', 'Tamarindo', 'Mexican Coca-Cola',
        'Enchiladas', 'Tamales', 'Tostadas', 'Tortas', 'Pozole', 'Elote'
      ],
      prices: {
        'Street Tacos': 4.99, 'Fish Tacos': 5.99, 'Carnitas Tacos': 5.49, 'Al Pastor Tacos': 5.49,
        'Carne Asada Burrito': 10.99, 'Chicken Burrito': 8.99, 'Veggie Burrito': 7.99, 'California Burrito': 11.49,
        'Cheese Quesadilla': 6.99, 'Chicken Quesadilla': 8.99, 'Steak Quesadilla': 10.49, 'Shrimp Quesadilla': 11.99,
        'Loaded Nachos': 8.99, 'Nachos Supreme': 10.99, 'Guacamole & Chips': 5.99, 'Queso Fundido': 7.49,
        'Churros': 3.99, 'Tres Leches Cake': 4.99, 'Flan': 4.49, 'Sopapillas': 3.49,
        'Horchata': 3.49, 'Jamaica': 2.99, 'Tamarindo': 2.99, 'Mexican Coca-Cola': 2.49,
        'Enchiladas': 9.49, 'Tamales': 6.99, 'Tostadas': 4.99, 'Tortas': 7.99, 'Pozole': 8.99, 'Elote': 3.99
      },
      dealTypes: {
        'Street Tacos': '50% OFF Taco Tuesday',
        'Loaded Nachos': '30% OFF Happy Hour',
        'Churros': 'Buy 2 Get 1 Free',
        'Horchata': 'Free with Combo',
      },
      hours: '8:00 AM - 9:00 PM',
      rating: 4.7,
      phone: '(818) 677-3456',
      hasDeals: true,
    ),
    StoreLocation(
      id: 'freudian_sip',
      name: 'Freudian Sip Café',
      position: LatLng(34.2402, -118.5293),
      category: 'Café',
      foodItems: [
        'House Coffee', 'Cold Brew', 'Nitro Cold Brew', 'Pour Over',
        'Latte', 'Vanilla Latte', 'Caramel Latte', 'Mocha Latte',
        'Cappuccino', 'Flat White', 'Macchiato', 'Cortado',
        'Americano', 'Espresso', 'Double Espresso', 'Red Eye',
        'Matcha Latte', 'Chai Latte', 'London Fog', 'Golden Milk',
        'Blueberry Muffin', 'Chocolate Chip Muffin', 'Banana Nut Muffin',
        'Butter Croissant', 'Almond Croissant', 'Chocolate Croissant',
        'Avocado Toast', 'Bagel & Cream Cheese', 'Breakfast Sandwich',
        'Acai Bowl', 'Yogurt Parfait', 'Protein Smoothie', 'Green Smoothie'
      ],
      prices: {
        'House Coffee': 3.49, 'Cold Brew': 4.49, 'Nitro Cold Brew': 5.49, 'Pour Over': 4.99,
        'Latte': 4.99, 'Vanilla Latte': 5.49, 'Caramel Latte': 5.49, 'Mocha Latte': 5.99,
        'Cappuccino': 4.79, 'Flat White': 4.99, 'Macchiato': 3.99, 'Cortado': 3.99,
        'Americano': 3.99, 'Espresso': 2.99, 'Double Espresso': 4.49, 'Red Eye': 4.99,
        'Matcha Latte': 5.99, 'Chai Latte': 5.49, 'London Fog': 5.49, 'Golden Milk': 5.99,
        'Blueberry Muffin': 3.49, 'Chocolate Chip Muffin': 3.49, 'Banana Nut Muffin': 3.49,
        'Butter Croissant': 3.99, 'Almond Croissant': 4.99, 'Chocolate Croissant': 4.49,
        'Avocado Toast': 7.99, 'Bagel & Cream Cheese': 4.49, 'Breakfast Sandwich': 6.99,
        'Acai Bowl': 9.99, 'Yogurt Parfait': 6.49, 'Protein Smoothie': 7.49, 'Green Smoothie': 7.99
      },
      dealTypes: {
        'House Coffee': '20% OFF Before 9 AM',
        'Blueberry Muffin': 'Coffee Combo \$2 OFF',
        'Avocado Toast': '15% OFF Student',
        'Cold Brew': 'Happy Hour 3-6 PM',
      },
      hours: '6:00 AM - 7:00 PM',
      rating: 4.8,
      phone: '(818) 677-4567',
      hasDeals: true,
    ),
    StoreLocation(
      id: 'el_pollo_loco',
      name: 'El Pollo Loco',
      position: LatLng(34.2420, -118.5315),
      category: 'Store',
      foodItems: [
        '2 Piece Chicken', '3 Piece Chicken', '8 Piece Chicken', '12 Piece Chicken',
        'Chicken Bowl', 'Double Chicken Bowl', 'Veggie Bowl', 'Avocado Chicken Bowl',
        'Chicken Tacos', 'Crispy Chicken Tacos', 'Street Tacos', 'Taco al Carbon',
        'Chicken Burrito', 'BRC Burrito', 'Classic Burrito', 'Grande Burrito',
        'Chicken Quesadilla', 'Cheese Quesadilla', 'Loaded Quesadilla',
        'Pollo Salad', 'Chicken Tostada Salad',
        'Black Beans', 'Pinto Beans', 'Rice', 'Coleslaw', 'Corn',
        'Chips & Guac', 'Chips & Salsa', 'Churros', 'Flan',
        'Fountain Drink', 'Horchata', 'Jamaica', 'Lemonade'
      ],
      prices: {
        '2 Piece Chicken': 9.99, '3 Piece Chicken': 12.99, '8 Piece Chicken': 24.99, '12 Piece Chicken': 32.99,
        'Chicken Bowl': 8.49, 'Double Chicken Bowl': 10.99, 'Veggie Bowl': 7.49, 'Avocado Chicken Bowl': 9.99,
        'Chicken Tacos': 5.99, 'Crispy Chicken Tacos': 6.49, 'Street Tacos': 4.99, 'Taco al Carbon': 6.99,
        'Chicken Burrito': 7.99, 'BRC Burrito': 6.99, 'Classic Burrito': 7.49, 'Grande Burrito': 9.49,
        'Chicken Quesadilla': 6.49, 'Cheese Quesadilla': 4.99, 'Loaded Quesadilla': 7.99,
        'Pollo Salad': 8.99, 'Chicken Tostada Salad': 9.49,
        'Black Beans': 2.49, 'Pinto Beans': 2.49, 'Rice': 2.49, 'Coleslaw': 2.99, 'Corn': 1.99,
        'Chips & Guac': 4.49, 'Chips & Salsa': 2.49, 'Churros': 3.49, 'Flan': 3.99,
        'Fountain Drink': 2.49, 'Horchata': 3.49, 'Jamaica': 2.99, 'Lemonade': 2.99
      },
      dealTypes: {
        'Chicken Bowl': '25% OFF Family',
        '8 Piece Chicken': 'Family \$19.99',
        'Street Tacos': 'Tuesday 50% OFF',
      },
      hours: '10:00 AM - 10:00 PM',
      rating: 4.4,
      phone: '(818) 555-0101',
      hasDeals: true,
    ),
    StoreLocation(
      id: 'chipotle',
      name: 'Chipotle Mexican Grill',
      position: LatLng(34.2355, -118.5285),
      category: 'Store',
      foodItems: [
        'Chicken Burrito', 'Steak Burrito', 'Carnitas Burrito', 'Barbacoa Burrito', 'Sofritas Burrito', 'Veggie Burrito',
        'Chicken Bowl', 'Steak Bowl', 'Carnitas Bowl', 'Barbacoa Bowl', 'Sofritas Bowl', 'Veggie Bowl',
        'Chicken Tacos', 'Steak Tacos', 'Carnitas Tacos', 'Barbacoa Tacos',
        'Cheese Quesadilla', 'Chicken Quesadilla', 'Steak Quesadilla',
        'Chicken Salad', 'Steak Salad', 'Veggie Salad',
        'Guacamole', 'Queso', 'Chips', 'Chips & Guac', 'Chips & Queso', 'Chips & Salsa',
        'Kids Quesadilla', 'Kids Tacos', 'Agua Fresca', 'Fountain Drink'
      ],
      prices: {
        'Chicken Burrito': 9.99, 'Steak Burrito': 11.49, 'Carnitas Burrito': 10.49, 'Barbacoa Burrito': 11.49, 'Sofritas Burrito': 9.99, 'Veggie Burrito': 9.49,
        'Chicken Bowl': 9.99, 'Steak Bowl': 11.49, 'Carnitas Bowl': 10.49, 'Barbacoa Bowl': 11.49, 'Sofritas Bowl': 9.99, 'Veggie Bowl': 9.49,
        'Chicken Tacos': 8.99, 'Steak Tacos': 10.49, 'Carnitas Tacos': 9.49, 'Barbacoa Tacos': 10.49,
        'Cheese Quesadilla': 8.49, 'Chicken Quesadilla': 10.99, 'Steak Quesadilla': 12.49,
        'Chicken Salad': 9.99, 'Steak Salad': 11.49, 'Veggie Salad': 9.49,
        'Guacamole': 2.99, 'Queso': 2.49, 'Chips': 1.99, 'Chips & Guac': 4.49, 'Chips & Queso': 4.49, 'Chips & Salsa': 2.49,
        "Kids Quesadilla": 5.99, "Kids Tacos": 5.99, 'Agua Fresca': 3.49, 'Fountain Drink': 2.99
      },
      dealTypes: {
        'Chicken Bowl': '15% Student Discount',
        'Guacamole': 'Free on Bowls Today',
        'Chips & Guac': 'Combo Special \$3.99',
      },
      hours: '10:30 AM - 10:00 PM',
      rating: 4.5,
      phone: '(818) 555-0202',
      hasDeals: true,
    ),
    StoreLocation(
      id: 'five_guys',
      name: 'Five Guys Burgers & Fries',
      position: LatLng(34.2340, -118.5320),
      category: 'Store',
      foodItems: [
        'Hamburger', 'Cheeseburger', 'Bacon Burger', 'Bacon Cheeseburger',
        'Little Hamburger', 'Little Cheeseburger', 'Little Bacon Burger', 'Little Bacon Cheeseburger',
        'Veggie Sandwich', 'Grilled Cheese', 'BLT',
        'Hot Dog', 'Bacon Dog', 'Cheese Dog', 'Bacon Cheese Dog',
        'Regular Fries', 'Large Fries', 'Cajun Fries',
        'Vanilla Shake', 'Chocolate Shake', 'Strawberry Shake', 'Banana Shake',
        'Oreo Shake', 'Peanut Butter Shake', 'Salted Caramel Shake', 'Coffee Shake',
        'Fountain Drink', 'Bottled Water'
      ],
      prices: {
        'Hamburger': 10.99, 'Cheeseburger': 11.49, 'Bacon Burger': 12.49, 'Bacon Cheeseburger': 12.99,
        'Little Hamburger': 8.99, 'Little Cheeseburger': 9.49, 'Little Bacon Burger': 10.49, 'Little Bacon Cheeseburger': 10.99,
        'Veggie Sandwich': 6.99, 'Grilled Cheese': 5.99, 'BLT': 7.99,
        'Hot Dog': 6.99, 'Bacon Dog': 8.49, 'Cheese Dog': 7.49, 'Bacon Cheese Dog': 8.99,
        'Regular Fries': 4.99, 'Large Fries': 6.49, 'Cajun Fries': 5.49,
        'Vanilla Shake': 5.99, 'Chocolate Shake': 5.99, 'Strawberry Shake': 5.99, 'Banana Shake': 5.99,
        'Oreo Shake': 6.49, 'Peanut Butter Shake': 6.49, 'Salted Caramel Shake': 6.49, 'Coffee Shake': 6.49,
        'Fountain Drink': 2.99, 'Bottled Water': 1.99
      },
      dealTypes: {
        'Bacon Cheeseburger': 'Combo \$15.99',
        'Regular Fries': 'Free Peanuts',
        'Oreo Shake': 'Shake of Week',
      },
      hours: '11:00 AM - 10:00 PM',
      rating: 4.7,
      phone: '(818) 555-0303',
      hasDeals: true,
    ),
    StoreLocation(
      id: 'in_n_out',
      name: 'In-N-Out Burger',
      position: LatLng(34.2365, -118.5340),
      category: 'Store',
      foodItems: [
        'Hamburger', 'Cheeseburger', 'Double-Double', '3x3', '4x4',
        'Protein Style Burger', 'Animal Style Burger', 'Flying Dutchman',
        'Grilled Cheese', 'Veggie Burger',
        'Regular Fries', 'Animal Style Fries', 'Well-Done Fries', 'Light Fries',
        'Vanilla Shake', 'Chocolate Shake', 'Strawberry Shake', 'Neapolitan Shake',
        'Coke', 'Diet Coke', 'Sprite', 'Dr Pepper', 'Lemonade', 'Iced Tea', 'Coffee', 'Hot Cocoa'
      ],
      prices: {
        'Hamburger': 3.99, 'Cheeseburger': 4.49, 'Double-Double': 5.99, '3x3': 7.49, '4x4': 8.99,
        'Protein Style Burger': 4.99, 'Animal Style Burger': 6.49, 'Flying Dutchman': 3.99,
        'Grilled Cheese': 2.99, 'Veggie Burger': 3.99,
        'Regular Fries': 2.49, 'Animal Style Fries': 3.99, 'Well-Done Fries': 2.49, 'Light Fries': 2.49,
        'Vanilla Shake': 3.49, 'Chocolate Shake': 3.49, 'Strawberry Shake': 3.49, 'Neapolitan Shake': 3.49,
        'Coke': 1.99, 'Diet Coke': 1.99, 'Sprite': 1.99, 'Dr Pepper': 1.99, 'Lemonade': 1.99, 'Iced Tea': 1.99, 'Coffee': 1.49, 'Hot Cocoa': 1.99
      },
      dealTypes: {
        'Double-Double': '20% OFF Student',
        'Animal Style Fries': 'Combo Upgrade',
        '3x3': 'Meal Deal \$10.99',
      },
      hours: '10:30 AM - 1:00 AM',
      rating: 4.9,
      phone: '(818) 555-0404',
      hasDeals: true,
    ),
    StoreLocation(
      id: 'subway',
      name: 'Subway',
      position: LatLng(34.2410, -118.5260),
      category: 'Store',
      foodItems: [
        'Italian BMT 6"', 'Italian BMT Footlong', 'Turkey 6"', 'Turkey Footlong',
        'Ham 6"', 'Ham Footlong', 'Chicken Teriyaki 6"', 'Chicken Teriyaki Footlong',
        'Tuna 6"', 'Tuna Footlong', 'Veggie Delite 6"', 'Veggie Delite Footlong',
        'Steak & Cheese 6"', 'Steak & Cheese Footlong', 'Meatball 6"', 'Meatball Footlong',
        'BLT 6"', 'BLT Footlong', 'Rotisserie Chicken 6"', 'Rotisserie Chicken Footlong',
        'Turkey Salad', 'Chicken Salad', 'Veggie Salad',
        'Turkey Wrap', 'Chicken Wrap', 'Steak Wrap',
        'Chocolate Chip Cookie', 'Oatmeal Raisin Cookie', 'Sugar Cookie',
        'Chips', 'Fountain Drink', 'Bottled Water'
      ],
      prices: {
        'Italian BMT 6"': 6.99, 'Italian BMT Footlong': 9.99, 'Turkey 6"': 6.49, 'Turkey Footlong': 9.49,
        'Ham 6"': 6.49, 'Ham Footlong': 9.49, 'Chicken Teriyaki 6"': 7.49, 'Chicken Teriyaki Footlong': 10.99,
        'Tuna 6"': 6.99, 'Tuna Footlong': 9.99, 'Veggie Delite 6"': 5.49, 'Veggie Delite Footlong': 7.99,
        'Steak & Cheese 6"': 8.49, 'Steak & Cheese Footlong': 12.49, 'Meatball 6"': 6.49, 'Meatball Footlong': 9.49,
        'BLT 6"': 6.99, 'BLT Footlong': 9.99, 'Rotisserie Chicken 6"': 7.49, 'Rotisserie Chicken Footlong': 10.99,
        'Turkey Salad': 7.49, 'Chicken Salad': 7.99, 'Veggie Salad': 6.49,
        'Turkey Wrap': 8.49, 'Chicken Wrap': 8.99, 'Steak Wrap': 9.99,
        'Chocolate Chip Cookie': 1.99, 'Oatmeal Raisin Cookie': 1.99, 'Sugar Cookie': 1.99,
        'Chips': 1.49, 'Fountain Drink': 2.49, 'Bottled Water': 1.99
      },
      dealTypes: {
        'Italian BMT Footlong': 'Sub of the Day \$8.99',
        'Veggie Delite Footlong': '25% OFF Student',
        'Chocolate Chip Cookie': '3 for \$5',
        'Chicken Teriyaki Footlong': 'Meal Deal \$12.99',
      },
      hours: '7:00 AM - 11:00 PM',
      rating: 4.3,
      phone: '(818) 555-0505',
      hasDeals: true,
    ),
    StoreLocation(
      id: 'panera',
      name: 'Panera Bread',
      position: LatLng(34.2390, -118.5250),
      category: 'Market',
      foodItems: [
        'Broccoli Cheddar Soup', 'Chicken Noodle Soup', 'Tomato Soup', 'French Onion Soup', 'Autumn Squash Soup',
        'Turkey Sandwich', 'BLT Sandwich', 'Grilled Cheese', 'Tuna Sandwich', 'Mediterranean Veggie',
        'Caesar Salad', 'Greek Salad', 'Asian Sesame Salad', 'Green Goddess Salad', 'BBQ Chicken Salad',
        'Plain Bagel', 'Everything Bagel', 'Cinnamon Crunch Bagel', 'Asiago Bagel',
        'Croissant', 'Bear Claw', 'Cinnamon Roll', 'Scone', 'Muffin', 'Cookie',
        'Mac & Cheese', 'Flatbread Pizza', 'Chicken Teriyaki Bowl',
        'Coffee', 'Latte', 'Cappuccino', 'Iced Coffee', 'Lemonade', 'Green Tea'
      ],
      prices: {
        'Broccoli Cheddar Soup': 7.99, 'Chicken Noodle Soup': 7.49, 'Tomato Soup': 7.49, 'French Onion Soup': 8.49, 'Autumn Squash Soup': 7.99,
        'Turkey Sandwich': 9.99, 'BLT Sandwich': 9.49, 'Grilled Cheese': 7.99, 'Tuna Sandwich': 9.49, 'Mediterranean Veggie': 8.99,
        'Caesar Salad': 8.99, 'Greek Salad': 9.49, 'Asian Sesame Salad': 9.99, 'Green Goddess Salad': 10.49, 'BBQ Chicken Salad': 10.99,
        'Plain Bagel': 2.49, 'Everything Bagel': 2.49, 'Cinnamon Crunch Bagel': 2.99, 'Asiago Bagel': 2.99,
        'Croissant': 3.49, 'Bear Claw': 3.99, 'Cinnamon Roll': 4.49, 'Scone': 3.49, 'Muffin': 3.99, 'Cookie': 3.49,
        'Mac & Cheese': 7.99, 'Flatbread Pizza': 8.99, 'Chicken Teriyaki Bowl': 9.99,
        'Coffee': 2.99, 'Latte': 4.99, 'Cappuccino': 4.79, 'Iced Coffee': 3.49, 'Lemonade': 3.49, 'Green Tea': 2.99
      },
      dealTypes: {
        'Broccoli Cheddar Soup': 'You Pick Two \$11.99',
        'Plain Bagel': 'Baker\'s Dozen \$20',
        'Mac & Cheese': 'Family Size \$19.99',
        'Coffee': 'Free Refills',
      },
      hours: '6:00 AM - 9:00 PM',
      rating: 4.6,
      phone: '(818) 555-0606',
      hasDeals: true,
    ),
    StoreLocation(
      id: 'sweetgreen',
      name: 'Sweetgreen',
      position: LatLng(34.2375, -118.5265),
      category: 'Market',
      foodItems: [
        'Harvest Bowl', 'Kale Caesar', 'Guacamole Greens', 'Shroomami', 'Fish Taco',
        'Chicken Pesto Parm', 'Hot Honey Chicken', 'Crispy Rice Bowl', 'Miso Bowl',
        'Custom Salad', 'Custom Warm Bowl', 'Custom Plate',
        'Tomato Basil Soup', 'Chicken Tortilla Soup', 'Butternut Squash Soup',
        'Roasted Chicken', 'Blackened Chicken', 'Tofu', 'Shrimp', 'Salmon',
        'Avocado', 'Goat Cheese', 'Feta', 'Parmesan', 'Blue Cheese',
        'Bread Basket', 'Extra Dressing',
        'Green Juice', 'Lemonade', 'Iced Tea', 'Sparkling Water'
      ],
      prices: {
        'Harvest Bowl': 13.99, 'Kale Caesar': 12.99, 'Guacamole Greens': 13.49, 'Shroomami': 14.49, 'Fish Taco': 14.99,
        'Chicken Pesto Parm': 14.49, 'Hot Honey Chicken': 14.99, 'Crispy Rice Bowl': 13.99, 'Miso Bowl': 13.49,
        'Custom Salad': 12.99, 'Custom Warm Bowl': 13.99, 'Custom Plate': 14.99,
        'Tomato Basil Soup': 6.99, 'Chicken Tortilla Soup': 7.49, 'Butternut Squash Soup': 6.99,
        'Roasted Chicken': 3.99, 'Blackened Chicken': 3.99, 'Tofu': 2.99, 'Shrimp': 4.99, 'Salmon': 5.99,
        'Avocado': 2.49, 'Goat Cheese': 1.99, 'Feta': 1.49, 'Parmesan': 1.49, 'Blue Cheese': 1.99,
        'Bread Basket': 2.99, 'Extra Dressing': 0.99,
        'Green Juice': 6.99, 'Lemonade': 3.49, 'Iced Tea': 2.99, 'Sparkling Water': 2.49
      },
      dealTypes: {
        'Harvest Bowl': '20% Student',
        'Custom Salad': 'Build Own \$10.99',
        'Green Juice': 'Wednesday 15% OFF',
      },
      hours: '10:30 AM - 10:00 PM',
      rating: 4.7,
      phone: '(818) 555-0707',
      hasDeals: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _animationController.forward();
    _userLocation = const LatLng(34.2383, -118.5300); // Default CSUN center
    _initializeMarkers();
  }

  @override
  void dispose() {
    _googleMapController?.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _initializeMarkers() {
    _updateMarkers();
  }

  void _updateMarkers() {
    _markers.clear();
    
    List<StoreLocation> filteredStores = _stores;
    
    // Apply category filter
    if (_selectedCategory != 'All') {
      filteredStores = filteredStores.where((store) => store.category == _selectedCategory).toList();
    }
    
    // Apply deals filter
    if (_showDealsOnly) {
      filteredStores = filteredStores.where((store) => store.hasDeals).toList();
    }
    
    for (var store in filteredStores) {
      _markers.add(
        Marker(
          markerId: MarkerId(store.id),
          position: store.position,
          onTap: () {
            setState(() {
              _selectedStore = store;
            });
            _googleMapController?.animateCamera(
              CameraUpdate.newCameraPosition(
                CameraPosition(
                  target: store.position,
                  zoom: 17,
                ),
              ),
            );
          },
          icon: BitmapDescriptor.defaultMarkerWithHue(
            _getMarkerColor(store.category, store.hasDeals),
          ),
        ),
      );
    }
    setState(() {});
  }

  double _getMarkerColor(String category, bool hasDeals) {
    if (hasDeals) {
      return BitmapDescriptor.hueRed; // Red for stores with deals
    }
    switch (category) {
      case 'Store':
        return BitmapDescriptor.hueOrange;
      case 'Dining':
        return BitmapDescriptor.hueBlue;
      case 'Market':
        return BitmapDescriptor.hueGreen;
      case 'Café':
        return BitmapDescriptor.hueViolet;
      default:
        return BitmapDescriptor.hueRed;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF6366F1), // Indigo-500
                Color(0xFF8B5CF6), // Violet-500
                Color(0xFFEC4899), // Pink-500
              ],
            ),
          ),
        ),
        foregroundColor: Colors.white,
        title: const Row(
          children: [
            Icon(Icons.map_rounded, color: Colors.white, size: 24),
            SizedBox(width: 8),
            Text(
              'Food Stores Map',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              _showDealsOnly ? Icons.local_fire_department : Icons.local_fire_department_outlined,
              color: _showDealsOnly ? Colors.orange : Colors.white,
            ),
            onPressed: () {
              setState(() {
                _showDealsOnly = !_showDealsOnly;
                _updateMarkers();
              });
            },
            tooltip: 'Show Deals Only',
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF8FAFC), // Slate-50
              Color(0xFFE0E7FF), // Indigo-100
            ],
          ),
        ),
        child: USE_GOOGLE_MAPS ? _buildGoogleMapsView() : _buildStoreListView(),
      ),
    );
  }

  Widget _buildGoogleMapsView() {
    return Stack(
          children: [
            GoogleMap(
              initialCameraPosition: const CameraPosition(
                target: LatLng(34.2383, -118.53),
                zoom: 15,
              ),
              markers: _markers,
              mapType: _currentMapType,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              compassEnabled: true,
              mapToolbarEnabled: false,
              onMapCreated: (controller) {
                _googleMapController = controller;
                Future.delayed(const Duration(milliseconds: 500), () {
                  if (mounted) {
                    setState(() {
                      _isMapLoading = false;
                    });
                  }
                });
              },
            ),
            if (_isMapLoading)
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFF8FAFC),
                      Color(0xFFDDD6FE),
                    ],
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF6366F1),
                              Color(0xFF8B5CF6),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF6366F1).withAlpha(102),
                              blurRadius: 20,
                              spreadRadius: 5,
                            ),
                          ],
                        ),
                        child: const CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 3,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Loading map...',
                        style: TextStyle(
                          color: Color(0xFF4C1D95),
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            
            // Category filter chips at top
            Positioned(
              top: 16,
              left: 16,
              right: 80,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip('All', Colors.purple),
                    const SizedBox(width: 8),
                    _buildFilterChip('Store', Colors.orange),
                    const SizedBox(width: 8),
                    _buildFilterChip('Dining', Colors.blue),
                    const SizedBox(width: 8),
                    _buildFilterChip('Market', Colors.green),
                    const SizedBox(width: 8),
                    _buildFilterChip('Café', Colors.purple),
                  ],
                ),
              ),
            ),
            
            // Map controls
            Positioned(
              top: 70,
              right: 16,
              child: Column(
                children: [
                  _buildMapTypeButton(),
                  const SizedBox(height: 12),
                  _buildRecenterButton(),
                  const SizedBox(height: 12),
                  _buildZoomControls(),
                ],
              ),
            ),
            
            // Store detail card
            if (_selectedStore != null)
              Positioned(
                bottom: 20,
                left: 16,
                right: 16,
                child: _buildStoreDetailCard(_selectedStore!),
              ),
            
            // Legend card
            if (_selectedStore == null)
              Positioned(
                bottom: 20,
                left: 20,
                right: 20,
                child: AnimatedOpacity(
                  opacity: _showLegend ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeInOut,
                  child: AnimatedSlide(
                    offset: _showLegend ? Offset.zero : const Offset(0, 0.3),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOutCubic,
                    child: _buildLegendCard(),
                  ),
                ),
              ),
          ],
    );
  }

  Widget _buildStoreListView() {
    List<StoreLocation> filteredStores = _stores;
    
    // Apply category filter
    if (_selectedCategory != 'All') {
      filteredStores = filteredStores.where((store) => store.category == _selectedCategory).toList();
    }
    
    // Apply deals filter
    if (_showDealsOnly) {
      filteredStores = filteredStores.where((store) => store.hasDeals).toList();
    }

    return Column(
      children: [
        // Filter chips
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: Colors.white.withValues(alpha: 0.9),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFilterChip('All', const Color(0xFFD22630)),
                const SizedBox(width: 8),
                _buildFilterChip('Store', Colors.orange),
                const SizedBox(width: 8),
                _buildFilterChip('Dining', Colors.blue),
                const SizedBox(width: 8),
                _buildFilterChip('Market', Colors.green),
                const SizedBox(width: 8),
                _buildFilterChip('Café', const Color(0xFFD22630)),
              ],
            ),
          ),
        ),
        // Info banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFFD22630).withValues(alpha: 0.1),
                Colors.black.withValues(alpha: 0.05),
              ],
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: Color(0xFFD22630)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Showing ${filteredStores.length} store${filteredStores.length != 1 ? 's' : ''} near CSUN',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Store list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filteredStores.length,
            itemBuilder: (context, index) {
              final store = filteredStores[index];
              final distance = _userLocation != null ? store.distanceFrom(_userLocation!) : 0.0;
              
              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _selectedStore = store;
                    });
                    _showStoreDetails(store);
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white,
                          const Color(0xFFD22630).withValues(alpha: 0.05),
                        ],
                      ),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFD22630),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.store,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    store.name,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFD22630).withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          store.category,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFFD22630),
                                          ),
                                        ),
                                      ),
                                      if (store.hasDeals) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.orange.withValues(alpha: 0.2),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Row(
                                            children: [
                                              Icon(Icons.local_fire_department, size: 12, color: Colors.orange),
                                              SizedBox(width: 4),
                                              Text(
                                                'DEALS',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.orange,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.star, color: Colors.amber, size: 16),
                                    const SizedBox(width: 4),
                                    Text(
                                      store.rating.toString(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${distance.toStringAsFixed(1)} mi',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const Divider(height: 24),
                        Row(
                          children: [
                            const Icon(Icons.access_time, size: 16, color: Color(0xFFD22630)),
                            const SizedBox(width: 6),
                            Text(
                              store.hours,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[700],
                              ),
                            ),
                            const Spacer(),
                            const Icon(Icons.phone, size: 16, color: Color(0xFFD22630)),
                            const SizedBox(width: 6),
                            Text(
                              store.phone,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[700],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: store.foodItems.take(3).map((item) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                item,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showStoreDetails(StoreLocation store) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFD22630), Colors.black],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.store,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.star, color: Colors.amber, size: 18),
                            const SizedBox(width: 4),
                            Text(
                              '${store.rating} • \${store.category}',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildInfoRow(Icons.access_time, 'Hours', store.hours),
              const SizedBox(height: 12),
              _buildInfoRow(Icons.phone, 'Phone', store.phone),
              const SizedBox(height: 24),
              const Text(
                'Menu Items',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ...store.foodItems.map((item) {
                final price = store.prices[item];
                final hasDeal = store.dealTypes.containsKey(item);
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white,
                        const Color(0xFFD22630).withValues(alpha: 0.05),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (hasDeal) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.local_fire_department, size: 12, color: Colors.orange),
                                    const SizedBox(width: 4),
                                    Text(
                                      store.dealTypes[item]!,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.orange,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Text(
                        '\$${price!.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFD22630),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: const Color(0xFFD22630)),
        const SizedBox(width: 12),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[700],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String category, Color color) {
    final isSelected = _selectedCategory == category;
    return Material(
      elevation: isSelected ? 8 : 4,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedCategory = category;
            _updateMarkers();
          });
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: isSelected
                ? LinearGradient(
                    colors: [color, color.withValues(alpha: 0.7)],
                  )
                : const LinearGradient(
                    colors: [Colors.white, Color(0xFFF3F4F6)],
                  ),
            border: Border.all(
              color: isSelected ? color : color.withValues(alpha: 0.3),
              width: 2,
            ),
          ),
          child: Text(
            category,
            style: TextStyle(
              color: isSelected ? Colors.white : color,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStoreDetailCard(StoreLocation store) {
    final distance = _userLocation != null ? store.distanceFrom(_userLocation!) : 0.0;
    
    return Card(
      elevation: 16,
      shadowColor: const Color(0xFF6366F1).withAlpha(102),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFFAF5FF),
              Color(0xFFF5F3FF),
            ],
          ),
          border: Border.all(
            color: const Color(0xFF8B5CF6).withAlpha(76),
            width: 2,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF6366F1).withValues(alpha: 0.1),
                    const Color(0xFF8B5CF6).withValues(alpha: 0.1),
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(22),
                  topRight: Radius.circular(22),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6366F1).withAlpha(76),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Icon(
                      _getCategoryIcon(store.category),
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                store.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                  color: Color(0xFF4C1D95),
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                            if (store.hasDeals) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFFEF4444), Color(0xFFF97316)],
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.local_fire_department, color: Colors.white, size: 14),
                                    SizedBox(width: 4),
                                    Text(
                                      'DEALS',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: _getCategoryColor(store.category).withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                store.category,
                                style: TextStyle(
                                  color: _getCategoryColor(store.category),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Icon(Icons.star, color: Colors.amber, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              store.rating.toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF6B7280),
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Icon(Icons.location_on, color: Color(0xFF6366F1), size: 16),
                            const SizedBox(width: 4),
                            Text(
                              '${distance.toStringAsFixed(1)} mi',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF6B7280),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        _selectedStore = null;
                      });
                    },
                    icon: const Icon(Icons.close_rounded),
                    color: const Color(0xFF6B7280),
                  ),
                ],
              ),
            ),
            
            // Content
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info row
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(Icons.access_time, size: 16, color: Color(0xFF6366F1)),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                store.hours,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF6B7280),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Row(
                          children: [
                            const Icon(Icons.phone, size: 16, color: Color(0xFF8B5CF6)),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                store.phone,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF6B7280),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Menu items
                  const Text(
                    'Popular Items',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color(0xFF4C1D95),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 90,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: store.foodItems.length,
                      itemBuilder: (context, index) {
                        final item = store.foodItems[index];
                        final price = store.prices[item] ?? 0.0;
                        final hasDeal = store.dealTypes.containsKey(item);
                        
                        return Container(
                          width: 110,
                          margin: const EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: hasDeal
                                  ? [const Color(0xFFFEF2F2), const Color(0xFFFEE2E2)]
                                  : [const Color(0xFFF8FAFC), const Color(0xFFF1F5F9)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: hasDeal
                                  ? const Color(0xFFEF4444).withValues(alpha: 0.3)
                                  : const Color(0xFF6366F1).withValues(alpha: 0.2),
                              width: 1.5,
                            ),
                          ),
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      item,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                        color: Color(0xFF1F2937),
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (hasDeal)
                                    const Icon(
                                      Icons.local_fire_department,
                                      color: Color(0xFFEF4444),
                                      size: 16,
                                    ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '\$${price.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                      color: Color(0xFF6366F1),
                                    ),
                                  ),
                                  if (hasDeal)
                                    Text(
                                      store.dealTypes[item]!,
                                      style: const TextStyle(
                                        fontSize: 9,
                                        color: Color(0xFFEF4444),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            // Open directions
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Opening directions to \${store.name}...'),
                                backgroundColor: const Color(0xFF6366F1),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.directions),
                          label: const Text('Directions'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6366F1),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            // Call store
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Calling \${store.name}...'),
                                backgroundColor: const Color(0xFF8B5CF6),
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.phone),
                          label: const Text('Call'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF8B5CF6),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 4,
                          ),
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

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Store':
        return Icons.store_rounded;
      case 'Dining':
        return Icons.restaurant_rounded;
      case 'Market':
        return Icons.shopping_basket_rounded;
      case 'Café':
        return Icons.local_cafe_rounded;
      default:
        return Icons.location_on_rounded;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Store':
        return Colors.orange;
      case 'Dining':
        return Colors.blue;
      case 'Market':
        return Colors.green;
      case 'Café':
        return Colors.purple;
      default:
        return Colors.red;
    }
  }

  Widget _buildMapTypeButton() {
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(16),
      shadowColor: const Color(0xFF6366F1).withAlpha(102),
      child: InkWell(
        onTap: () {
          setState(() {
            _currentMapType = _currentMapType == MapType.normal
                ? MapType.hybrid
                : MapType.normal;
          });
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFFFFFF),
                Color(0xFFF3F4F6),
              ],
            ),
            border: Border.all(
              color: const Color(0xFF6366F1).withAlpha(51),
              width: 1.5,
            ),
          ),
          child: Icon(
            _currentMapType == MapType.normal
                ? Icons.satellite_alt_rounded
                : Icons.map_rounded,
            color: const Color(0xFF6366F1),
            size: 26,
          ),
        ),
      ),
    );
  }

  Widget _buildRecenterButton() {
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(16),
      shadowColor: const Color(0xFF8B5CF6).withAlpha(102),
      child: InkWell(
        onTap: () {
          _googleMapController?.animateCamera(
            CameraUpdate.newCameraPosition(
              const CameraPosition(
                target: LatLng(34.2383, -118.53),
                zoom: 15,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFFFFFF),
                Color(0xFFF3F4F6),
              ],
            ),
            border: Border.all(
              color: const Color(0xFF8B5CF6).withAlpha(51),
              width: 1.5,
            ),
          ),
          child: const Icon(
            Icons.my_location_rounded,
            color: Color(0xFF8B5CF6),
            size: 26,
          ),
        ),
      ),
    );
  }

  Widget _buildZoomControls() {
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(16),
      shadowColor: const Color(0xFFEC4899).withAlpha(102),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFF3F4F6),
            ],
          ),
          border: Border.all(
            color: const Color(0xFFEC4899).withAlpha(51),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            InkWell(
              onTap: () {
                _googleMapController?.animateCamera(CameraUpdate.zoomIn());
              },
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
              child: Container(
                padding: const EdgeInsets.all(12),
                child: const Icon(
                  Icons.add_rounded,
                  color: Color(0xFFEC4899),
                  size: 26,
                ),
              ),
            ),
            Container(
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    const Color(0xFFEC4899).withAlpha(51),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            InkWell(
              onTap: () {
                _googleMapController?.animateCamera(CameraUpdate.zoomOut());
              },
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(16)),
              child: Container(
                padding: const EdgeInsets.all(12),
                child: const Icon(
                  Icons.remove_rounded,
                  color: Color(0xFFEC4899),
                  size: 26,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendCard() {
    return Card(
      elevation: 12,
      shadowColor: const Color(0xFF6366F1).withAlpha(76),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFFFFF),
              Color(0xFFFAF5FF),
              Color(0xFFF5F3FF),
            ],
          ),
          border: Border.all(
            color: const Color(0xFF8B5CF6).withAlpha(76),
            width: 2,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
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
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6366F1).withAlpha(76),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.info_outline_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Location Guide',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Color(0xFF4C1D95),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '\${_markers.length} stores',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildLegendItem(Colors.red, 'Deals'),
                  _buildLegendItem(Colors.orange, 'Store'),
                  _buildLegendItem(Colors.blue, 'Dining'),
                  _buildLegendItem(Colors.green, 'Market'),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Tap any marker to see store details and prices',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF9CA3AF),
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withAlpha(102),
                blurRadius: 4,
                spreadRadius: 1,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF6B7280),
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }
}
