# 🏙️ Enhanced Smallville 3D Simulation

## Production-Grade Generative Agents Architecture

This is a Google-level, production-quality implementation of Stanford's Generative Agents architecture (the Smallville simulation from the paper "Generative Agents: Interactive Simulacra of Human Behavior").

### 🎯 Key Features

#### 🧠 **Stanford Architecture Implementation**

1. **Associative Memory System**
   - Memory nodes with importance scoring (poignancy)
   - Recency, relevance, and importance-weighted retrieval
   - Automatic memory decay and cleanup
   - Configurable retention periods

2. **Reflection Module**
   - Periodic insight generation from accumulated experiences
   - Importance threshold-based triggering
   - Theme identification and pattern recognition
   - Reflective thoughts added back to memory

3. **Planning System**
   - Daily plan generation based on agent occupation
   - Hourly activity scheduling
   - Trait-based behavior preferences
   - Dynamic plan adjustment

4. **Multi-Agent Interactions**
   - Natural conversation generation
   - Conversation history tracking
   - Interaction cooldowns to prevent loops
   - Context-aware dialogue

5. **Emergent Behavior**
   - Agents perceive their environment
   - Make decisions based on personality traits
   - Form relationships through repeated interactions
   - Develop unique behavioral patterns

### 🏗️ Architecture

```
GenerativeAgent
├── AssociativeMemory
│   ├── MemoryNode (events, thoughts, conversations)
│   ├── Retrieval (recency + importance + relevance)
│   └── Reflection (insight generation)
├── PlanningModule
│   ├── Daily planning
│   ├── Hourly scheduling
│   └── Activity decomposition
├── Perception
│   └── Environment awareness
└── 3D Visualization
    └── Three.js representation
```

### 🎮 How to Use

1. **Start the server:**
   ```bash
   npm start
   ```

2. **Open in browser:**
   - Navigate to `http://localhost:8080/index3d_enhanced.html`

3. **Controls:**
   - **Play/Pause** - Start or pause the simulation
   - **Reset** - Reset all agents and restart simulation
   - **Mouse** - Orbit camera, zoom in/out
   - **Click agent names** - View agent details

### 📊 Agent Profiles

Each agent has:
- **Occupation** - Determines daily activities
- **Personality Traits** - Influences behavior preferences  
- **Memory System** - Stores experiences and reflections
- **Planning** - Daily and hourly schedules
- **Unique Color** - Visual identification

**Available Agents:**
- **Alice** (Teacher) - Friendly, organized, patient
- **Bob** (Writer) - Thoughtful, creative, introverted
- **Charlie** (Artist) - Creative, spontaneous, social
- **Diana** (Doctor) - Caring, dedicated, analytical
- **Eve** (Scientist) - Curious, methodical, innovative
- **Frank** (Chef) - Energetic, passionate, perfectionist
- **Grace** (Designer) - Artistic, detail-oriented, collaborative

### 🏢 Location Types

- **Campus** (Education) - Blue buildings
- **Shopping** (Retail) - Yellow buildings
- **Parks** (Recreation) - Green areas
- **Residential** (Housing) - Red buildings
- **Dining** (Cafes/Restaurants) - Orange buildings

### ⚙️ Configuration

Key parameters in `CONFIG` object:

```javascript
MEMORY: {
    MAX_SIZE: 100,                    // Maximum memories stored
    REFLECTION_THRESHOLD: 150,        // Importance before reflection
    RECENCY_WEIGHT: 1.0,             // Weight for recency in retrieval
    IMPORTANCE_WEIGHT: 1.0,          // Weight for importance
    RELEVANCE_WEIGHT: 1.0,           // Weight for relevance
    RETENTION_DAYS: 30               // Memory expiration
}

AGENT: {
    VISION_RADIUS: 4,                // How far agents can perceive
    ATTENTION_BANDWIDTH: 3,          // Max concurrent perceptions
    INTERACTION_COOLDOWN: 5,         // Seconds between interactions
    REFLECTION_FREQUENCY: 180        // Minutes between reflections
}
```

### 🔬 Research Paper Reference

This implementation is based on:

**"Generative Agents: Interactive Simulacra of Human Behavior"**  
Joon Sung Park, Joseph C. O'Brien, Carrie J. Cai, Meredith Ringel Morris, Percy Liang, Michael S. Bernstein  
Stanford University & Google Research  
[arXiv:2304.03442](https://arxiv.org/abs/2304.03442)

### 🚀 Production Features

1. **Modular Design**
   - Clean separation of concerns
   - Reusable components
   - Easy to extend and customize

2. **Performance Optimized**
   - Memory cleanup and limits
   - Efficient retrieval algorithms
   - Optimized rendering

3. **Comprehensive Documentation**
   - Inline code comments
   - JSDoc-style documentation
   - Clear variable naming

4. **Error Handling**
   - Graceful degradation
   - Null checks
   - Boundary validation

5. **Modern JavaScript**
   - ES6+ features
   - Module system
   - Async patterns where needed

### 📈 Metrics & Analytics

The UI displays real-time statistics:
- Total interactions between agents
- Current simulation time
- Active agent count
- Total memories stored
- Individual agent status

### 🎨 Visual Design

- **Material Design** color palette
- **Smooth animations** for movement and idle states
- **Activity bubbles** showing current agent actions
- **Emoji indicators** for different activities
- **Professional UI** with gradient backgrounds
- **Responsive layout** that adapts to screen size

### 🔄 Simulation Loop

1. **Perceive** - Agents observe nearby agents and environment
2. **Retrieve** - Query memory for relevant experiences
3. **Plan** - Determine next actions based on schedule and context
4. **Execute** - Move to locations and perform activities
5. **Interact** - Engage in conversations with nearby agents
6. **Reflect** - Periodically generate insights from experiences

### 🌟 Key Differences from Original

This implementation:
- ✅ Full 3D visualization with Three.js
- ✅ Real-time interactive controls
- ✅ Production-ready code structure
- ✅ No LLM required (pre-scripted behaviors)
- ✅ Browser-based (no backend needed)
- ✅ Optimized for performance
- ✅ Beautiful modern UI

### 📝 Notes

- Simulation time runs faster than real-time (1 second = 1 minute)
- Agents have 24-hour daily schedules
- Memories expire after 30 simulation days
- Reflections trigger automatically based on importance accumulation

### 🛠️ Tech Stack

- **Three.js** - 3D graphics rendering
- **ES6 Modules** - Modern JavaScript
- **Material Design** - UI styling
- **Vanilla JavaScript** - No framework dependencies

### 📄 License

Built for BargainBite educational project.  
Based on Stanford's open-source Generative Agents research.

---

**Made with 💙 by BargainBite Team**  
*Inspired by Stanford's Generative Agents Research*
