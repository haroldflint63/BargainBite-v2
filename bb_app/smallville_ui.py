"""Main UI for Smallville simulation with Material Design and Northridge city map."""

import tkinter as tk
from tkinter import ttk, font as tkfont, scrolledtext
from smallville_simulation import SmallvilleSimulation
import math

# Material Design Colors
MD_PRIMARY = "#1A73E8"
MD_ACCENT = "#FBBC04"
MD_BACKGROUND = "#F8F9FA"
MD_SURFACE = "#FFFFFF"
MD_TEXT_PRIMARY = "#202124"
MD_TEXT_SECONDARY = "#5F6368"
MD_DIVIDER = "#DADCE0"
MD_SUCCESS = "#34A853"
MD_ERROR = "#D93025"

class SmallvilleUI(tk.Tk):
    """Main UI with three-panel layout and city map."""
    
    def __init__(self, settings=None):
        """Initialize the UI."""
        super().__init__()
        
        self.title("Smallville Simulation - Northridge, CA")
        self.geometry("1400x900")
        self.configure(bg=MD_BACKGROUND)
        
        self.settings = settings or {
            'agent_count': 7,
            'speed': 1200,
            'auto_play': True,
            'sound_effects': False
        }
        
        self.simulation = SmallvilleSimulation()
        self.is_playing = False
        self.timer_id = None
        self.interaction_history = []  # Store interactions per day
        
        self._create_ui()
        
        if self.settings.get('auto_play', True):
            self.after(500, self.toggle_play)
    
    def _create_ui(self):
        """Create the main UI layout."""
        # Top toolbar
        toolbar = tk.Frame(self, bg=MD_PRIMARY, height=60)
        toolbar.pack(side='top', fill='x')
        
        toolbar_font = tkfont.Font(family="Roboto", size=16, weight="bold")
        title = tk.Label(toolbar, text="🏙️ Smallville - Northridge, California",
                        font=toolbar_font, fg=MD_SURFACE, bg=MD_PRIMARY)
        title.pack(side='left', padx=20, pady=15)
        
        # Control buttons
        btn_font = tkfont.Font(family="Roboto", size=11, weight="bold")
        
        self.play_btn = tk.Button(toolbar, text="▶ Play", font=btn_font,
                                 bg=MD_SUCCESS, fg=MD_SURFACE,
                                 relief='flat', cursor='hand2',
                                 command=self.toggle_play)
        self.play_btn.pack(side='right', padx=5, pady=10)
        
        reset_btn = tk.Button(toolbar, text="🔄 Reset", font=btn_font,
                             bg=MD_ERROR, fg=MD_SURFACE,
                             relief='flat', cursor='hand2',
                             command=self.reset_simulation)
        reset_btn.pack(side='right', padx=5, pady=10)
        
        # Main content area with three panels
        content = tk.Frame(self, bg=MD_BACKGROUND)
        content.pack(side='top', fill='both', expand=True, padx=10, pady=10)
        
        # Left panel - Agent list
        left_panel = tk.Frame(content, bg=MD_SURFACE, width=250)
        left_panel.pack(side='left', fill='y', padx=(0, 5))
        left_panel.pack_propagate(False)
        
        self._create_agent_panel(left_panel)
        
        # Center panel - Map and narrative
        center_panel = tk.Frame(content, bg=MD_SURFACE)
        center_panel.pack(side='left', fill='both', expand=True, padx=5)
        
        self._create_center_panel(center_panel)
        
        # Right panel - Stats
        right_panel = tk.Frame(content, bg=MD_SURFACE, width=280)
        right_panel.pack(side='right', fill='y', padx=(5, 0))
        right_panel.pack_propagate(False)
        
        self._create_stats_panel(right_panel)
    
    def _create_agent_panel(self, parent):
        """Create agent list panel."""
        header_font = tkfont.Font(family="Roboto", size=14, weight="bold")
        header = tk.Label(parent, text="Agents", font=header_font,
                         fg=MD_TEXT_PRIMARY, bg=MD_SURFACE)
        header.pack(pady=15)
        
        # Agent listbox
        list_frame = tk.Frame(parent, bg=MD_SURFACE)
        list_frame.pack(fill='both', expand=True, padx=15, pady=(0, 15))
        
        scrollbar = tk.Scrollbar(list_frame)
        scrollbar.pack(side='right', fill='y')
        
        self.agent_listbox = tk.Listbox(list_frame, yscrollcommand=scrollbar.set,
                                        font=tkfont.Font(family="Roboto", size=11),
                                        bg=MD_SURFACE, fg=MD_TEXT_PRIMARY,
                                        selectbackground=MD_PRIMARY,
                                        relief='flat', bd=0, highlightthickness=0)
        self.agent_listbox.pack(side='left', fill='both', expand=True)
        scrollbar.config(command=self.agent_listbox.yview)
        
        self._update_agent_list()
    
    def _create_center_panel(self, parent):
        """Create center panel with map and narrative."""
        # Map canvas
        map_frame = tk.Frame(parent, bg=MD_SURFACE)
        map_frame.pack(fill='both', expand=True, padx=15, pady=15)
        
        map_label = tk.Label(map_frame, text="Northridge City Map",
                            font=tkfont.Font(family="Roboto", size=13, weight="bold"),
                            fg=MD_TEXT_PRIMARY, bg=MD_SURFACE)
        map_label.pack(pady=(0, 10))
        
        self.map_canvas = tk.Canvas(map_frame, bg="#90EE90", height=400,
                                    highlightthickness=0)
        self.map_canvas.pack(fill='both', expand=True)
        
        # Narrative/log
        log_frame = tk.Frame(parent, bg=MD_SURFACE)
        log_frame.pack(fill='both', expand=True, padx=15, pady=(0, 15))
        
        log_label = tk.Label(log_frame, text="Activity Log",
                            font=tkfont.Font(family="Roboto", size=13, weight="bold"),
                            fg=MD_TEXT_PRIMARY, bg=MD_SURFACE)
        log_label.pack(pady=(0, 10))
        
        self.log_text = scrolledtext.ScrolledText(log_frame, height=10,
                                                  font=tkfont.Font(family="Roboto Mono", size=10),
                                                  bg=MD_SURFACE, fg=MD_TEXT_PRIMARY,
                                                  wrap='word', relief='flat', bd=1)
        self.log_text.pack(fill='both', expand=True)
    
    def _create_stats_panel(self, parent):
        """Create statistics panel."""
        header_font = tkfont.Font(family="Roboto", size=14, weight="bold")
        header = tk.Label(parent, text="Statistics", font=header_font,
                         fg=MD_TEXT_PRIMARY, bg=MD_SURFACE)
        header.pack(pady=15)
        
        # Stats labels
        stats_frame = tk.Frame(parent, bg=MD_SURFACE)
        stats_frame.pack(fill='both', expand=True, padx=15)
        
        self.stat_labels = {}
        stat_font = tkfont.Font(family="Roboto", size=11)
        
        stats = ['Day', 'Agents', 'Locations', 'Interactions', 'Avg/Day']
        
        for stat in stats:
            frame = tk.Frame(stats_frame, bg=MD_SURFACE)
            frame.pack(fill='x', pady=8)
            
            tk.Label(frame, text=f"{stat}:", font=stat_font,
                    fg=MD_TEXT_SECONDARY, bg=MD_SURFACE, anchor='w').pack(side='left')
            
            value_label = tk.Label(frame, text="0", font=stat_font,
                                  fg=MD_TEXT_PRIMARY, bg=MD_SURFACE, anchor='e')
            value_label.pack(side='right')
            
            self.stat_labels[stat] = value_label
        
        # Timeline chart
        tk.Label(stats_frame, text="Interaction Timeline",
                font=tkfont.Font(family="Roboto", size=12, weight="bold"),
                fg=MD_TEXT_PRIMARY, bg=MD_SURFACE).pack(pady=(20, 10))
        
        self.timeline_canvas = tk.Canvas(stats_frame, bg=MD_SURFACE, height=200,
                                        highlightthickness=1, highlightbackground=MD_DIVIDER)
        self.timeline_canvas.pack(fill='x')
        
        self._update_stats()
    
    def _update_agent_list(self):
        """Update the agent list display."""
        self.agent_listbox.delete(0, tk.END)
        
        for agent in self.simulation.get_agents():
            location_name = agent.current_location.name if agent.current_location else "None"
            display = f"{agent.name} ({agent.personality})\n  @ {location_name}"
            self.agent_listbox.insert(tk.END, display)
            self.agent_listbox.insert(tk.END, "")  # Spacing
    
    def _update_stats(self):
        """Update statistics display."""
        stats = self.simulation.get_stats()
        
        self.stat_labels['Day'].config(text=str(stats['day']))
        self.stat_labels['Agents'].config(text=str(stats['agents']))
        self.stat_labels['Locations'].config(text=str(stats['locations']))
        self.stat_labels['Interactions'].config(text=str(stats['total_interactions']))
        self.stat_labels['Avg/Day'].config(text=f"{stats['avg_interactions']:.1f}")
        
        self._draw_timeline()
    
    def _draw_timeline(self):
        """Draw interaction timeline chart."""
        self.timeline_canvas.delete('all')
        
        if not self.interaction_history:
            return
        
        width = self.timeline_canvas.winfo_width()
        if width <= 1:
            width = 250
        height = 200
        
        max_interactions = max(self.interaction_history) if self.interaction_history else 1
        bar_width = width // min(len(self.interaction_history), 20)
        
        # Draw bars for last 20 days
        recent = self.interaction_history[-20:]
        for i, count in enumerate(recent):
            bar_height = (count / max_interactions) * (height - 40) if max_interactions > 0 else 0
            x1 = i * bar_width + 10
            y1 = height - bar_height - 20
            x2 = x1 + bar_width - 4
            y2 = height - 20
            
            self.timeline_canvas.create_rectangle(x1, y1, x2, y2,
                                                  fill=MD_PRIMARY, outline='')
            
            # Day label
            if i % 2 == 0:
                day_num = len(self.interaction_history) - len(recent) + i + 1
                self.timeline_canvas.create_text(x1 + bar_width//2, height - 5,
                                                text=str(day_num),
                                                font=tkfont.Font(size=8),
                                                fill=MD_TEXT_SECONDARY)
    
    def _draw_map(self):
        """Draw the Northridge city map with realistic visualization."""
        self.map_canvas.delete('all')
        
        width = self.map_canvas.winfo_width()
        height = self.map_canvas.winfo_height()
        
        if width <= 1:
            width = 600
        if height <= 1:
            height = 400
        
        # Draw grass background (already set via bg color)
        
        # Draw road grid (12x12 grid)
        grid_size = 12
        cell_width = width / grid_size
        cell_height = height / grid_size
        
        # Draw horizontal roads
        for i in range(grid_size + 1):
            y = i * cell_height
            # Major roads (thicker)
            if i % 3 == 0:
                self.map_canvas.create_line(0, y, width, y, fill="#808080", width=4)
                # Yellow center line
                self.map_canvas.create_line(0, y, width, y, fill="#FFD700", width=1, dash=(10, 5))
            else:
                self.map_canvas.create_line(0, y, width, y, fill="#A9A9A9", width=2)
        
        # Draw vertical roads
        for i in range(grid_size + 1):
            x = i * cell_width
            # Major roads (thicker)
            if i % 3 == 0:
                self.map_canvas.create_line(x, 0, x, height, fill="#808080", width=4)
                # Yellow center line
                self.map_canvas.create_line(x, 0, x, height, fill="#FFD700", width=1, dash=(10, 5))
            else:
                self.map_canvas.create_line(x, 0, x, height, fill="#A9A9A9", width=2)
        
        # Draw buildings/locations
        for location in self.simulation.get_locations():
            lx = location.x * cell_width
            ly = location.y * cell_height
            
            # Building block (offset from roads)
            bx1 = lx - cell_width * 0.4
            by1 = ly - cell_height * 0.4
            bx2 = lx + cell_width * 0.4
            by2 = ly + cell_height * 0.4
            
            # Color based on location type
            color_map = {
                'Education': '#4285F4',
                'Shopping': '#FBBC04',
                'Recreation': '#34A853',
                'Dining': '#EA4335',
                'Work': '#9AA0A6',
                'Learning': '#4285F4'
            }
            building_color = color_map.get(location.location_type, '#9AA0A6')
            
            # Draw building with shadow
            shadow_offset = 3
            self.map_canvas.create_rectangle(bx1 + shadow_offset, by1 + shadow_offset,
                                            bx2 + shadow_offset, by2 + shadow_offset,
                                            fill='#CCCCCC', outline='')
            
            self.map_canvas.create_rectangle(bx1, by1, bx2, by2,
                                            fill=building_color, outline='#FFFFFF', width=2)
            
            # Location name
            self.map_canvas.create_text(lx, by2 + 15, text=location.name,
                                       font=tkfont.Font(family="Roboto", size=8, weight="bold"),
                                       fill='#000000')
            
            # Agent markers at this location
            agents_here = location.get_agents()
            for idx, agent in enumerate(agents_here):
                offset_x = (idx % 3 - 1) * 8
                offset_y = (idx // 3) * 8
                
                # Draw agent as a small circle/car
                ax = lx + offset_x
                ay = ly + offset_y
                
                self.map_canvas.create_oval(ax - 5, ay - 5, ax + 5, ay + 5,
                                            fill=MD_PRIMARY, outline=MD_SURFACE, width=2)
    
    def log_event(self, message):
        """Log an event to the activity log."""
        self.log_text.insert(tk.END, message + "\n")
        self.log_text.see(tk.END)
    
    def toggle_play(self):
        """Toggle play/pause."""
        self.is_playing = not self.is_playing
        
        if self.is_playing:
            self.play_btn.config(text="⏸ Pause")
            self.run_simulation_step()
        else:
            self.play_btn.config(text="▶ Play")
            if self.timer_id:
                self.after_cancel(self.timer_id)
                self.timer_id = None
    
    def run_simulation_step(self):
        """Run one simulation step."""
        if not self.is_playing:
            return
        
        # Track interactions before
        interactions_before = self.simulation.get_total_interactions()
        
        # Run simulation
        self.simulation.simulate_day(self.log_event)
        
        # Track interactions for this day
        interactions_after = self.simulation.get_total_interactions()
        day_interactions = interactions_after - interactions_before
        self.interaction_history.append(day_interactions)
        
        # Update UI
        self._update_agent_list()
        self._update_stats()
        self._draw_map()
        
        # Schedule next step
        speed = self.settings.get('speed', 1200)
        self.timer_id = self.after(speed, self.run_simulation_step)
    
    def reset_simulation(self):
        """Reset the simulation."""
        if self.is_playing:
            self.toggle_play()
        
        self.simulation.reset()
        self.interaction_history = []
        self.log_text.delete(1.0, tk.END)
        
        self._update_agent_list()
        self._update_stats()
        self._draw_map()
        
        self.log_event("=== Simulation Reset ===\n")

if __name__ == "__main__":
    app = SmallvilleUI()
    app.mainloop()
