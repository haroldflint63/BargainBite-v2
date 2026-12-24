import 'dart:math' show max;

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'ai_proxy_client.dart';

/// Result returned from a chatbot turn. `usedFallback` lets the UI surface
/// whether the response came from the LLM or the offline rule-based engine.
class ChatbotResponse {
  final String text;
  final bool usedFallback;
  final String? errorReason;

  const ChatbotResponse(this.text,
      {this.usedFallback = false, this.errorReason});
}

/// Conversational assistant for BargainBite.
///
/// Network calls reach Cohere through the server-side AI proxy. Failures
/// degrade gracefully to a deterministic rule-based
/// responder so the UI is always interactive — even offline or without a key.
///
/// The HTTP client is injectable for unit testing.
class AIChatbotService {
  AIChatbotService({http.Client? httpClient, String? proxyUrl})
      : _ai = AiProxyClient(client: httpClient, baseUrl: proxyUrl);

  final AiProxyClient _ai;
  final List<Map<String, String>> _conversationHistory = [];

  /// Whether the LLM backend is configured. UI can use this to show a badge.
  bool get isLlmEnabled => _ai.isConfigured;

  /// Send a message and return a response. Always succeeds — falls back to a
  /// rule-based responder if the LLM is unavailable.
  Future<ChatbotResponse> sendMessageDetailed(
    String userMessage, {
    required List<Map<String, dynamic>> availableFoods,
    required Map<String, dynamic>? userContext,
  }) async {
    _conversationHistory.add({'role': 'user', 'content': userMessage});
    final systemPrompt = _buildSystemPrompt(availableFoods, userContext);

    final reply = await _askCohere(systemPrompt);
    if (reply != null) {
      _conversationHistory.add({'role': 'assistant', 'content': reply});
      return ChatbotResponse(reply);
    }

    final fallback = _generateIntelligentResponse(
      userMessage,
      availableFoods,
      userContext,
    );
    _conversationHistory.add({'role': 'assistant', 'content': fallback});
    return ChatbotResponse(
      fallback,
      usedFallback: true,
      errorReason: isLlmEnabled ? 'llm_unavailable' : 'not_configured',
    );
  }

  /// Backward-compatible wrapper returning just the text.
  Future<String> sendMessage(
    String userMessage, {
    required List<Map<String, dynamic>> availableFoods,
    required Map<String, dynamic>? userContext,
  }) async {
    final r = await sendMessageDetailed(
      userMessage,
      availableFoods: availableFoods,
      userContext: userContext,
    );
    return r.text;
  }

  /// Sends the most recent turns, so the model always sees the latest question.
  Future<String?> _askCohere(String systemPrompt) {
    final start =
        max(0, _conversationHistory.length - AppConfig.aiHistoryWindow);
    return _ai.cohereChat(
      [
        {'role': 'system', 'content': systemPrompt},
        ..._conversationHistory.skip(start),
      ],
      temperature: 0.7,
      maxTokens: AppConfig.aiMaxTokens,
    );
  }

  String _buildSystemPrompt(
    List<Map<String, dynamic>> foods,
    Map<String, dynamic>? context,
  ) {
    final foodList = foods
        .take(50)
        .map((f) =>
            '- ${f['name']}: \$${f['price']} (${f['category'] ?? 'Food'})')
        .join('\n');

    // Add weather context if available
    String weatherContext = '';
    if (context != null && context['weather'] != null) {
      final weather = context['weather'] as Map<String, dynamic>;
      final temp = weather['temperature'] as int?;
      final condition = weather['condition'] as String?;
      final suggestions = weather['suggestions'] as List<String>?;

      if (temp != null && condition != null) {
        weatherContext = '''\n\nCurrent Weather in Northridge:
- Temperature: $temp°F
- Condition: $condition
- Recommended food types: ${suggestions?.join(', ') ?? 'various options'}''';
      }
    }

    return '''You are a helpful food ordering assistant for CSUN BargainBites.
Your job is to help students find the best deals and make great food choices.
$weatherContext

Available foods:
$foodList

User preferences: ${context?['preferences'] ?? 'None specified'}
Budget: ${context?['budget'] ?? 'No limit'}

Be friendly, concise, and helpful. Suggest deals when relevant.
Focus on value, taste, and student budget.''';
  }

