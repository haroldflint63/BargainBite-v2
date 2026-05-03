"""Main Smallville simulation engine."""

import random
from agent import Agent
from location import Location

class SmallvilleSimulation:
    """Core simulation engine for Smallville."""
    
    def __init__(self):
        """Initialize the simulation."""
        self.agents = []
        self.locations = []
        self.day = 0
        self.total_interactions = 0
        self.is_running = False
        
        self._initialize_world()
    
    def _initialize_world(self):
        """Initialize agents and locations."""
        # Create 7 agents with unique personalities
        agent_data = [
            ("Alice", "Cheerful", "Teacher"),
            ("Bob", "Thoughtful", "Writer"),
            ("Charlie", "Energetic", "Artist"),
            ("Diana", "Kind", "Doctor"),
            ("Eve", "Curious", "Scientist"),
            ("Frank", "Friendly", "Chef"),
            ("Grace", "Creative", "Designer")
        ]
        
        self.agents = [Agent(name, personality, occupation) 
                      for name, personality, occupation in agent_data]
        
        # Create 10 Northridge, CA locations with realistic coordinates
        location_data = [
            ("CSUN Campus", "Education", 2, 3),
            ("Northridge Mall", "Shopping", 6, 4),
            ("Devonshire Park", "Recreation", 8, 2),
            ("Reseda Blvd Cafe", "Dining", 4, 6),
            ("Porter Ranch Plaza", "Shopping", 9, 8),
            ("Balboa Sports Center", "Recreation", 3, 9),
            ("Tampa Ave Office", "Work", 5, 5),
            ("Winnetka Market", "Shopping", 7, 7),
            ("Zelzah Library", "Learning", 2, 8),
            ("Roscoe Community Center", "Recreation", 10, 3)
        ]
        
        self.locations = [Location(name, loc_type, x, y) 
                         for name, loc_type, x, y in location_data]
        
        # Place agents at random starting locations
        for agent in self.agents:
            agent.move_to(random.choice(self.locations))
    
    def simulate_day(self, logger=None):
        """Simulate one day of activities.
        
        Args:
            logger: Optional callback function for logging events
        """
        self.day += 1
        
        if logger:
            logger(f"\n=== Day {self.day} ===")
        
        # Morning: Agents plan their day
        for agent in self.agents:
            agent.plan_day(self.locations, logger)
        
        # Afternoon: Agents interact at their locations
        for location in self.locations:
            agents_here = location.get_agents()
            if len(agents_here) >= 2:
                # Random interactions between agents at same location
                for _ in range(random.randint(1, len(agents_here))):
                    if len(agents_here) >= 2:
                        agent1, agent2 = random.sample(agents_here, 2)
                        agent1.interact(agent2, logger)
                        self.total_interactions += 1
        
        # Evening: Agents reflect
        for agent in self.agents:
            if random.random() < 0.3:  # 30% chance to reflect
                agent.reflect(logger)
    
    def get_agents(self):
        """Get list of all agents."""
        return self.agents.copy()
    
    def get_locations(self):
        """Get list of all locations."""
        return self.locations.copy()
    
    def get_day(self):
        """Get current day number."""
        return self.day
    
    def get_total_interactions(self):
        """Get total number of interactions."""
        return self.total_interactions
    
    def get_most_active_agent(self):
        """Get the agent with most interactions."""
        if not self.agents:
            return None
        return max(self.agents, key=lambda a: a.interaction_count)
    
    def reset(self):
        """Reset the simulation."""
        self.day = 0
        self.total_interactions = 0
        
        for agent in self.agents:
            agent.reset()
        
        for location in self.locations:
            location.agents_present.clear()
        
        # Re-place agents at random locations
        for agent in self.agents:
            agent.move_to(random.choice(self.locations))
    
    def get_stats(self):
        """Get simulation statistics.
        
        Returns:
            Dictionary with simulation stats
        """
        return {
            'day': self.day,
            'agents': len(self.agents),
            'locations': len(self.locations),
            'total_interactions': self.total_interactions,
            'avg_interactions': self.total_interactions / self.day if self.day > 0 else 0,
            'most_active': self.get_most_active_agent()
        }

# CLI mode for testing
if __name__ == "__main__":
    print("Smallville Simulation - CLI Mode")
    print("=" * 50)
    
    sim = SmallvilleSimulation()
    
    def console_logger(message):
        print(message)
    
    # Run simulation for 10 days
    for _ in range(10):
        sim.simulate_day(console_logger)
    
    print("\n" + "=" * 50)
    print("Simulation Complete!")
    stats = sim.get_stats()
    print(f"Total Days: {stats['day']}")
    print(f"Total Interactions: {stats['total_interactions']}")
    print(f"Average Interactions/Day: {stats['avg_interactions']:.1f}")
    if stats['most_active']:
        print(f"Most Active Agent: {stats['most_active'].name} ({stats['most_active'].interaction_count} interactions)")
