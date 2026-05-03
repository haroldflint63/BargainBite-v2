#!/usr/bin/env python3
"""
Smallville Simulation - CLI Mode
Run the simulation in command-line mode
"""

from smallville_simulation import SmallvilleSimulation
import time

def main():
    print("=" * 60)
    print("    SMALLVILLE SIMULATION - NORTHRIDGE, CALIFORNIA")
    print("=" * 60)
    print()
    
    sim = SmallvilleSimulation()
    
    def console_logger(message):
        print(message)
    
    print("Starting simulation with 7 agents and 10 locations...")
    print("Press Ctrl+C to stop\n")
    
    try:
        while True:
            sim.simulate_day(console_logger)
            
            # Show stats every 5 days
            if sim.get_day() % 5 == 0:
                stats = sim.get_stats()
                print("\n" + "-" * 60)
                print(f"📊 DAY {stats['day']} STATISTICS:")
                print(f"   Total Interactions: {stats['total_interactions']}")
                print(f"   Average per Day: {stats['avg_interactions']:.1f}")
                if stats['most_active']:
                    print(f"   Most Active: {stats['most_active'].name} ({stats['most_active'].interaction_count} interactions)")
                print("-" * 60 + "\n")
            
            time.sleep(1)  # 1 second per day
            
    except KeyboardInterrupt:
        print("\n\n" + "=" * 60)
        print("SIMULATION ENDED")
        stats = sim.get_stats()
        print("=" * 60)
        print(f"Total Days: {stats['day']}")
        print(f"Total Interactions: {stats['total_interactions']}")
        print(f"Average Interactions/Day: {stats['avg_interactions']:.1f}")
        if stats['most_active']:
            print(f"Most Active Agent: {stats['most_active'].name} ({stats['most_active'].interaction_count} interactions)")
        print("=" * 60)

if __name__ == "__main__":
    main()
