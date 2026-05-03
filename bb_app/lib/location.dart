import 'agent.dart';

class Location {
  String name;
  String type;
  int x;
  int y;
  List<Agent> presentAgents = [];

  Location(this.name, this.type, this.x, this.y);

  void addAgent(Agent agent) {
    presentAgents.add(agent);
  }

  void removeAgent(Agent agent) {
    presentAgents.remove(agent);
  }

  List<Agent> getAgents() {
    return List.from(presentAgents);
  }

  @override
  String toString() {
    return '$name ($type) at ($x, $y) - ${presentAgents.length} agents present';
  }
}