  String _generateIntelligentResponse(
    String message,
    List<Map<String, dynamic>> foods,
    Map<String, dynamic>? context,
  ) {
    final lowerMessage = message.toLowerCase();

    // Weather-based suggestions
    if (lowerMessage.contains('weather') ||
        lowerMessage.contains('temperature') ||
        lowerMessage.contains('what should i eat')) {
      if (context != null && context['weather'] != null) {
        final weather = context['weather'] as Map<String, dynamic>;
        final temp = weather['temperature'] as int?;
        final condition = weather['condition'] as String?;
        final suggestions = weather['suggestions'] as List<String>?;

        if (temp != null && condition != null && suggestions != null) {
          final icon = temp > 80
              ? '☀️'
              : temp > 60
                  ? '🌤️'
                  : temp > 40
                      ? '☁️'
                      : '❄️';

          // Find matching foods based on weather suggestions
          final matchingFoods = foods
              .where((f) {
                final name = (f['name'] as String).toLowerCase();
                return suggestions.any((s) => name.contains(s.toLowerCase()));
              })
              .take(5)
              .toList();

          String foodList = '';
          if (matchingFoods.isNotEmpty) {
            final lines = matchingFoods
                .map((f) =>
                    '• ${f['name']} - \$${(f['price'] as double).toStringAsFixed(2)}')
                .join('\n');
            foodList = '\n\nPerfect for this weather:\n$lines';
          }

          return "$icon It's $temp°F outside - $condition!\n\nGreat weather for: ${suggestions.join(', ')}$foodList";
        }
      }
      return "I'd love to give you weather-based suggestions! The weather service is updating right now. 🌤️";
    }

    // Greetings
    if (lowerMessage.contains('hello') ||
        lowerMessage.contains('hi') ||
        lowerMessage.startsWith('hey')) {
      // Include weather context in greeting if available
      String weatherGreeting = '';
      if (context != null && context['weather'] != null) {
        final weather = context['weather'] as Map<String, dynamic>;
        final temp = weather['temperature'] as int?;
        if (temp != null) {
          final tempDesc = temp > 80
              ? 'hot'
              : temp > 60
                  ? 'nice'
                  : temp > 40
                      ? 'cool'
                      : 'cold';
          weatherGreeting = ' It\'s a $tempDesc day at $temp°F!';
        }
      }
      return "Hey! 👋 I'm your BargainBites AI assistant.$weatherGreeting I can help you find great food deals, recommend meals based on your preferences and the weather, or answer questions about our menu. What are you hungry for?";
    }

    // Help requests
    if (lowerMessage.contains('help') ||
        lowerMessage.contains('what can you do')) {
      return """I can help you with:
🍔 Finding the best deals and discounts
🥗 Recommending meals based on your dietary needs
💰 Staying within your budget
⚡ Quick meal suggestions
🔥 Today's hottest deals

Just tell me what you're looking for!""";
    }

    // Budget queries
    if (lowerMessage.contains('cheap') ||
        lowerMessage.contains('budget') ||
        lowerMessage.contains('affordable')) {
      final cheapFoods = foods
          .where((f) => (f['price'] as double? ?? 100.0) < 8.0)
          .take(5)
          .toList();

      if (cheapFoods.isNotEmpty) {
        final suggestions = cheapFoods
            .map((f) =>
                '• ${f['name']} - \$${(f['price'] as double).toStringAsFixed(2)}')
            .join('\n');

        return "Great budget-friendly options under \$8:\n\n$suggestions\n\nAll of these are tasty and won't break the bank! 💰";
      }
    }

    // Healthy requests
    if (lowerMessage.contains('healthy') ||
        lowerMessage.contains('light') ||
        lowerMessage.contains('salad')) {
      final healthyFoods = foods
          .where((f) {
            final name = (f['name'] as String).toLowerCase();
            return name.contains('salad') ||
                name.contains('bowl') ||
                name.contains('veggie') ||
                name.contains('grilled');
          })
          .take(5)
          .toList();

      if (healthyFoods.isNotEmpty) {
        final suggestions = healthyFoods
            .map((f) =>
                '• ${f['name']} - \$${(f['price'] as double).toStringAsFixed(2)}')
            .join('\n');

        return "Here are some healthy options for you:\n\n$suggestions\n\nAll packed with nutrients and flavor! 🥗💚";
      }
    }

    // Deals and discounts
    if (lowerMessage.contains('deal') ||
        lowerMessage.contains('discount') ||
        lowerMessage.contains('special')) {
      final dealsAvailable = foods
          .where((f) =>
              f['dealType'] != null && (f['dealType'] as String).isNotEmpty)
          .take(5)
          .toList();

      if (dealsAvailable.isNotEmpty) {
        final suggestions = dealsAvailable
            .map((f) => '🔥 ${f['name']} - ${f['dealType']}')
            .join('\n');

        return "Hot deals right now:\n\n$suggestions\n\nGrab them while they last!";
      }

      return "We have amazing deals! Check out our Taco Tuesday 50% OFF, Student Discounts on burgers, and BOGO fries! 🎉";
    }

    // Quick meal requests
    if (lowerMessage.contains('quick') || lowerMessage.contains('fast')) {
      return "For a quick bite, I recommend:\n• Burgers (5-10 min)\n• Tacos (5 min)\n• Sandwiches (5 min)\n• Salads (ready to go)\n\nAll can be ready in under 10 minutes! ⚡";
    }

    // Breakfast
    if (lowerMessage.contains('breakfast') ||
        lowerMessage.contains('morning')) {
      final breakfastFoods = foods
          .where((f) {
            final name = (f['name'] as String).toLowerCase();
            return name.contains('bagel') ||
                name.contains('breakfast') ||
                name.contains('coffee') ||
                name.contains('muffin') ||
                name.contains('croissant');
          })
          .take(5)
          .toList();

      if (breakfastFoods.isNotEmpty) {
        final suggestions = breakfastFoods
            .map((f) =>
                '• ${f['name']} - \$${(f['price'] as double).toStringAsFixed(2)}')
            .join('\n');

        return "Perfect breakfast options:\n\n$suggestions\n\nStart your day right! ☀️☕";
      }
    }

    // Vegetarian/Vegan
    if (lowerMessage.contains('vegetarian') ||
        lowerMessage.contains('vegan') ||
        lowerMessage.contains('veggie')) {
      return "We have great vegetarian options! Look for:\n• Veggie Burgers\n• Salads & Bowls\n• Cheese Quesadillas\n• Veggie Burritos\n• Grilled Cheese\n\nAll meat-free and delicious! 🌱";
    }

    // Mexican food
    if (lowerMessage.contains('mexican') ||
        lowerMessage.contains('taco') ||
        lowerMessage.contains('burrito')) {
      return "Craving Mexican? Check out:\n• Street Tacos (starting at \$4.99)\n• Burritos (various styles)\n• Quesadillas\n• Nachos\n• Churros for dessert! 🌮\n\nDon't miss Taco Tuesday for 50% OFF!";
    }

    // Recommendations
    if (lowerMessage.contains('recommend') ||
        lowerMessage.contains('suggest') ||
        lowerMessage.contains('what should')) {
      final topRated = foods
          .where((f) => (f['rating'] as double? ?? 0.0) >= 4.5)
          .take(3)
          .toList();

      if (topRated.isNotEmpty) {
        final suggestions = topRated
            .map((f) =>
                '⭐ ${f['name']} - \$${(f['price'] as double).toStringAsFixed(2)} (${f['rating']}★)')
            .join('\n');

        return "Based on ratings and popularity:\n\n$suggestions\n\nAll highly rated by CSUN students!";
      }
    }

    // Default intelligent response
    return "I can help you find exactly what you're looking for! Try asking me about:\n• Specific foods (burgers, pizza, salads)\n• Budget options\n• Healthy meals\n• Current deals\n• Dietary preferences\n\nWhat sounds good to you? 😊";
  }

  /// Get conversation history
  List<Map<String, String>> getHistory() {
    return List.unmodifiable(_conversationHistory);
  }

  /// Clear conversation history
  void clearHistory() {
    _conversationHistory.clear();
  }

  /// Get quick suggestion chips for user
  List<String> getQuickSuggestions() {
    return [
      'Show me cheap eats',
      'Healthy lunch ideas',
      'What are today\'s deals?',
      'Quick breakfast options',
      'Vegetarian meals',
      'Mexican food near me',
    ];
  }
}
