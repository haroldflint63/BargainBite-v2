import 'package:flutter/material.dart';
import 'services/ai_chatbot_service.dart';
import 'services/weather_service.dart';

/// AI Chat Assistant Page - Google/Meta quality implementation
class AIChatPage extends StatefulWidget {
  final List<Map<String, dynamic>> availableFoods;
  
  const AIChatPage({
    super.key,
    required this.availableFoods,
  });

  @override
  State<AIChatPage> createState() => _AIChatPageState();
}

class _AIChatPageState extends State<AIChatPage> with TickerProviderStateMixin {
  final AIChatbotService _chatbot = AIChatbotService();
  final WeatherService _weatherService = WeatherService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;
  late AnimationController _typingAnimationController;
  WeatherData? _currentWeather;

  @override
  void initState() {
    super.initState();
    _typingAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    
    // Fetch weather and send welcome message
    _initializeWeatherAndWelcome();
  }

  Future<void> _initializeWeatherAndWelcome() async {
    // Get current weather for Northridge (CSUN location)
    _currentWeather = await _weatherService.getCurrentWeather('Northridge,CA');
    
    // Build weather-aware welcome message
    String weatherInfo = '';
    String weatherSuggestions = '';
    
    if (_currentWeather != null) {
      weatherInfo = '\n\n${_currentWeather!.icon} Current weather: ${_currentWeather!.temperature}°F - ${_currentWeather!.condition}';
      final suggestions = _weatherService.getFoodSuggestions(
        _currentWeather!.temperature,
        _currentWeather!.condition,
      );
      weatherSuggestions = '\n\nPerfect weather for: ${suggestions.join(', ')}!';
    }
    
    // Welcome message with weather context
    _addMessage(ChatMessage(
      text: "Hey there! 👋 I'm your AI food assistant. I can help you find great deals, recommend meals based on the weather, and answer any questions about our menu.$weatherInfo$weatherSuggestions\n\nWhat are you hungry for today?",
      isUser: false,
      timestamp: DateTime.now(),
    ));
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _typingAnimationController.dispose();
    super.dispose();
  }

  void _addMessage(ChatMessage message) {
    setState(() {
      _messages.add(message);
    });
    
    // Scroll to bottom
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    // Add user message
    _addMessage(ChatMessage(
      text: text,
      isUser: true,
      timestamp: DateTime.now(),
    ));

    _messageController.clear();
    
    setState(() {
      _isTyping = true;
    });

    // Build context with weather data
    Map<String, dynamic> userContext = {
      'preferences': 'student',
      'budget': 'moderate',
    };
    
    if (_currentWeather != null) {
      userContext['weather'] = {
        'temperature': _currentWeather!.temperature,
        'condition': _currentWeather!.condition,
        'suggestions': _weatherService.getFoodSuggestions(
          _currentWeather!.temperature,
          _currentWeather!.condition,
        ),
      };
    }

    // Get AI response
    final response = await _chatbot.sendMessage(
      text,
      availableFoods: widget.availableFoods,
      userContext: userContext,
    );

    setState(() {
      _isTyping = false;
    });

    // Add AI response
    _addMessage(ChatMessage(
      text: response,
      isUser: false,
      timestamp: DateTime.now(),
    ));
  }

  void _sendQuickMessage(String message) {
    _messageController.text = message;
    _sendMessage();
  }

  List<String> _getQuickSuggestions() {
    final baseSuggestions = _chatbot.getQuickSuggestions();
    
    // Add weather-based suggestion if weather data is available
    if (_currentWeather != null) {
      final temp = _currentWeather!.temperature;
      String weatherSuggestion;
      
      if (temp > 80) {
        weatherSuggestion = 'Show me cold & refreshing options';
      } else if (temp > 60) {
        weatherSuggestion = 'What\'s good for this weather?';
      } else if (temp > 40) {
        weatherSuggestion = 'Show me warm comfort food';
      } else {
        weatherSuggestion = 'Show me hot & hearty meals';
      }
      
      // Replace last suggestion with weather-based one
      return [
        ...baseSuggestions.take(5),
        weatherSuggestion,
      ];
    }
    
    return baseSuggestions;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.school_rounded, color: Color(0xFFD22630), size: 20),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.smart_toy, color: Colors.white),
            const SizedBox(width: 8),
            const Text('CSUN AI Assistant'),
          ],
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFD22630), Colors.black],
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _messages.clear();
                _chatbot.clearHistory();
              });
              _addMessage(ChatMessage(
                text: "Chat cleared! Ready for a fresh start. What can I help you with?",
                isUser: false,
                timestamp: DateTime.now(),
              ));
            },
            tooltip: 'Clear chat',
          ),
        ],
      ),
      body: Column(
        children: [
          // Quick suggestions
          if (_messages.length <= 2)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFFD22630).withValues(alpha: 0.1),
                    Colors.white,
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '🎓 Quick suggestions:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFD22630),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _getQuickSuggestions().map((suggestion) {
                      return ActionChip(
                        label: Text(
                          suggestion,
                          style: const TextStyle(fontSize: 12),
                        ),
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFD22630)),
                        onPressed: () => _sendQuickMessage(suggestion),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          
          // Messages
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white,
                    const Color(0xFFD22630).withValues(alpha: 0.02),
                  ],
                ),
              ),
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  return _buildMessage(_messages[index]);
                },
              ),
            ),
          ),
          
          // Typing indicator
          if (_isTyping)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: AnimatedBuilder(
                      animation: _typingAnimationController,
                      builder: (context, child) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(3, (index) {
                            final delay = index * 0.2;
                            final value = (_typingAnimationController.value + delay) % 1.0;
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: Colors.grey.withValues(alpha: 0.5 + value * 0.5),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            );
                          }),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          
          // Input field
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFFD22630).withValues(alpha: 0.1),
                      Colors.white,
                    ],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.school_rounded, size: 14, color: Color(0xFFD22630)),
                    const SizedBox(width: 6),
                    Text(
                      'Powered by CSUN BargainBites',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Ask me anything...',
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFD22630), Colors.black],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: _sendMessage,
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

  Widget _buildMessage(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: message.isUser 
            ? MainAxisAlignment.end 
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFD22630), Colors.black],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(Icons.smart_toy, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: message.isUser
                    ? const LinearGradient(
                        colors: [Color(0xFFD22630), Color(0xFFE63946)],
                      )
                    : null,
                color: message.isUser ? null : Colors.grey[200],
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.text,
                    style: TextStyle(
                      color: message.isUser ? Colors.white : Colors.black87,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(message.timestamp),
                    style: TextStyle(
                      color: message.isUser 
                          ? Colors.white.withValues(alpha: 0.7) 
                          : Colors.grey[600],
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (message.isUser) ...[
            const SizedBox(width: 8),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFD22630),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(Icons.person, color: Colors.white, size: 24),
            ),
          ],
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}
