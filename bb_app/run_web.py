#!/usr/bin/env python3
"""
Web-based UI for Smallville Simulation
Uses built-in HTTP server - works on any system without dependencies
"""

import http.server
import socketserver
import json
import threading
import webbrowser
from urllib.parse import parse_qs, urlparse
from smallville_simulation import SmallvilleSimulation

PORT = 8080
simulation = SmallvilleSimulation()
sim_lock = threading.Lock()
auto_run = False
event_log = []

class SimulationHandler(http.server.SimpleHTTPRequestHandler):
    """Handle HTTP requests for the simulation."""
    
    def do_GET(self):
        """Handle GET requests."""
        parsed = urlparse(self.path)
        
        if parsed.path == '/':
            self.send_html()
        elif parsed.path == '/api/status':
            self.send_json_response(self.get_status())
        elif parsed.path == '/api/step':
            self.send_json_response(self.run_step())
        elif parsed.path == '/api/reset':
            self.send_json_response(self.reset_sim())
        elif parsed.path == '/api/toggle':
            self.send_json_response(self.toggle_auto())
        else:
            super().do_GET()
    
    def get_status(self):
        """Get current simulation status."""
        with sim_lock:
            stats = simulation.get_stats()
            agents = []
            for agent in simulation.get_agents():
                agents.append({
                    'name': agent.name,
                    'personality': agent.personality,
                    'occupation': agent.occupation,
                    'location': agent.current_location.name if agent.current_location else 'None',
                    'interactions': agent.interaction_count
                })
            
            locations = []
            for loc in simulation.get_locations():
                locations.append({
                    'name': loc.name,
                    'type': loc.location_type,
                    'x': loc.x,
                    'y': loc.y,
                    'agents': len(loc.get_agents())
                })
            
            return {
                'day': stats['day'],
                'total_interactions': stats['total_interactions'],
                'avg_interactions': round(stats['avg_interactions'], 1),
                'agents': agents,
                'locations': locations,
                'events': event_log[-50:],
                'auto_run': auto_run
            }
    
    def run_step(self):
        """Run one simulation step."""
        with sim_lock:
            event_log.clear()
            
            def logger(msg):
                event_log.append(msg)
            
            simulation.simulate_day(logger)
            return {'success': True, 'day': simulation.get_day()}
    
    def reset_sim(self):
        """Reset the simulation."""
        global auto_run
        with sim_lock:
            auto_run = False
            simulation.reset()
            event_log.clear()
            return {'success': True}
    
    def toggle_auto(self):
        """Toggle auto-run."""
        global auto_run
        auto_run = not auto_run
        return {'success': True, 'auto_run': auto_run}
    
    def send_json_response(self, data):
        """Send JSON response."""
        self.send_response(200)
        self.send_header('Content-type', 'application/json')
        self.send_header('Access-Control-Allow-Origin', '*')
        self.end_headers()
        self.wfile.write(json.dumps(data).encode())
    
    def send_html(self):
        """Send the main HTML page."""
        html = """<!DOCTYPE html>
<html>
<head>
    <title>Smallville Simulation - Northridge, CA</title>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body { 
            font-family: 'Roboto', 'SF Pro Display', -apple-system, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: #202124;
            overflow-x: hidden;
        }
        .header {
            background: linear-gradient(135deg, #1A73E8 0%, #0D47A1 100%);
            color: white;
            padding: 25px;
            box-shadow: 0 4px 20px rgba(0,0,0,0.2);
            position: relative;
            overflow: hidden;
        }
        .header::before {
            content: '';
            position: absolute;
            top: -50%;
            right: -50%;
            width: 200%;
            height: 200%;
            background: radial-gradient(circle, rgba(255,255,255,0.1) 0%, transparent 70%);
            animation: pulse 3s ease-in-out infinite;
        }
        @keyframes pulse {
            0%, 100% { transform: scale(1); opacity: 0.5; }
            50% { transform: scale(1.1); opacity: 0.8; }
        }
        .header h1 { 
            font-size: 32px; 
            margin-bottom: 5px; 
            position: relative;
            z-index: 1;
            text-shadow: 2px 2px 4px rgba(0,0,0,0.3);
        }
        .header p {
            position: relative;
            z-index: 1;
            opacity: 0.9;
        }
        .controls {
            background: white;
            padding: 20px;
            margin: 20px;
            border-radius: 12px;
            box-shadow: 0 4px 15px rgba(0,0,0,0.15);
            display: flex;
            gap: 12px;
            align-items: center;
        }
        button {
            padding: 12px 24px;
            border: none;
            border-radius: 8px;
            font-weight: bold;
            cursor: pointer;
            font-size: 14px;
            transition: all 0.3s ease;
            box-shadow: 0 2px 8px rgba(0,0,0,0.15);
        }
        .btn-primary { background: linear-gradient(135deg, #1A73E8 0%, #1557b0 100%); color: white; }
        .btn-success { background: linear-gradient(135deg, #34A853 0%, #2d8e47 100%); color: white; }
        .btn-danger { background: linear-gradient(135deg, #EA4335 0%, #c5362d 100%); color: white; }
        .btn-primary:hover { transform: translateY(-2px); box-shadow: 0 4px 12px rgba(26,115,232,0.4); }
        .btn-success:hover { transform: translateY(-2px); box-shadow: 0 4px 12px rgba(52,168,83,0.4); }
        .btn-danger:hover { transform: translateY(-2px); box-shadow: 0 4px 12px rgba(234,67,53,0.4); }
        .stats {
            background: white;
            padding: 25px;
            margin: 20px;
            border-radius: 12px;
            box-shadow: 0 4px 15px rgba(0,0,0,0.15);
        }
        .stat-row {
            display: flex;
            justify-content: space-between;
            padding: 12px 0;
            border-bottom: 1px solid #DADCE0;
            transition: background 0.2s;
        }
        .stat-row:hover {
            background: #F8F9FA;
            padding-left: 10px;
        }
        .grid {
            display: grid;
            grid-template-columns: 280px 1fr 280px;
            gap: 20px;
            margin: 20px;
        }
        .panel {
            background: white;
            padding: 20px;
            border-radius: 12px;
            box-shadow: 0 4px 15px rgba(0,0,0,0.15);
            transition: transform 0.3s;
        }
        .panel:hover {
            transform: translateY(-2px);
            box-shadow: 0 6px 20px rgba(0,0,0,0.2);
        }
        .panel h2 {
            font-size: 18px;
            margin-bottom: 15px;
            color: #1A73E8;
            border-bottom: 3px solid #1A73E8;
            padding-bottom: 10px;
        }
        .agent-item {
            padding: 12px;
            margin: 8px 0;
            background: linear-gradient(135deg, #F8F9FA 0%, #E8EAF6 100%);
            border-radius: 8px;
            border-left: 4px solid #1A73E8;
            transition: all 0.3s;
            cursor: pointer;
        }
        .agent-item:hover {
            transform: translateX(5px);
            box-shadow: 0 2px 8px rgba(0,0,0,0.1);
            border-left-color: #FBBC04;
        }
        .map-container {
            position: relative;
            width: 100%;
            height: 500px;
            background: linear-gradient(180deg, #87CEEB 0%, #90EE90 60%, #90EE90 100%);
            border-radius: 12px;
            overflow: hidden;
            box-shadow: inset 0 2px 10px rgba(0,0,0,0.1);
        }
        #cityCanvas {
            width: 100%;
            height: 100%;
        }
        .agent-avatar {
            position: absolute;
            width: 32px;
            height: 32px;
            border-radius: 50%;
            border: 3px solid white;
            box-shadow: 0 3px 10px rgba(0,0,0,0.3);
            transition: all 0.8s cubic-bezier(0.4, 0, 0.2, 1);
            cursor: pointer;
            z-index: 100;
            background-size: cover;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 18px;
            animation: float 2s ease-in-out infinite;
        }
        @keyframes float {
            0%, 100% { transform: translateY(0px) scale(1); }
            50% { transform: translateY(-5px) scale(1.05); }
        }
        .agent-avatar:hover {
            transform: scale(1.3) !important;
            z-index: 200;
            animation: none;
        }
        .agent-tooltip {
            position: absolute;
            background: rgba(0,0,0,0.9);
            color: white;
            padding: 8px 12px;
            border-radius: 6px;
            font-size: 11px;
            pointer-events: none;
            white-space: nowrap;
            z-index: 1000;
            box-shadow: 0 2px 10px rgba(0,0,0,0.3);
        }
        .building {
            position: absolute;
            background: #fff;
            border-radius: 4px;
            box-shadow: 0 4px 8px rgba(0,0,0,0.2);
            transition: all 0.3s;
        }
        .building:hover {
            transform: scale(1.1);
            z-index: 50;
        }
        .building-label {
            position: absolute;
            font-size: 10px;
            font-weight: bold;
            color: white;
            text-shadow: 1px 1px 2px rgba(0,0,0,0.5);
            white-space: nowrap;
            pointer-events: none;
        }
        .road-h, .road-v {
            position: absolute;
            background: #505050;
        }
        .road-line {
            position: absolute;
            background: #FFD700;
        }
        #log {
            height: 250px;
            overflow-y: auto;
            font-family: 'Courier New', monospace;
            font-size: 12px;
            background: #1e1e1e;
            color: #d4d4d4;
            padding: 15px;
            border-radius: 8px;
            box-shadow: inset 0 2px 8px rgba(0,0,0,0.3);
        }
        .event { 
            padding: 4px 0; 
            border-left: 3px solid transparent;
            padding-left: 10px;
            animation: slideIn 0.3s ease;
        }
        .event:nth-child(odd) { border-left-color: #1A73E8; }
        .event:nth-child(even) { border-left-color: #FBBC04; }
        @keyframes slideIn {
            from { opacity: 0; transform: translateX(-20px); }
            to { opacity: 1; transform: translateX(0); }
        }
        .day-night {
            position: absolute;
            top: 0;
            left: 0;
            width: 100%;
            height: 100%;
            background: rgba(0,0,50,0);
            pointer-events: none;
            transition: background 1s;
            border-radius: 12px;
        }
        .night { background: rgba(0,0,50,0.3); }
        @media (max-width: 1200px) {
            .grid { grid-template-columns: 1fr; }
        }
    </style>
</head>
<body>
    <div class="header">
        <h1>🏙️ Smallville Simulation - Northridge, California</h1>
        <p>Multi-Agent Generative Simulation • Real-time City Visualization</p>
    </div>
    
    <div class="controls">
        <button class="btn-primary" onclick="step()">▶ Next Day</button>
        <button class="btn-success" id="autoBtn" onclick="toggleAuto()">🎬 Auto Play</button>
        <button class="btn-danger" onclick="reset()">🔄 Reset City</button>
        <span style="margin-left: auto; padding: 10px; font-size: 16px;">
            <strong>Day <span id="day" style="color: #1A73E8; font-size: 24px;">0</span></strong>
        </span>
    </div>
    
    <div class="stats">
        <div class="stat-row">
            <span>📊 Total Interactions:</span>
            <strong id="total" style="color: #1A73E8; font-size: 18px;">0</strong>
        </div>
        <div class="stat-row">
            <span>📈 Average per Day:</span>
            <strong id="avg" style="color: #34A853; font-size: 18px;">0</strong>
        </div>
    </div>
    
    <div class="grid">
        <div class="panel">
            <h2>👥 Active Agents</h2>
            <div id="agents"></div>
        </div>
        
        <div class="panel" style="grid-column: span 1;">
            <h2>🗺️ Live City Map - Northridge</h2>
            <div class="map-container">
                <canvas id="cityCanvas"></canvas>
                <div id="agentAvatars"></div>
                <div id="dayNight" class="day-night"></div>
            </div>
            <h2 style="margin-top: 20px;">📝 Activity Stream</h2>
            <div id="log"></div>
        </div>
        
        <div class="panel">
            <h2>📍 City Locations</h2>
            <div id="locations"></div>
        </div>
    </div>
    
    <script>
        let autoMode = false;
        let autoInterval = null;
        let currentData = null;
        const canvas = document.getElementById('cityCanvas');
        const ctx = canvas.getContext('2d');
        
        // Agent color mapping
        const agentColors = {
            'Alice': '#FF6B6B', 'Bob': '#4ECDC4', 'Charlie': '#45B7D1',
            'Diana': '#FFA07A', 'Eve': '#98D8C8', 'Frank': '#F7DC6F',
            'Grace': '#BB8FCE'
        };
        
        const agentEmojis = {
            'Alice': '👩‍🏫', 'Bob': '👨‍💼', 'Charlie': '👨‍🎨',
            'Diana': '👩‍⚕️', 'Eve': '👩‍🔬', 'Frank': '👨‍🍳',
            'Grace': '👩‍💻'
        };
        
        const locationColors = {
            'Education': '#4285F4', 'Shopping': '#FBBC04', 'Recreation': '#34A853',
            'Dining': '#EA4335', 'Work': '#9AA0A6', 'Learning': '#4285F4'
        };
        
        function resizeCanvas() {
            const container = canvas.parentElement;
            canvas.width = container.clientWidth;
            canvas.height = container.clientHeight;
            if (currentData) drawCity(currentData);
        }
        
        window.addEventListener('resize', resizeCanvas);
        resizeCanvas();
        
        function drawCity(data) {
            const w = canvas.width;
            const h = canvas.height;
            
            // Clear canvas
            ctx.clearRect(0, 0, w, h);
            
            // Draw sky gradient
            const skyGrad = ctx.createLinearGradient(0, 0, 0, h * 0.4);
            skyGrad.addColorStop(0, '#87CEEB');
            skyGrad.addColorStop(1, '#B0E0E6');
            ctx.fillStyle = skyGrad;
            ctx.fillRect(0, 0, w, h * 0.4);
            
            // Draw grass
            ctx.fillStyle = '#90EE90';
            ctx.fillRect(0, h * 0.4, w, h * 0.6);
            
            // Draw grid roads (12x12)
            const cellW = w / 12;
            const cellH = h / 12;
            
            ctx.strokeStyle = '#404040';
            ctx.lineWidth = 8;
            
            // Horizontal roads
            for (let i = 0; i <= 12; i++) {
                const y = i * cellH;
                ctx.beginPath();
                ctx.moveTo(0, y);
                ctx.lineTo(w, y);
                ctx.stroke();
                
                // Yellow lines
                if (i > 0 && i < 12) {
                    ctx.strokeStyle = '#FFD700';
                    ctx.lineWidth = 2;
                    ctx.setLineDash([10, 10]);
                    ctx.beginPath();
                    ctx.moveTo(0, y);
                    ctx.lineTo(w, y);
                    ctx.stroke();
                    ctx.setLineDash([]);
                    ctx.strokeStyle = '#404040';
                    ctx.lineWidth = 8;
                }
            }
            
            // Vertical roads
            for (let i = 0; i <= 12; i++) {
                const x = i * cellW;
                ctx.beginPath();
                ctx.moveTo(x, 0);
                ctx.lineTo(x, h);
                ctx.stroke();
                
                // Yellow lines
                if (i > 0 && i < 12) {
                    ctx.strokeStyle = '#FFD700';
                    ctx.lineWidth = 2;
                    ctx.setLineDash([10, 10]);
                    ctx.beginPath();
                    ctx.moveTo(x, 0);
                    ctx.lineTo(x, h);
                    ctx.stroke();
                    ctx.setLineDash([]);
                    ctx.strokeStyle = '#404040';
                    ctx.lineWidth = 8;
                }
            }
            
            // Draw buildings
            data.locations.forEach(loc => {
                const x = (loc.x / 12) * w;
                const y = (loc.y / 12) * h;
                const bw = cellW * 0.7;
                const bh = cellH * 0.7;
                
                // Building shadow
                ctx.fillStyle = 'rgba(0,0,0,0.2)';
                ctx.fillRect(x - bw/2 + 5, y - bh/2 + 5, bw, bh);
                
                // Building
                ctx.fillStyle = locationColors[loc.type] || '#9AA0A6';
                ctx.fillRect(x - bw/2, y - bh/2, bw, bh);
                
                // Building outline
                ctx.strokeStyle = 'white';
                ctx.lineWidth = 2;
                ctx.strokeRect(x - bw/2, y - bh/2, bw, bh);
                
                // Windows
                ctx.fillStyle = 'rgba(255,255,255,0.3)';
                const windowSize = 6;
                for (let wx = 0; wx < 3; wx++) {
                    for (let wy = 0; wy < 3; wy++) {
                        ctx.fillRect(
                            x - bw/2 + 10 + wx * 15,
                            y - bh/2 + 10 + wy * 15,
                            windowSize, windowSize
                        );
                    }
                }
                
                // Label
                ctx.fillStyle = 'white';
                ctx.font = 'bold 11px Arial';
                ctx.textAlign = 'center';
                ctx.strokeStyle = 'rgba(0,0,0,0.8)';
                ctx.lineWidth = 3;
                ctx.strokeText(loc.name.split(' ')[0], x, y + bh/2 + 15);
                ctx.fillText(loc.name.split(' ')[0], x, y + bh/2 + 15);
                
                // Agent count badge
                if (loc.agents > 0) {
                    ctx.fillStyle = '#EA4335';
                    ctx.beginPath();
                    ctx.arc(x + bw/2 - 10, y - bh/2 + 10, 12, 0, Math.PI * 2);
                    ctx.fill();
                    ctx.fillStyle = 'white';
                    ctx.font = 'bold 10px Arial';
                    ctx.fillText(loc.agents, x + bw/2 - 10, y - bh/2 + 14);
                }
            });
        }
        
        function updateAgentAvatars(data) {
            const container = document.getElementById('agentAvatars');
            const w = canvas.width;
            const h = canvas.height;
            
            // Get current avatars
            const existing = {};
            container.querySelectorAll('.agent-avatar').forEach(av => {
                existing[av.dataset.name] = av;
            });
            
            data.agents.forEach(agent => {
                const loc = data.locations.find(l => l.name === agent.location);
                if (!loc) return;
                
                const x = (loc.x / 12) * w;
                const y = (loc.y / 12) * h;
                
                let avatar = existing[agent.name];
                if (!avatar) {
                    avatar = document.createElement('div');
                    avatar.className = 'agent-avatar';
                    avatar.dataset.name = agent.name;
                    avatar.style.background = agentColors[agent.name] || '#1A73E8';
                    avatar.innerHTML = agentEmojis[agent.name] || '👤';
                    avatar.title = `${agent.name} - ${agent.personality} ${agent.occupation}`;
                    container.appendChild(avatar);
                }
                
                avatar.style.left = x + 'px';
                avatar.style.top = y + 'px';
                delete existing[agent.name];
            });
            
            // Remove agents no longer present
            Object.values(existing).forEach(av => av.remove());
        }
        
        async function fetchStatus() {
            const res = await fetch('/api/status');
            const data = await res.json();
            currentData = data;
            
            document.getElementById('day').textContent = data.day;
            document.getElementById('total').textContent = data.total_interactions;
            document.getElementById('avg').textContent = data.avg_interactions;
            
            // Day/night cycle
            const dayNight = document.getElementById('dayNight');
            dayNight.className = data.day % 2 === 0 ? 'day-night' : 'day-night night';
            
            // Update agents
            const agentsDiv = document.getElementById('agents');
            agentsDiv.innerHTML = data.agents.map(a => 
                `<div class="agent-item" style="border-left-color: ${agentColors[a.name] || '#1A73E8'}">
                    <div style="font-size: 20px; margin-bottom: 5px;">${agentEmojis[a.name] || '👤'}</div>
                    <strong>${a.name}</strong><br>
                    <small style="color: #5F6368;">${a.personality} ${a.occupation}</small><br>
                    <small style="color: #1A73E8;">📍 ${a.location}</small><br>
                    <small style="color: #34A853;">💬 ${a.interactions} interactions</small>
                </div>`
            ).join('');
            
            // Update locations
            const locsDiv = document.getElementById('locations');
            locsDiv.innerHTML = data.locations.map(l =>
                `<div class="agent-item" style="border-left-color: ${locationColors[l.type] || '#9AA0A6'}">
                    <strong>${l.name}</strong><br>
                    <small style="color: #5F6368;">${l.type}</small><br>
                    <small style="color: #EA4335;">${l.agents} agent${l.agents !== 1 ? 's' : ''} present</small>
                </div>`
            ).join('');
            
            // Draw city and avatars
            drawCity(data);
            updateAgentAvatars(data);
            
            // Update log
            const logDiv = document.getElementById('log');
            logDiv.innerHTML = data.events.map(e => 
                `<div class="event">${e}</div>`
            ).join('');
            logDiv.scrollTop = logDiv.scrollHeight;
        }
        
        async function step() {
            await fetch('/api/step');
            await fetchStatus();
        }
        
        async function reset() {
            await fetch('/api/reset');
            await fetchStatus();
        }
        
        async function toggleAuto() {
            const res = await fetch('/api/toggle');
            const data = await res.json();
            autoMode = data.auto_run;
            
            if (autoMode) {
                document.getElementById('autoBtn').textContent = '⏸ Pause';
                autoInterval = setInterval(step, 2500);
            } else {
                document.getElementById('autoBtn').textContent = '🎬 Auto Play';
                if (autoInterval) clearInterval(autoInterval);
            }
        }
        
        // Initial load
        fetchStatus();
        setInterval(() => { if (!autoMode) fetchStatus(); }, 1000);
    </script>
</body>
</html>"""
        
        self.send_response(200)
        self.send_header('Content-type', 'text/html')
        self.end_headers()
        self.wfile.write(html.encode())
    
    def log_message(self, format, *args):
        """Suppress log messages."""
        pass

def main():
    """Start the web server."""
    print("=" * 60)
    print("  SMALLVILLE SIMULATION - WEB INTERFACE")
    print("=" * 60)
    print()
    print(f"Starting server on http://localhost:{PORT}")
    print()
    print("Opening browser...")
    print()
    print("Press Ctrl+C to stop the server")
    print("=" * 60)
    
    # Start server
    with socketserver.TCPServer(("", PORT), SimulationHandler) as httpd:
        # Open browser
        threading.Timer(1.0, lambda: webbrowser.open(f'http://localhost:{PORT}')).start()
        
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\n\nShutting down server...")
            httpd.shutdown()

if __name__ == "__main__":
    main()
