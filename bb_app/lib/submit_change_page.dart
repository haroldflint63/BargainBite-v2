import 'package:flutter/material.dart';
import 'main.dart'; // Import MyHomePage

import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart'; // Import for input formatting
import 'package:http/http.dart' as http;
import 'package:shimmer/shimmer.dart'; // For loading animations
import 'database/app_database_fooditem_crud.dart';
import 'database/app_database_foodstore_crud.dart';
import 'database/app_database_pricesubmission_crud.dart';
import 'models/model_food_item.dart';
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
  State<SubmitChangePage> createState() => SubmitChangePageState();
}

class SubmitChangePageState extends State<SubmitChangePage>
    with SingleTickerProviderStateMixin {
  static const String _hfToken = String.fromEnvironment('HF_TOKEN');
  static final Uri _hfModelEndpoint = Uri.parse(
      'https://api-inference.huggingface.co/models/google/flan-t5-small');

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _priceController = TextEditingController();
  String? _selectedLocation;
  late final List<String> _locations; // Use the passed locations
  bool _isLoading = false;

  bool _isAiPolishing = false;
  String? _priceSanityWarning;

  final TextEditingController _commentController = TextEditingController();

  // Animation controllers
  late AnimationController _animationController;
  bool _showForm = false;

  @override
  void initState() {
    super.initState();
    _locations = widget.locations; // Initialize locations from widget
    _selectedLocation =
        _locations.isNotEmpty ? _locations[0] : null; // Set default location

    _priceController.addListener(_updatePriceSanityWarning);

    // Initialize animations
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    // Start animations
    _animationController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        setState(() {
          _showForm = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _priceController.removeListener(_updatePriceSanityWarning);
    _animationController.dispose();
    _priceController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  void _updatePriceSanityWarning() {
    final text = _priceController.text.trim();
    final parsed = double.tryParse(text);
    String? warning;

    if (parsed != null && parsed > 0 && widget.currentPrice > 0) {
      final relativeChange =
          ((parsed - widget.currentPrice) / widget.currentPrice).abs();
      if (relativeChange >= 0.5) {
        warning =
            'Large change from current price. Double-check before submitting.';
      }
    }

    if (!mounted) return;
    if (warning == _priceSanityWarning) return;
    setState(() {
      _priceSanityWarning = warning;
    });
  }

  Future<void> _polishCommentWithAi() async {
    final original = _commentController.text.trim();
    if (original.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Add a comment first, then tap AI polish.')),
      );
      return;
    }

    if (_hfToken.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'AI is disabled. Add a token with --dart-define=HF_TOKEN=... and restart.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _isAiPolishing = true;
    });

    try {
      final prompt =
          'Rewrite this price update comment to be concise, professional, and helpful. '
          'Keep it under 20 words.\n\nComment: "$original"';

      final response = await http.post(
        _hfModelEndpoint,
        headers: {
          'Authorization': 'Bearer $_hfToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'inputs': prompt,
          'parameters': {
            'max_new_tokens': 60,
            'temperature': 0.2,
          },
        }),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        String? rewritten;

        if (decoded is List && decoded.isNotEmpty && decoded.first is Map) {
          final first = decoded.first as Map;
          final generated = first['generated_text'];
          if (generated is String) {
            rewritten = generated.trim();
          }
        } else if (decoded is Map) {
          final error = decoded['error'];
          if (error is String && error.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('AI error: $error')),
            );
          }
        }

        if (rewritten != null && rewritten.isNotEmpty) {
          _commentController.text = rewritten;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Comment polished.')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('AI did not return text. Try again.')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('AI request failed (${response.statusCode}).')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('AI request failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isAiPolishing = false;
        });
      }
    }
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

  Future<void> _submitChange() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final newPriceText = _priceController.text.trim();
    final comment = _commentController.text.trim();

    if (newPriceText.isEmpty || _selectedLocation == null) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please enter a price and select a location.')),
      );
      return;
    }

    final submittedPrice = double.tryParse(newPriceText);
    if (submittedPrice == null) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid price.')),
      );
      return;
    }

    final foodId = await _fetchFoodID();
    final storeId = await _fetchLocationID();
    if (!mounted) return;

    if (foodId == null || storeId == null) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Could not resolve food/store IDs. Please try again.')),
      );
      return;
    }

    const submittedBy = 'anonymous';
    final priceSubmission = PriceSubmission(
      id: null,
      food: FoodItem(id: foodId, name: widget.foodItemName),
      store: FoodStore(id: storeId, name: _selectedLocation!),
      submittedPrice: submittedPrice,
      comment: comment.isEmpty ? null : comment,
      submittedAt: DateTime.now(),
      status: 'pending',
      reviewedBy: null,
      reviewedAt: null,
      reviewComment: null,
      submittedBy: submittedBy,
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
    unawaited(Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const MyHomePage()),
      (route) => false,
    ));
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
            Icon(Icons.edit_note_rounded, color: Colors.white, size: 26),
            SizedBox(width: 8),
            Text(
              'Update Price',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 22,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  // Hero section with professional badge
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFFFFFFF),
                          Color(0xFFFAF5FF),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFF8B5CF6).withAlpha(51),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6366F1).withAlpha(76),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(18),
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
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        const Color(0xFF6366F1).withAlpha(102),
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.restaurant_menu_rounded,
                                color: Colors.white,
                                size: 34,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.foodItemName,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF2C3E50),
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 8),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              const Color(0xFF6366F1)
                                                  .withAlpha(26),
                                              const Color(0xFF8B5CF6)
                                                  .withAlpha(26),
                                            ],
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: const Color(0xFF6366F1)
                                                .withAlpha(102),
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Text(
                                          'Current: \$${widget.currentPrice.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF6366F1),
                                            letterSpacing: 0.3,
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
                        const SizedBox(height: 16),
                        // Trust indicator
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF8B5CF6).withAlpha(26),
                                const Color(0xFFEC4899).withAlpha(26),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: const Color(0xFF8B5CF6).withAlpha(51),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF8B5CF6),
                                      Color(0xFFEC4899),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.verified_user_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Text(
                                  'Your submission helps the community get accurate pricing',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[800],
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.2,
                                  ),
                                  overflow: TextOverflow.visible,
                                  softWrap: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  // Professional section header
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 5,
                          height: 28,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFF6366F1),
                                Color(0xFFEC4899),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(3),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF6366F1).withAlpha(102),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Text(
                          'New Price Information',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4C1D95),
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Form container with glassmorphism effect and animation
                  AnimatedOpacity(
                    opacity: _showForm ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeInOut,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                      transform: Matrix4.translationValues(
                        0,
                        _showForm ? 0 : 30,
                        0,
                      ),
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFFFFFFFF),
                            Color(0xFFFAF5FF),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: const Color(0xFF8B5CF6).withAlpha(51),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF6366F1).withAlpha(76),
                            blurRadius: 24,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Responsive row for price and quick actions
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _priceController,
                                  decoration: InputDecoration(
                                    labelText: 'New Price',
                                    labelStyle: const TextStyle(
                                      color: Color(0xFF2C3E50),
                                      fontWeight: FontWeight.w600,
                                    ),
                                    prefixIcon: Container(
                                      margin: const EdgeInsets.all(12),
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
                                            color: const Color(0xFF6366F1)
                                                .withAlpha(76),
                                            blurRadius: 6,
                                            spreadRadius: 1,
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                          Icons.attach_money_rounded,
                                          color: Colors.white,
                                          size: 22),
                                    ),
                                    hintText: '0.00',
                                    hintStyle:
                                        TextStyle(color: Colors.grey[400]),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide.none,
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: BorderSide(
                                          color: Colors.grey[200]!, width: 2),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                          color: Color(0xFF6366F1), width: 2.5),
                                    ),
                                    errorBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                          color: Colors.red, width: 2),
                                    ),
                                    filled: true,
                                    fillColor: Colors.grey[50],
                                  ),
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(
                                        RegExp(r'^\d*\.?\d*')),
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
                              ),
                              const SizedBox(width: 12),
                              // Quick price suggestion button with pulse animation
                              Flexible(
                                child: Tooltip(
                                  message: 'Quick adjust',
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween(begin: 1.0, end: 1.1),
                                    duration:
                                        const Duration(milliseconds: 1000),
                                    curve: Curves.easeInOut,
                                    builder: (context, scale, child) {
                                      return Transform.scale(
                                        scale: scale,
                                        child: child,
                                      );
                                    },
                                    onEnd: () {
                                      // Repeat animation
                                    },
                                    child: InkWell(
                                      onTap: () {
                                        // Could add quick price adjustment logic
                                        final current = widget.currentPrice;
                                        _priceController.text =
                                            (current + 0.50).toStringAsFixed(2);
                                      },
                                      borderRadius: BorderRadius.circular(12),
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        curve: Curves.easeInOut,
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFF8B5CF6),
                                              Color(0xFFEC4899),
                                            ],
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFF8B5CF6)
                                                  .withAlpha(102),
                                              blurRadius: 8,
                                              spreadRadius: 1,
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.trending_up,
                                          color: Colors.white,
                                          size: 26,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            switchInCurve: Curves.easeOut,
                            switchOutCurve: Curves.easeIn,
                            child: _priceSanityWarning == null
                                ? const SizedBox.shrink(
                                    key: ValueKey('no-warning'))
                                : Padding(
                                    key: const ValueKey('warning'),
                                    padding: const EdgeInsets.only(top: 12),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 10),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            const Color(0xFFEC4899)
                                                .withAlpha(26),
                                            const Color(0xFFF472B6)
                                                .withAlpha(26),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: const Color(0xFFEC4899)
                                              .withAlpha(102),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.info_outline_rounded,
                                            color: Color(0xFFEC4899),
                                            size: 20,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              _priceSanityWarning!,
                                              style: const TextStyle(
                                                color: Color(0xFF2C3E50),
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 20),
                          // Location dropdown with hover animation
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                            child: DropdownButtonFormField<String>(
                              value: _selectedLocation,
                              decoration: InputDecoration(
                                labelText: 'Location',
                                labelStyle: const TextStyle(
                                  color: Color(0xFF2C3E50),
                                  fontWeight: FontWeight.w600,
                                ),
                                prefixIcon: Container(
                                  margin: const EdgeInsets.all(12),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF8B5CF6),
                                        Color(0xFFEC4899),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF8B5CF6)
                                            .withAlpha(76),
                                        blurRadius: 6,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(Icons.location_on_rounded,
                                      color: Colors.white, size: 22),
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(
                                      color: Colors.grey[200]!, width: 2),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                      color: Color(0xFF8B5CF6), width: 2.5),
                                ),
                                filled: true,
                                fillColor: Colors.grey[50],
                              ),
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600),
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
                          ),
                          const SizedBox(height: 20),
                          // Animated comment field
                          AnimatedOpacity(
                            opacity: _showForm ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 800),
                            curve: Curves.easeIn,
                            child: TextFormField(
                              controller: _commentController,
                              decoration: InputDecoration(
                                labelText: 'Comment (optional)',
                                labelStyle: const TextStyle(
                                  color: Color(0xFF2C3E50),
                                  fontWeight: FontWeight.w600,
                                ),
                                prefixIcon: Container(
                                  margin: const EdgeInsets.all(12),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFFEC4899),
                                        Color(0xFFF472B6),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFEC4899)
                                            .withAlpha(76),
                                        blurRadius: 6,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(Icons.comment_rounded,
                                      color: Colors.white, size: 22),
                                ),
                                hintText: 'Add any additional notes...',
                                hintStyle: TextStyle(color: Colors.grey[400]),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(
                                      color: Colors.grey[200]!, width: 2),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                      color: Color(0xFFEC4899), width: 2.5),
                                ),
                                filled: true,
                                fillColor: Colors.grey[50],
                              ),
                              style: const TextStyle(fontSize: 15),
                              maxLines: 4,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed:
                                  _isAiPolishing ? null : _polishCommentWithAi,
                              icon: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 150),
                                child: _isAiPolishing
                                    ? const SizedBox(
                                        key: ValueKey('ai-loading'),
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Color(0xFF8B5CF6),
                                        ),
                                      )
                                    : const Icon(
                                        Icons.auto_fix_high_rounded,
                                        key: ValueKey('ai-icon'),
                                        color: Color(0xFF8B5CF6),
                                        size: 20,
                                      ),
                              ),
                              label: Text(
                                _isAiPolishing
                                    ? 'Polishing...'
                                    : 'AI polish comment',
                                style: const TextStyle(
                                  color: Color(0xFF8B5CF6),
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Professional submit button with enhanced design and animations
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: _isLoading
                        ? Center(
                            key: const ValueKey('submit-loading'),
                            child: Shimmer.fromColors(
                              baseColor: const Color(0xFF6366F1).withAlpha(77),
                              highlightColor:
                                  const Color(0xFFEC4899).withAlpha(128),
                              child: Container(
                                padding: const EdgeInsets.all(28),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFFFFFF),
                                      Color(0xFFFAF5FF),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color:
                                        const Color(0xFF8B5CF6).withAlpha(51),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          const Color(0xFF6366F1).withAlpha(76),
                                      blurRadius: 24,
                                      offset: const Offset(0, 12),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TweenAnimationBuilder<double>(
                                      tween: Tween(begin: 0.0, end: 1.0),
                                      duration:
                                          const Duration(milliseconds: 1500),
                                      curve: Curves.easeInOut,
                                      builder: (context, value, child) {
                                        return Transform.rotate(
                                          angle: value * 2 * 3.14159,
                                          child: child,
                                        );
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(16),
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
                                              color: const Color(0xFF6366F1)
                                                  .withAlpha(102),
                                              blurRadius: 16,
                                              spreadRadius: 4,
                                            ),
                                          ],
                                        ),
                                        child: const CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 3,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    const Text(
                                      'Submitting...',
                                      style: TextStyle(
                                        color: Color(0xFF2C3E50),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : Column(
                            key: const ValueKey('submit-ready'),
                            children: [
                              // Flexible button layout with scale animation
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0.9, end: 1.0),
                                duration: const Duration(milliseconds: 500),
                                curve: Curves.elasticOut,
                                builder: (context, scale, child) {
                                  return Transform.scale(
                                    scale: scale,
                                    child: child,
                                  );
                                },
                                child: Flex(
                                  direction: Axis.horizontal,
                                  children: [
                                    Expanded(
                                      flex: 1,
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 300),
                                        curve: Curves.easeInOut,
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
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFF6366F1)
                                                  .withAlpha(128),
                                              blurRadius: 20,
                                              spreadRadius: 2,
                                              offset: const Offset(0, 10),
                                            ),
                                          ],
                                        ),
                                        child: ElevatedButton(
                                          onPressed: _submitChange,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.transparent,
                                            foregroundColor: Colors.white,
                                            shadowColor: Colors.transparent,
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 20),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                            ),
                                          ),
                                          child: Flex(
                                            direction: Axis.horizontal,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Flexible(
                                                flex: 0,
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.all(6),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white
                                                        .withAlpha(51),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                  child: const Icon(
                                                      Icons
                                                          .check_circle_outline_rounded,
                                                      size: 24),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              const Flexible(
                                                child: Text(
                                                  'Submit Price Update',
                                                  style: TextStyle(
                                                    fontSize: 17,
                                                    fontWeight: FontWeight.bold,
                                                    letterSpacing: 0.5,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              // Security badge
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 18, vertical: 14),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      const Color(0xFF6366F1).withAlpha(51),
                                      const Color(0xFF8B5CF6).withAlpha(51),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color:
                                        const Color(0xFF8B5CF6).withAlpha(102),
                                    width: 1.5,
                                  ),
                                ),
                                child: Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 10,
                                  runSpacing: 4,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Color(0xFF6366F1),
                                            Color(0xFF8B5CF6),
                                          ],
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.shield_outlined,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ),
                                    const Text(
                                      'Secure submission',
                                      style: TextStyle(
                                        color: Color(0xFF4C1D95),
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                    const Text(
                                      '•',
                                      style: TextStyle(
                                        color: Color(0xFF6366F1),
                                        fontSize: 13,
                                      ),
                                    ),
                                    const Text(
                                      'Verified community data',
                                      style: TextStyle(
                                        color: Color(0xFF4C1D95),
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
