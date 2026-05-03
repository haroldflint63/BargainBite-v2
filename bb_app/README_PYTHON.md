# Smallville Simulation - Python Version

A multi-agent generative simulation set in Northridge, California, based on Stanford's Smallville research project.

## Features

- 🏙️ **Interactive City Simulation** - Realistic Northridge, CA environment
- 🤖 **7 AI-Powered Agents** - Each with unique personalities and occupations
- 📍 **10+ Unique Locations** - Real Northridge landmarks (CSUN, Northridge Mall, etc.)
- 💬 **Dynamic Social Interactions** - Agents meet, interact, and remember
- 📊 **Real-Time Statistics** - Track interactions and agent behaviors
- 🗺️ **Interactive Map** - Visual representation of the city (GUI mode)

## Quick Start

### Option 1: Auto-detect Mode (Recommended)
```bash
python3 main.py
```
This will automatically try GUI mode first, then fall back to CLI if GUI is not available.

### Option 2: CLI Mode (Always Works)
```bash
python3 run_cli.py
```
Text-based interface that runs in the terminal. Press `Ctrl+C` to stop.

### Option 3: GUI Mode (Tkinter Required)
```bash
python3 run_gui.py
```
Full graphical interface with Material Design styling and interactive city map.

## Requirements

- **Python 3.6+** (required)
- **Tkinter** (optional, for GUI mode)

### Installing Tkinter on macOS

If GUI mode doesn't work, install Tkinter:

```bash
brew install python-tk
```

Or use the system Python which includes Tkinter:
```bash
/usr/bin/python3 main.py
```

## File Structure

```
agent.py                  # Agent class with AI behavior
location.py               # Location data structure
smallville_simulation.py  # Core simulation engine
welcome_screen.py         # GUI welcome screen (Material Design)
settings_dialog.py        # GUI settings configuration
smallville_ui.py          # Main GUI with city map visualization
main.py                   # Auto-detect launcher
run_cli.py                # CLI-only launcher
run_gui.py                # GUI-only launcher
```

## Simulation Details

### Agents (7 Total)
- **Alice** - Cheerful Teacher
- **Bob** - Thoughtful Writer
- **Charlie** - Energetic Artist
- **Diana** - Kind Doctor
- **Eve** - Curious Scientist
- **Frank** - Friendly Chef
- **Grace** - Creative Designer

### Locations (10 in Northridge, CA)
- CSUN Campus (Education)
- Northridge Mall (Shopping)
- Devonshire Park (Recreation)
- Reseda Blvd Cafe (Dining)
- Porter Ranch Plaza (Shopping)
- Balboa Sports Center (Recreation)
- Tampa Ave Office (Work)
- Winnetka Market (Shopping)
- Zelzah Library (Learning)
- Roscoe Community Center (Recreation)

## GUI Controls (if available)

- **▶ Play/⏸ Pause** - Start/stop the simulation
- **🔄 Reset** - Reset simulation to initial state
- **Settings** - Configure agent count, speed, and preferences
- **Agent List** - View all agents and their current locations
- **Activity Log** - See real-time events and interactions
- **Statistics Panel** - Track metrics and interaction timeline
- **City Map** - Visual representation of Northridge with agents

## Examples

### Run for 10 seconds in CLI mode:
```bash
python3 run_cli.py
# Wait 10 seconds, then press Ctrl+C
```

### Check simulation engine only:
```bash
python3 smallville_simulation.py
```

## Architecture

The simulation uses a modular design:

1. **Agent Module** - Individual agent AI with memory and personality
2. **Location Module** - Spatial representation of places
3. **Simulation Engine** - Day/night cycle, interaction logic
4. **UI Layer** - CLI or GUI presentation (optional)

Each agent:
- Plans their day based on occupation and personality
- Moves between locations autonomously
- Interacts with other agents at shared locations
- Maintains memory of recent events
- Reflects on experiences

## Material Design (GUI Mode)

The GUI follows Google's Material Design principles:
- **Primary Color**: #1A73E8 (Google Blue)
- **Accent Color**: #FBBC04 (Google Yellow)
- **Surface**: #FFFFFF (White cards)
- **Background**: #F8F9FA (Light gray)
- **Typography**: Roboto font family

## License

Based on Stanford's Smallville research project. Educational and research purposes.

## Troubleshooting

**GUI won't start?**
- Use CLI mode: `python3 run_cli.py`
- Install Tkinter: `brew install python-tk`
- Try system Python: `/usr/bin/python3 main.py`

**Simulation runs too fast/slow?**
- GUI: Use Settings dialog to adjust speed
- CLI: Edit `run_cli.py` and change `time.sleep(1)` value

**Want more agents?**
- GUI: Use Settings to adjust (3-15 agents)
- CLI: Edit `smallville_simulation.py` to add more agents

## Credits

Inspired by Stanford's Smallville: A Multi-Agent Generative Simulation
Northridge, California location theme
Python + Tkinter implementation with Material Design
