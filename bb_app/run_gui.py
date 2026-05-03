#!/usr/bin/env python3
"""
Smallville Simulation - GUI Mode
Tkinter-based graphical interface
"""

import sys
import os

def main():
    """Launch the GUI application."""
    try:
        # Try to import tkinter
        import tkinter as tk
        from welcome_screen import WelcomeScreen
        
        print("Starting Smallville Simulation GUI...")
        app = WelcomeScreen()
        app.mainloop()
        
    except ImportError as e:
        print("=" * 60)
        print("ERROR: Tkinter is not available")
        print("=" * 60)
        print(f"Details: {e}")
        print()
        print("To run the simulation in CLI mode instead, use:")
        print("  python3 run_cli.py")
        print()
        print("To install Tkinter on macOS:")
        print("  brew install python-tk")
        print("=" * 60)
        sys.exit(1)
        
    except Exception as e:
        print("=" * 60)
        print("ERROR: Failed to start GUI")
        print("=" * 60)
        print(f"Details: {e}")
        print()
        print("To run the simulation in CLI mode instead, use:")
        print("  python3 run_cli.py")
        print("=" * 60)
        sys.exit(1)

if __name__ == "__main__":
    main()
