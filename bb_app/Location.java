import java.util.*;

public class Location {
    private String name;
    private String type;
    private int x, y;
    private List<Agent> presentAgents;
    
    public Location(String name, String type, int x, int y) {
        this.name = name;
        this.type = type;
        this.x = x;
        this.y = y;
        this.presentAgents = new ArrayList<>();
    }
    
    public String getName() {
        return name;
    }
    
    public String getType() {
        return type;
    }
    
    public int getX() {
        return x;
    }
    
    public int getY() {
        return y;
    }
    
    public void addAgent(Agent agent) {
        presentAgents.add(agent);
    }
    
    public void removeAgent(Agent agent) {
        presentAgents.remove(agent);
    }
    
    public List<Agent> getAgents() {
        return new ArrayList<>(presentAgents);
    }
    
    @Override
    public String toString() {
        return name + " (" + type + ") at (" + x + ", " + y + ") - " + 
               presentAgents.size() + " agents present";
    }
}
