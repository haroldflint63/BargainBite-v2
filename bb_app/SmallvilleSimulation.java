import java.util.*;

public class SmallvilleSimulation {
    private List<Agent> agents;
    private List<Location> locations;
    private int currentDay;
    private Random random;
    private List<String> eventLog;
    
    public SmallvilleSimulation() {
        agents = new ArrayList<>();
        locations = new ArrayList<>();
        currentDay = 1;
        random = new Random();
        eventLog = new ArrayList<>();
        initializeWorld();
    }
    
    private void initializeWorld() {
        // Create locations based on Northridge, California city layout
        locations.add(new Location("CSUN Campus", "Education", 2, 2));
        locations.add(new Location("Northridge Mall", "Shopping", 6, 3));
        locations.add(new Location("Devonshire Park", "Recreation", 10, 2));
        locations.add(new Location("Reseda Blvd Cafe", "Dining", 3, 6));
        locations.add(new Location("Porter Ranch Plaza", "Shopping", 9, 7));
        locations.add(new Location("Balboa Sports Center", "Recreation", 1, 9));
        locations.add(new Location("Tampa Ave Office", "Work", 5, 8));
        locations.add(new Location("Winnetka Market", "Shopping", 8, 9));
        locations.add(new Location("Zelzah Library", "Learning", 4, 4));
        locations.add(new Location("Roscoe Community Center", "Social", 7, 5));
        
        // Create agents with different personalities
        agents.add(new Agent("Alice", "Cheerful", "Teacher", 5, 5));
        agents.add(new Agent("Bob", "Thoughtful", "Writer", 10, 3));
        agents.add(new Agent("Charlie", "Energetic", "Artist", 8, 8));
        agents.add(new Agent("Diana", "Kind", "Doctor", 3, 7));
        agents.add(new Agent("Eve", "Curious", "Scientist", 6, 6));
        agents.add(new Agent("Frank", "Friendly", "Chef", 5, 5));
        agents.add(new Agent("Grace", "Creative", "Designer", 8, 8));
        
        log("=== Smallville Simulation Started ===");
        log("Population: " + agents.size() + " agents");
        log("Locations: " + locations.size() + " places");
        log("");
    }
    
    public void simulateDay() {
        simulateDay(new Consumer<String>() {
            public void accept(String s) {
                log(s);
            }
        });
    }

    public void simulateDay(Consumer<String> logger) {
        eventLog.clear();
        logger.accept("\n========== DAY " + currentDay + " ==========\n");
        
        // Morning: Agents plan their day
        logger.accept("--- MORNING: Planning Phase ---");
        for (Agent agent : agents) {
            agent.planDay(logger);
        }
        
        // Afternoon: Agents move around and interact
        logger.accept("\n--- AFTERNOON: Social Interactions ---");
        simulateInteractions(logger);
        
        // Evening: Agents reflect
        logger.accept("\n--- EVENING: Reflection Phase ---");
        for (Agent agent : agents) {
            if (random.nextDouble() < 0.4) { // 40% chance to reflect
                agent.reflect(logger);
            }
        }
        
        currentDay++;
    }
    
    private void simulateInteractions(Consumer<String> logger) {
        // Move agents to random locations
        for (Agent agent : agents) {
            Location randomLocation = locations.get(random.nextInt(locations.size()));
            agent.moveTo(randomLocation.getX(), randomLocation.getY());
            logger.accept(agent.getName() + " goes to " + randomLocation.getName());
        }
        
        logger.accept("");
        
        // Agents at same location interact
        for (Location location : locations) {
            List<Agent> agentsAtLocation = new ArrayList<>();
            for (Agent agent : agents) {
                if (agent.getX() == location.getX() && agent.getY() == location.getY()) {
                    agentsAtLocation.add(agent);
                }
            }
            
            if (agentsAtLocation.size() >= 2) {
                logger.accept("\n@ " + location.getName() + ":");
                // Random interactions between agents at the same location
                for (int i = 0; i < agentsAtLocation.size() - 1; i++) {
                    if (random.nextDouble() < 0.6) { // 60% chance of interaction
                        Agent agent1 = agentsAtLocation.get(i);
                        Agent agent2 = agentsAtLocation.get(i + 1);
                        agent1.interact(agent2, logger);
                    }
                }
            }
        }
    }
    
    public void showWorldStatus() {
        log("\n--- WORLD STATUS ---");
        log("Day: " + currentDay);
        log("\nAgents:");
        for (Agent agent : agents) {
            log("  " + agent);
        }
        log("\nLocations:");
        for (Location location : locations) {
            log("  " + location);
        }
    }

    public List<Agent> getAgents() {
        return new ArrayList<>(agents);
    }

    public List<Location> getLocations() {
        return new ArrayList<>(locations);
    }

    public int getCurrentDay() {
        return currentDay;
    }

    public List<String> getEventLogSnapshot() {
        return new ArrayList<>(eventLog);
    }

    public void reset() {
        agents = new ArrayList<>();
        locations = new ArrayList<>();
        currentDay = 1;
        random = new Random();
        eventLog.clear();
        initializeWorld();
    }

    private void log(String message) {
        eventLog.add(message);
        System.out.println(message);
    }
    
    public static void main(String[] args) {
        if (args.length > 0 && args[0].equalsIgnoreCase("cli")) {
            SmallvilleSimulation sim = new SmallvilleSimulation();

            // Simulate 3 days
            for (int i = 0; i < 3; i++) {
                sim.simulateDay();

                // Small delay for readability
                try {
                    Thread.sleep(1000);
                } catch (InterruptedException e) {
                    e.printStackTrace();
                }
            }

            sim.showWorldStatus();

            System.out.println("\n=== Simulation Complete ===");
        } else {
            SmallvilleUI.launch();
        }
    }
}
