"""Agent class for Smallville simulation."""

import random
from datetime import datetime

class Agent:
    """Represents an intelligent agent in the Smallville simulation."""
    
    def __init__(self, name, personality, occupation):
        """Initialize an agent.
        
        Args:
            name: Agent's name
            personality: Personality trait
            occupation: Agent's occupation
        """
        self.name = name
        self.personality = personality
        self.occupation = occupation
        self.current_location = None
        self.memory = []
        self.interaction_count = 0
    
    def move_to(self, location):
        """Move agent to a new location.
        
        Args:
            location: Location object to move to
        """
        if self.current_location:
            self.current_location.remove_agent(self)
        
        self.current_location = location
        location.add_agent(self)
        self.remember(f"Moved to {location.name}")
    
    def interact(self, other_agent, logger=None):
        """Interact with another agent.
        
        Args:
            other_agent: Another Agent to interact with
            logger: Optional callback function for logging
        """
        if other_agent == self:
            return
        
        interaction = f"{self.name} ({self.personality}) met {other_agent.name} at {self.current_location.name}"
        
        self.remember(interaction)
        other_agent.remember(interaction)
        
        self.interaction_count += 1
        other_agent.interaction_count += 1
        
        if logger:
            logger(interaction)
    
    def plan_day(self, locations, logger=None):
        """Plan activities for the day.
        
        Args:
            locations: List of available locations
            logger: Optional callback function for logging
        """
        if not locations:
            return
        
        # Choose a random location based on occupation and personality
        preferred_types = self._get_preferred_location_types()
        
        # Filter locations by preferred types
        preferred_locs = [loc for loc in locations if loc.location_type in preferred_types]
        
        if not preferred_locs:
            preferred_locs = locations
        
        chosen_location = random.choice(preferred_locs)
        self.move_to(chosen_location)
        
        if logger:
            logger(f"{self.name} planned to visit {chosen_location.name}")
    
    def _get_preferred_location_types(self):
        """Get preferred location types based on occupation."""
        preferences = {
            "Teacher": ["Education", "Learning", "Recreation"],
            "Writer": ["Learning", "Work", "Dining"],
            "Artist": ["Recreation", "Shopping", "Work"],
            "Doctor": ["Work", "Education", "Dining"],
            "Scientist": ["Education", "Learning", "Work"],
            "Chef": ["Dining", "Shopping", "Work"],
            "Designer": ["Shopping", "Work", "Recreation"]
        }
        
        return preferences.get(self.occupation, ["Recreation", "Shopping", "Dining"])
    
    def reflect(self, logger=None):
        """Reflect on recent memories.
        
        Args:
            logger: Optional callback function for logging
        """
        if len(self.memory) > 0:
            recent = self.memory[-3:] if len(self.memory) >= 3 else self.memory
            reflection = f"{self.name} reflected on: {', '.join(recent[-2:])}"
            
            if logger:
                logger(reflection)
    
    def remember(self, event):
        """Add an event to memory.
        
        Args:
            event: Event description string
        """
        timestamp = datetime.now().strftime("%H:%M:%S")
        self.memory.append(f"[{timestamp}] {event}")
        
        # Keep memory manageable
        if len(self.memory) > 50:
            self.memory = self.memory[-50:]
    
    def get_recent_memories(self, count=5):
        """Get recent memories.
        
        Args:
            count: Number of recent memories to return
            
        Returns:
            List of recent memory strings
        """
        return self.memory[-count:] if self.memory else []
    
    def reset(self):
        """Reset agent state."""
        self.memory = []
        self.interaction_count = 0
        if self.current_location:
            self.current_location.remove_agent(self)
        self.current_location = None
    
    def __str__(self):
        return f"{self.name} - {self.personality} {self.occupation}"
    
    def __repr__(self):
        return f"Agent(name={self.name}, personality={self.personality}, occupation={self.occupation})"
