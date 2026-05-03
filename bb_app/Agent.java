import java.util.*;

public class Agent {
    private String name;
    private String personality;
    private String occupation;
    private int x, y; // Position in the world
    private List<String> memory;
    private List<String> relationships;
    
    public Agent(String name, String personality, String occupation, int x, int y) {
        this.name = name;
        this.personality = personality;
        this.occupation = occupation;
        this.x = x;
        this.y = y;
        this.memory = new ArrayList<>();
        this.relationships = new ArrayList<>();
    }
    
    public String getName() {
        return name;
    }
    
    public String getPersonality() {
        return personality;
    }
    
    public String getOccupation() {
        return occupation;
    }
    
    public int getX() {
        return x;
    }
    
    public int getY() {
        return y;
    }
    
    public void moveTo(int newX, int newY) {
        this.x = newX;
        this.y = newY;
        addMemory("Moved to location (" + newX + ", " + newY + ")");
    }
    
    public void addMemory(String event) {
        memory.add(event);
        // Keep only last 10 memories
        if (memory.size() > 10) {
            memory.remove(0);
        }
    }
    
    public void addRelationship(String relationship) {
        relationships.add(relationship);
    }
    
    public List<String> getMemories() {
        return new ArrayList<>(memory);
    }
    
    public void interact(Agent other) {
        interact(other, new Consumer<String>() {
            public void accept(String s) {
                System.out.println(s);
            }
        });
    }

    public void interact(Agent other, Consumer<String> logger) {
        String interaction = generateInteraction(other);
        logger.accept(name + " -> " + other.getName() + ": " + interaction);
        addMemory("Interacted with " + other.getName() + ": " + interaction);
        other.addMemory("Was approached by " + name + ": " + interaction);
    }
    
    private String generateInteraction(Agent other) {
        Random rand = new Random();
        String[] greetings = {
            "Hello! How are you doing?",
            "Nice to see you!",
            "What are you up to today?",
            "Have you heard about the upcoming event?",
            "Want to grab coffee later?"
        };
        
        String[] personalityResponses = {
            "I'm feeling " + personality.toLowerCase() + " today.",
            "Just working on my " + occupation.toLowerCase() + " tasks.",
            "The weather is nice, don't you think?",
            "I was just thinking about organizing something fun."
        };
        
        if (rand.nextBoolean()) {
            return greetings[rand.nextInt(greetings.length)];
        } else {
            return personalityResponses[rand.nextInt(personalityResponses.length)];
        }
    }
    
    public void planDay() {
        planDay(new Consumer<String>() {
            public void accept(String s) {
                System.out.println(s);
            }
        });
    }

    public void planDay(Consumer<String> logger) {
        logger.accept("\n" + name + "'s Day Plan:");
        Random rand = new Random();
        
        String[] activities = {
            "Work on " + occupation.toLowerCase() + " projects",
            "Meet with friends at the cafe",
            "Take a walk around town",
            "Read a book at the library",
            "Organize a social event"
        };
        
        int numActivities = 3 + rand.nextInt(2);
        for (int i = 0; i < numActivities; i++) {
            String activity = activities[rand.nextInt(activities.length)];
            logger.accept("  " + (i + 1) + ". " + activity);
            addMemory("Planned: " + activity);
        }
    }
    
    public void reflect() {
        reflect(new Consumer<String>() {
            public void accept(String s) {
                System.out.println(s);
            }
        });
    }

    public void reflect(Consumer<String> logger) {
        logger.accept("\n" + name + " is reflecting...");
        logger.accept("Personality: " + personality);
        logger.accept("Recent memories:");
        int count = 0;
        for (int i = memory.size() - 1; i >= 0 && count < 3; i--) {
            logger.accept("  - " + memory.get(i));
            count++;
        }
    }
    
    @Override
    public String toString() {
        return name + " (" + personality + " " + occupation + ") at (" + x + ", " + y + ")";
    }
}
