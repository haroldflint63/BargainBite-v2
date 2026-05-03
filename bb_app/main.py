#!/usr/bin/env python3
"""
Smallville Simulation
A multi-agent generative simulation in Northridge, California

This is the main launcher that will try GUI mode first,
then fall back to CLI mode if GUI is not available.
"""

import sys

def main():
    """Launch the simulation in the best available mode."""
    try:
        # Try GUI mode first
        from welcome_screen import WelcomeScreen
        app = WelcomeScreen()
        app.mainloop()
    except Exception as e:
        # Fall back to CLI mode
        print("=" * 60)
        print("GUI mode not available, running in CLI mode...")
        print(f"Reason: {e}")
        print("=" * 60)
        print()
        
        from smallville_simulation import SmallvilleSimulation
        import time
        
        sim = SmallvilleSimulation()
        
        def console_logger(message):
            print(message)
        
        print("Starting simulation with 7 agents and 10 locations...")
        print("Press Ctrl+C to stop\n")
        
        try:
            while True:
                sim.simulate_day(console_logger)
                
                if sim.get_day() % 5 == 0:
                    stats = sim.get_stats()
                    print("\n" + "-" * 60)
                    print(f"📊 DAY {stats['day']} STATISTICS:")
                    print(f"   Total Interactions: {stats['total_interactions']}")
                    print(f"   Average per Day: {stats['avg_interactions']:.1f}")
                    if stats['most_active']:
                        print(f"   Most Active: {stats['most_active'].name}")
                    print("-" * 60 + "\n")
                
                time.sleep(1)
                
        except KeyboardInterrupt:
            print("\n\nSimulation ended.")
            stats = sim.get_stats()
            print(f"Total Days: {stats['day']}, Interactions: {stats['total_interactions']}")

if __name__ == "__main__":
    main()
