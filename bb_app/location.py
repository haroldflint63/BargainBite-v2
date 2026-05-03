"""Location class for Smallville simulation."""

class Location:
    """Represents a location in the Smallville simulation."""
    
    def __init__(self, name, location_type, x, y):
        """Initialize a location.
        
        Args:
            name: Name of the location
            location_type: Type of location (Education, Shopping, Recreation, etc.)
            x: X coordinate on the map
            y: Y coordinate on the map
        """
        self.name = name
        self.location_type = location_type
        self.x = x
        self.y = y
        self.agents_present = []
    
    def add_agent(self, agent):
        """Add an agent to this location."""
        if agent not in self.agents_present:
            self.agents_present.append(agent)
    
    def remove_agent(self, agent):
        """Remove an agent from this location."""
        if agent in self.agents_present:
            self.agents_present.remove(agent)
    
    def get_agents(self):
        """Get list of agents at this location."""
        return self.agents_present.copy()
    
    def __str__(self):
        return f"{self.name} ({self.location_type})"
    
    def __repr__(self):
        return f"Location(name={self.name}, type={self.location_type}, x={self.x}, y={self.y})"
