import 'dart:math';

class Agent {
  String name;
  String personality;
  String occupation;
  int x;
  int y;
  List<String> memory = [];
  List<String> relationships = [];
  Random random = Random();

  Agent(this.name, this.personality, this.occupation, this.x, this.y);

  void moveTo(int newX, int newY) {
    x = newX;
    y = newY;
    addMemory('Moved to location ($newX, $newY)');
  }

  void addMemory(String event) {
    memory.add(event);
    // Keep only last 10 memories
    if (memory.length > 10) {
      memory.removeAt(0);
    }
  }

  void addRelationship(String relationship) {
    relationships.add(relationship);
  }

  List<String> getMemories() {
    return List.from(memory);
  }

  void interact(Agent other) {
    String interaction = generateInteraction(other);
    print('$name -> ${other.name}: $interaction');
    addMemory('Interacted with ${other.name}: $interaction');
    other.addMemory('Was approached by $name: $interaction');
  }

  String generateInteraction(Agent other) {
    List<String> greetings = [
      'Hello! How are you doing?',
      'Nice to see you!',
      'What are you up to today?',
      'Have you heard about the upcoming event?',
      'Want to grab coffee later?'
    ];

    List<String> personalityResponses = [
      'I\'m feeling ${personality.toLowerCase()} today.',
      'Just working on my ${occupation.toLowerCase()} tasks.',
      'The weather is nice, don\'t you think?',
      'I was just thinking about organizing something fun.'
    ];

    if (random.nextBool()) {
      return greetings[random.nextInt(greetings.length)];
    } else {
      return personalityResponses[random.nextInt(personalityResponses.length)];
    }
  }

  void planDay() {
    print('\n$name\'s Day Plan:');

    List<String> activities = [
      'Work on ${occupation.toLowerCase()} projects',
      'Meet with friends at the cafe',
      'Take a walk around town',
      'Read a book at the library',
      'Organize a social event'
    ];

    int numActivities = 3 + random.nextInt(2);
    for (int i = 0; i < numActivities; i++) {
      String activity = activities[random.nextInt(activities.length)];
      print('  ${i + 1}. $activity');
      addMemory('Planned: $activity');
    }
  }

  void reflect() {
    print('\n$name is reflecting...');
    print('Personality: $personality');
    print('Recent memories:');
    int count = 0;
    for (int i = memory.length - 1; i >= 0 && count < 3; i--) {
      print('  - ${memory[i]}');
      count++;
    }
  }

  @override
  String toString() {
    return '$name ($personality $occupation) at ($x, $y)';
  }
}
