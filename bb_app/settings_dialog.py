"""Settings dialog for Smallville simulation."""

import tkinter as tk
from tkinter import ttk, font as tkfont

# Material Design Colors
MD_PRIMARY = "#1A73E8"
MD_SURFACE = "#FFFFFF"
MD_BACKGROUND = "#F8F9FA"
MD_TEXT_PRIMARY = "#202124"
MD_TEXT_SECONDARY = "#5F6368"

class SettingsDialog(tk.Toplevel):
    """Settings configuration dialog."""
    
    def __init__(self, parent, settings):
        """Initialize settings dialog.
        
        Args:
            parent: Parent window
            settings: Dictionary of current settings
        """
        super().__init__(parent)
        
        self.settings = settings
        self.result = None
        
        self.title("Settings")
        self.geometry("500x400")
        self.configure(bg=MD_SURFACE)
        self.resizable(False, False)
        
        # Center on parent
        self.transient(parent)
        parent_x = parent.winfo_x()
        parent_y = parent.winfo_y()
        x = parent_x + (parent.winfo_width() // 2) - 250
        y = parent_y + (parent.winfo_height() // 2) - 200
        self.geometry(f"500x400+{x}+{y}")
        
        self._create_ui()
        
        # Modal
        self.grab_set()
    
    def _create_ui(self):
        """Create UI components."""
        # Main frame
        main_frame = tk.Frame(self, bg=MD_SURFACE)
        main_frame.pack(expand=True, fill='both', padx=30, pady=30)
        
        # Title
        title_font = tkfont.Font(family="Roboto", size=24, weight="bold")
        title = tk.Label(main_frame, text="Simulation Settings",
                        font=title_font, fg=MD_TEXT_PRIMARY, bg=MD_SURFACE)
        title.pack(pady=(0, 30))
        
        # Settings container
        settings_frame = tk.Frame(main_frame, bg=MD_SURFACE)
        settings_frame.pack(fill='both', expand=True)
        
        label_font = tkfont.Font(family="Roboto", size=13, weight="bold")
        value_font = tkfont.Font(family="Roboto", size=12)
        
        # Agent count
        agent_frame = tk.Frame(settings_frame, bg=MD_SURFACE)
        agent_frame.pack(fill='x', pady=15)
        
        tk.Label(agent_frame, text="Number of Agents:", font=label_font,
                fg=MD_TEXT_PRIMARY, bg=MD_SURFACE).pack(side='left')
        
        self.agent_count_var = tk.IntVar(value=self.settings.get('agent_count', 7))
        agent_spinbox = tk.Spinbox(agent_frame, from_=3, to=15,
                                   textvariable=self.agent_count_var,
                                   font=value_font, width=10)
        agent_spinbox.pack(side='right')
        
        # Simulation speed
        speed_frame = tk.Frame(settings_frame, bg=MD_SURFACE)
        speed_frame.pack(fill='x', pady=15)
        
        tk.Label(speed_frame, text="Simulation Speed (ms):", font=label_font,
                fg=MD_TEXT_PRIMARY, bg=MD_SURFACE).pack(side='left')
        
        self.speed_var = tk.IntVar(value=self.settings.get('speed', 1200))
        speed_spinbox = tk.Spinbox(speed_frame, from_=500, to=3000,
                                   increment=100, textvariable=self.speed_var,
                                   font=value_font, width=10)
        speed_spinbox.pack(side='right')
        
        # Auto-play
        self.auto_play_var = tk.BooleanVar(value=self.settings.get('auto_play', True))
        auto_check = tk.Checkbutton(settings_frame, text="Auto-play on start",
                                    variable=self.auto_play_var,
                                    font=label_font, fg=MD_TEXT_PRIMARY,
                                    bg=MD_SURFACE, selectcolor=MD_SURFACE,
                                    activebackground=MD_SURFACE)
        auto_check.pack(fill='x', pady=15)
        
        # Sound effects
        self.sound_var = tk.BooleanVar(value=self.settings.get('sound_effects', False))
        sound_check = tk.Checkbutton(settings_frame, text="Enable sound effects",
                                     variable=self.sound_var,
                                     font=label_font, fg=MD_TEXT_PRIMARY,
                                     bg=MD_SURFACE, selectcolor=MD_SURFACE,
                                     activebackground=MD_SURFACE)
        sound_check.pack(fill='x', pady=15)
        
        # Buttons
        button_frame = tk.Frame(main_frame, bg=MD_SURFACE)
        button_frame.pack(pady=30)
        
        btn_font = tkfont.Font(family="Roboto", size=13, weight="bold")
        
        save_btn = tk.Button(button_frame, text="Save", font=btn_font,
                           bg=MD_PRIMARY, fg=MD_SURFACE,
                           relief='flat', cursor='hand2',
                           width=12, height=2, command=self.save)
        save_btn.pack(side='left', padx=10)
        
        cancel_btn = tk.Button(button_frame, text="Cancel", font=btn_font,
                              bg=MD_BACKGROUND, fg=MD_TEXT_PRIMARY,
                              relief='flat', cursor='hand2',
                              width=12, height=2, command=self.cancel)
        cancel_btn.pack(side='left', padx=10)
    
    def save(self):
        """Save settings and close."""
        self.settings['agent_count'] = self.agent_count_var.get()
        self.settings['speed'] = self.speed_var.get()
        self.settings['auto_play'] = self.auto_play_var.get()
        self.settings['sound_effects'] = self.sound_var.get()
        self.result = True
        self.destroy()
    
    def cancel(self):
        """Cancel and close."""
        self.result = False
        self.destroy()
