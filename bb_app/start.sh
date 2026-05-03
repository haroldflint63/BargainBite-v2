#!/bin/bash
# Smallville Simulation Launcher for macOS

echo "======================================"
echo "   Smallville Simulation Launcher"
echo "======================================"
echo ""

# Try different Python versions
PYTHON_CMD=""

# Check python3
if command -v python3 &> /dev/null; then
    PYTHON_CMD="python3"
elif command -v python &> /dev/null; then
    PYTHON_CMD="python"
elif [ -f "/usr/bin/python3" ]; then
    PYTHON_CMD="/usr/bin/python3"
fi

if [ -z "$PYTHON_CMD" ]; then
    echo "❌ Error: Python 3 not found"
    exit 1
fi

echo "Using: $PYTHON_CMD"
echo ""

# Check for Tkinter
echo "Checking for Tkinter support..."
if $PYTHON_CMD -c "import tkinter" 2>/dev/null; then
    echo "✅ Tkinter found - launching GUI mode"
    echo ""
    $PYTHON_CMD -c "
import tkinter as tk
from tkinter import messagebox
import subprocess
import sys

root = tk.Tk()
root.withdraw()

result = messagebox.askyesno(
    'Smallville Simulation',
    'Choose simulation mode:\n\nYes = GUI Mode (with map)\nNo = CLI Mode (terminal only)'
)

root.destroy()

if result:
    # GUI Mode
    try:
        exec(open('run_gui.py').read())
    except Exception as e:
        print('GUI failed, starting CLI mode...')
        print(f'Error: {e}')
        subprocess.run(['$PYTHON_CMD', 'run_cli.py'])
else:
    # CLI Mode
    subprocess.run(['$PYTHON_CMD', 'run_cli.py'])
"
else
    echo "⚠️  Tkinter not available - launching CLI mode"
    echo ""
    $PYTHON_CMD run_cli.py
fi
