import 'package:flutter/material.dart';
import 'main.dart'; // Import MyHomePage

import 'package:flutter/services.dart'; // Import for input formatting
import 'package:provider/provider.dart';
import 'database/app_database_fooditem_crud.dart';
import 'database/app_database_foodstore_crud.dart';
import 'database/app_database_pricesubmission_crud.dart';
import 'models/model_foodItem.dart';
import 'models/model_pricesubmission.dart';
import 'models/model_foodstore.dart'; // Added missing import for FoodStore

class SubmitChangePage extends StatefulWidget {
  final String foodItemName;
  final double currentPrice;
  final List<String> locations; // Add locations parameter
  final AppDatabaseFoodItemCrud foodItemCrud; // Add foodItemCrud parameter
  final AppDatabaseFoodStoreCrud foodStoreCrud; // Add foodStoreCrud parameter
  final AppDatabasePriceSubmissionCrud
      priceSubmissionCrud; // Add priceSubmissionCrud parameter

  const SubmitChangePage({
    super.key,
    required this.foodItemName,
    required this.currentPrice,
    required this.locations, // Include locations in constructor
    required this.foodItemCrud, // Include foodItemCrud in constructor
    required this.foodStoreCrud, // Include foodStoreCrud in constructor
    required this.priceSubmissionCrud, // Include priceSubmissionCrud in constructor
  });

  @override
  _SubmitChangePageState createState() => _SubmitChangePageState();
}

class _SubmitChangePageState extends State<SubmitChangePage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _priceController = TextEditingController();
  String? _selectedLocation;
  late final List<String> _locations; // Use the passed locations
  bool _isLoading = false;

  final TextEditingController _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _locations = widget.locations; // Initialize locations from widget
    _selectedLocation =
        _locations.isNotEmpty ? _locations[0] : null; // Set default location
  }

  @override
  void dispose() {
    _priceController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<int?> _fetchFoodID() async {
    List<FoodItem> items =
        await widget.foodItemCrud.searchFoodItemsByName(widget.foodItemName);
    if (items.isNotEmpty) {
      return items.first.id;
    }
    return null;
  }

  Future<int?> _fetchLocationID() async {
    return await widget.foodStoreCrud
        .getFoodStoreIdByName(_selectedLocation ?? '');
  }

  void _submitChange() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final newPriceText = _priceController.text;
    final location =
        _selectedLocation ?? 'Not specified'; // Use selected location
    final comment = _commentController.text;

    // Input validation
    if (newPriceText.isEmpty || _selectedLocation == null) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a price and select a location.')),
      );
      return;
    }

    final newPrice = double.tryParse(newPriceText);
    if (newPrice == null) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid price.')),
      );
      return;
    }

    int? foodID = await _fetchFoodID();
    int? locationID = await _fetchLocationID();

    if (foodID == null || locationID == null) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Food item or location not found.')),
      );
      return;
    }

    final userID = Provider.of<MyAppState>(context, listen: false).userID;

    final priceSubmission = PriceSubmission(
      food: FoodItem(id: foodID, name: userID),
      store: FoodStore(id: locationID, name: _selectedLocation ?? ''),
      submittedPrice: newPrice,
      comment: comment,
      submittedAt: DateTime.now(),
      status: 'pending',
      submittedBy: userID,
    );

    try {
      await widget.priceSubmissionCrud.insertPriceSubmission(priceSubmission);
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Price submission successful!')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit price: $e')),
      );
      return;
    }

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const MyHomePage()),
        (route) => false); // Navigate to homepage after submission
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Submit Change'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _priceController,
                decoration: const InputDecoration(
                  labelText: 'New Price',
                  prefixText: '\$',
                  border: OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a price';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid price';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedLocation,
                decoration: const InputDecoration(
                  labelText: 'Location',
                  border: OutlineInputBorder(),
                ),
                items: _locations.map((String location) {
                  return DropdownMenuItem<String>(
                    value: location,
                    child: Text(location),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  setState(() {
                    _selectedLocation = newValue;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select a location';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _commentController,
                decoration: const InputDecoration(
                  labelText: 'Comment (optional)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              _isLoading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: _submitChange,
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            Colors.lightBlue, // Set the button color to light blue
                      ),
                      child: const Text('Submit'),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _priceController.dispose();
    _commentController.dispose();
    super.dispose();
  }
}
