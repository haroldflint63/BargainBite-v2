"""Welcome screen for Smallville simulation."""

import tkinter as tk
from tkinter import font as tkfont

# Material Design Colors
MD_PRIMARY = "#1A73E8"
MD_ACCENT = "#FBBC04"
MD_BACKGROUND = "#F8F9FA"
MD_SURFACE = "#FFFFFF"
MD_TEXT_PRIMARY = "#202124"
MD_TEXT_SECONDARY = "#5F6368"
MD_ERROR = "#D93025"

class WelcomeScreen(tk.Tk):
    """Welcome screen with Material Design styling."""
    
    def __init__(self):
        """Initialize the welcome screen."""
        super().__init__()
        
        self.title("Smallville Simulation")
        self.geometry("800x700")
        self.configure(bg=MD_BACKGROUND)
        self.resizable(False, False)
        
        self.settings = {
            'agent_count': 7,
            'speed': 1200,
            'auto_play': True,
            'sound_effects': False
        }
        
        self._create_ui()
        
        # Center window
        self.update_idletasks()
        x = (self.winfo_screenwidth() // 2) - (800 // 2)
        y = (self.winfo_screenheight() // 2) - (700 // 2)
        self.geometry(f"800x700+{x}+{y}")
    
    def _create_ui(self):
        """Create UI components."""
        # Main container
        main_frame = tk.Frame(self, bg=MD_SURFACE)
        main_frame.pack(expand=True, fill='both', padx=40, pady=40)
        
        # Header
        header_frame = tk.Frame(main_frame, bg=MD_SURFACE)
        header_frame.pack(pady=(20, 30))
        
        title_font = tkfont.Font(family="SF Pro Display", size=48, weight="bold")
        title = tk.Label(header_frame, text="Smallville", font=title_font,
                        fg=MD_PRIMARY, bg=MD_SURFACE)
        title.pack()
        
        subtitle_font = tkfont.Font(family="Roboto", size=16)
        subtitle = tk.Label(header_frame, text="Multi-Agent Generative Simulation",
                          font=subtitle_font, fg=MD_TEXT_SECONDARY, bg=MD_SURFACE)
        subtitle.pack(pady=(5, 0))
        
        location_font = tkfont.Font(family="Roboto", size=14)
        location = tk.Label(header_frame, text="📍 Northridge, California",
                          font=location_font, fg=MD_TEXT_SECONDARY, bg=MD_SURFACE)
        location.pack(pady=(10, 0))
        
        # Feature list
        features_frame = tk.Frame(main_frame, bg=MD_SURFACE)
        features_frame.pack(pady=30)
        
        features = [
            "🏙️  Interactive city simulation",
            "🤖  7 AI-powered agents",
            "📍  10+ unique locations",
            "💬  Dynamic social interactions",
            "📊  Real-time statistics",
            "🗺️  Interactive Northridge map"
        ]
        
        feature_font = tkfont.Font(family="Roboto", size=14)
        for feature in features:
            label = tk.Label(features_frame, text=feature, font=feature_font,
                           fg=MD_TEXT_PRIMARY, bg=MD_SURFACE, anchor='w')
            label.pack(pady=8, padx=20)
        
        # Buttons
        button_frame = tk.Frame(main_frame, bg=MD_SURFACE)
        button_frame.pack(pady=40)
        
        # Start button
        start_btn = self._create_button(button_frame, "Start Simulation",
                                        MD_PRIMARY, True, self.start_simulation)
        start_btn.pack(pady=10)
        
        # Settings button
        settings_btn = self._create_button(button_frame, "Settings",
                                          MD_TEXT_SECONDARY, False, self.show_settings)
        settings_btn.pack(pady=10)
        
        # Exit button
        exit_btn = self._create_button(button_frame, "Exit",
                                      MD_ERROR, False, self.quit)
        exit_btn.pack(pady=10)
        
        # Footer
        footer_frame = tk.Frame(main_frame, bg=MD_SURFACE)
        footer_frame.pack(side='bottom', pady=20)
        
        footer_font = tkfont.Font(family="Roboto", size=11)
        footer = tk.Label(footer_frame,
                         text="© 2026 Smallville Simulation • Powered by Stanford Research",
                         font=footer_font, fg=MD_TEXT_SECONDARY, bg=MD_SURFACE)
        footer.pack()
    
    def _create_button(self, parent, text, color, filled, command):
        """Create a styled button.
        
        Args:
            parent: Parent widget
            text: Button text
            color: Button color
            filled: Whether button is filled or outlined
            command: Button command callback
            
        Returns:
            tk.Button widget
        """
        btn_font = tkfont.Font(family="Roboto", size=15, weight="bold")
        
        if filled:
            btn = tk.Button(parent, text=text, font=btn_font,
                          bg=color, fg=MD_SURFACE,
                          activebackground=self._brighten_color(color),
                          activeforeground=MD_SURFACE,
                          relief='flat', cursor='hand2',
                          width=20, height=2, command=command)
        else:
            btn = tk.Button(parent, text=text, font=btn_font,
                          bg=MD_SURFACE, fg=color,
                          activebackground=MD_BACKGROUND,
                          activeforeground=color,
                          relief='solid', bd=2, cursor='hand2',
                          highlightthickness=2, highlightbackground=color,
                          width=20, height=2, command=command)
        
        return btn
    
    def _brighten_color(self, hex_color):
        """Brighten a hex color."""
        # Simple brightening by adding to RGB values
        hex_color = hex_color.lstrip('#')
        r, g, b = int(hex_color[0:2], 16), int(hex_color[2:4], 16), int(hex_color[4:6], 16)
        r = min(255, r + 30)
        g = min(255, g + 30)
        b = min(255, b + 30)
        return f'#{r:02x}{g:02x}{b:02x}'
    
    def start_simulation(self):
        """Start the simulation."""
        self.destroy()
        from smallville_ui import SmallvilleUI
        app = SmallvilleUI(self.settings)
        app.mainloop()
    
    def show_settings(self):
        """Show settings dialog."""
        from settings_dialog import SettingsDialog
        dialog = SettingsDialog(self, self.settings)
        self.wait_window(dialog)

if __name__ == "__main__":
    app = WelcomeScreen()
    app.mainloop()
