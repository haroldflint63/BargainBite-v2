import 'package:flutter/material.dart';
import 'main.dart'; // Import MyHomePage

import 'dart:io';
import 'package:flutter/services.dart'; // Import for input formatting

class SubmitChangePage extends StatefulWidget {
  final String foodItemName;
  final double currentPrice;
  final List<String> locations; // Add locations parameter

  const SubmitChangePage({
    Key? key,
    required this.foodItemName,
    required this.currentPrice,
    required this.locations, // Include locations in constructor
  }) : super(key: key);

  @override
  _SubmitChangePageState createState() => _SubmitChangePageState();
}

class _SubmitChangePageState extends State<SubmitChangePage> {
  final TextEditingController _priceController = TextEditingController();
  String? _selectedLocation;
  late final List<String> _locations; // Use the passed locations

  final TextEditingController _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _locations = widget.locations; // Initialize locations from widget
    _selectedLocation =
        _locations.isNotEmpty ? _locations[0] : null; // Set default location
  }

  void _submitChange() {
    Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => MyHomePage()),
        (route) => false); // Navigate to homepage after submission

    final newPrice = _priceController.text;
    final location =
        _selectedLocation ?? 'Not specified'; // Use selected location
    final comment = _commentController.text;

    // Create the submission text
    final submissionText = 'Food Item: ${widget.foodItemName}\n'
        'New Price: $newPrice\n'
        'Location: $location\n'
        'Comment: $comment\n'
        '-------------------------\n';

    // Input validation
    if (newPrice.isEmpty || _selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter a price and select a location.')),
      );
      return;
    }

    // Log submission details
    print('Submission Details:');
    print('Food Item: ${widget.foodItemName}');
    print('New Price: $newPrice');
    print('Location: $location');
    print('Comment: $comment');

    // Save to a text file
    final file = File('submissions.txt');
    file.writeAsStringSync(submissionText, mode: FileMode.append);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Submit Change'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _priceController,
              decoration: const InputDecoration(
                labelText: 'New Price',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
              ],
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
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _commentController,
              decoration: const InputDecoration(
                labelText: 'Comment (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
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
    );
  }

  @override
  void dispose() {
    _priceController.dispose();
    _commentController.dispose();
    super.dispose();
  }
}
