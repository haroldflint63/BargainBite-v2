import 'dart:math';
import 'agent.dart';
import 'location.dart';

class SmallvilleSimulation {
  List<Agent> agents = [];
  List<Location> locations = [];
  int currentDay = 1;
  Random random = Random();

  SmallvilleSimulation() {
    initializeWorld();
  }

  void initializeWorld() {
    // Create locations
    locations.add(Location('Coffee Shop', 'Social', 5, 5));
    locations.add(Location('Library', 'Learning', 10, 3));
    locations.add(Location('Park', 'Recreation', 8, 8));
    locations.add(Location('Office', 'Work', 3, 7));
    locations.add(Location('Town Square', 'Social', 6, 6));

    // Create agents with different personalities
    agents.add(Agent('Alice', 'Cheerful', 'Teacher', 5, 5));
    agents.add(Agent('Bob', 'Thoughtful', 'Writer', 10, 3));
    agents.add(Agent('Charlie', 'Energetic', 'Artist', 8, 8));
    agents.add(Agent('Diana', 'Kind', 'Doctor', 3, 7));
    agents.add(Agent('Eve', 'Curious', 'Scientist', 6, 6));
    agents.add(Agent('Frank', 'Friendly', 'Chef', 5, 5));
    agents.add(Agent('Grace', 'Creative', 'Designer', 8, 8));

    print('=== Smallville Simulation Started ===');
    print('Population: ${agents.length} agents');
    print('Locations: ${locations.length} places');
    print('');
  }

  void simulateDay() {
    print('\n========== DAY $currentDay ==========\n');

    // Morning: Agents plan their day
    print('--- MORNING: Planning Phase ---');
    for (var agent in agents) {
      agent.planDay();
    }

    // Afternoon: Agents move around and interact
    print('\n--- AFTERNOON: Social Interactions ---');
    simulateInteractions();

    // Evening: Agents reflect
    print('\n--- EVENING: Reflection Phase ---');
    for (var agent in agents) {
      if (random.nextDouble() < 0.4) {
        // 40% chance to reflect
        agent.reflect();
      }
    }

    currentDay++;
  }

  void simulateInteractions() {
    // Move agents to random locations
    for (var agent in agents) {
      Location randomLocation = locations[random.nextInt(locations.length)];
      agent.moveTo(randomLocation.x, randomLocation.y);
      print('${agent.name} goes to ${randomLocation.name}');
    }

    print('');

    // Agents at same location interact
    for (var location in locations) {
      List<Agent> agentsAtLocation = [];
      for (var agent in agents) {
        if (agent.x == location.x && agent.y == location.y) {
          agentsAtLocation.add(agent);
        }
      }

      if (agentsAtLocation.length >= 2) {
        print('\n@ ${location.name}:');
        // Random interactions between agents at the same location
        for (int i = 0; i < agentsAtLocation.length - 1; i++) {
          if (random.nextDouble() < 0.6) {
            // 60% chance of interaction
            Agent agent1 = agentsAtLocation[i];
            Agent agent2 = agentsAtLocation[i + 1];
            agent1.interact(agent2);
          }
        }
      }
    }
  }

  void showWorldStatus() {
    print('\n--- WORLD STATUS ---');
    print('Day: $currentDay');
    print('\nAgents:');
    for (var agent in agents) {
      print('  $agent');
    }
    print('\nLocations:');
    for (var location in locations) {
      print('  $location');
    }
  }
}

void main() async {
  SmallvilleSimulation sim = SmallvilleSimulation();

  // Simulate 3 days
  for (int i = 0; i < 3; i++) {
    sim.simulateDay();

    // Small delay for readability
    await Future.delayed(Duration(seconds: 1));
  }

  sim.showWorldStatus();

  print('\n=== Simulation Complete ===');
}
