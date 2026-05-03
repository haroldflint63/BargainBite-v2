// Material Design Colors
const MD = {
    PRIMARY: '#1A73E8',
    ACCENT: '#FBBC04',
    SUCCESS: '#34A853',
    ERROR: '#EA4335',
    SURFACE: '#FFFFFF',
    BACKGROUND: '#F8F9FA',
    TEXT_PRIMARY: '#202124',
    TEXT_SECONDARY: '#5F6368',
    SKY: '#87CEEB',
    GRASS: '#90EE90',
    ROAD: '#505050'
};

// Agent Colors
const AGENT_COLORS = {
    'Alice': '#E91E63',
    'Bob': '#2196F3',
    'Charlie': '#FF9800',
    'Diana': '#9C27B0',
    'Eve': '#4CAF50',
    'Frank': '#F44336',
    'Grace': '#00BCD4'
};

// Location types and colors
const BUILDING_COLORS = {
    'campus': '#4285F4',
    'shopping': '#FBBC04',
    'park': '#34A853',
    'residential': '#EA4335',
    'dining': '#FF6F00',
    'recreation': '#9C27B0',
    'default': '#9AA0A6'
};

// Northridge, CA Locations
const LOCATIONS = [
    { name: 'CSUN Campus', type: 'campus', x: 2, y: 2 },
    { name: 'Northridge Mall', type: 'shopping', x: 8, y: 3 },
    { name: 'Devonshire Park', type: 'park', x: 5, y: 5 },
    { name: 'Lassen Apartments', type: 'residential', x: 3, y: 8 },
    { name: 'Reseda Park', type: 'park', x: 10, y: 6 },
    { name: 'Porter Ranch Cafe', type: 'dining', x: 7, y: 9 },
    { name: 'Balboa Sports', type: 'recreation', x: 9, y: 10 },
    { name: 'Granada Hills', type: 'residential', x: 1, y: 10 },
    { name: 'Northridge Library', type: 'campus', x: 6, y: 1 },
    { name: 'Fashion Center', type: 'shopping', x: 10, y: 2 }
];

// Agents
class Agent {
    constructor(name, occupation, personality) {
        this.name = name;
        this.occupation = occupation;
        this.personality = personality;
        this.currentLocation = LOCATIONS[Math.floor(Math.random() * LOCATIONS.length)];
        this.memory = [];
        this.interactionCount = 0;
        this.x = 0;
        this.y = 0;
        this.targetX = 0;
        this.targetY = 0;
        this.avatar = null;
    }
    
    move() {
        // Pick a new location based on personality
        const options = LOCATIONS.filter(loc => {
            if (this.personality === 'outgoing') return loc.type === 'shopping' || loc.type === 'dining';
            if (this.personality === 'studious') return loc.type === 'campus';
            if (this.personality === 'active') return loc.type === 'recreation' || loc.type === 'park';
            return true;
        });
        
        this.currentLocation = options.length > 0 
            ? options[Math.floor(Math.random() * options.length)]
            : LOCATIONS[Math.floor(Math.random() * LOCATIONS.length)];
    }
    
    interact(other) {
        this.interactionCount++;
        other.interactionCount++;
        
        const interaction = `${this.name} met ${other.name} at ${this.currentLocation.name}`;
        this.memory.push(interaction);
        other.memory.push(interaction);
        
        if (this.memory.length > 50) this.memory.shift();
        if (other.memory.length > 50) other.memory.shift();
        
        return interaction;
    }
    
    createAvatar(ctx) {
        const canvas = document.createElement('canvas');
        canvas.width = 56;
        canvas.height = 56;
        const c = canvas.getContext('2d');
        
        const color = AGENT_COLORS[this.name] || MD.PRIMARY;
        
        // Shadow
        c.fillStyle = 'rgba(0,0,0,0.3)';
        c.beginPath();
        c.ellipse(28, 52, 20, 4, 0, 0, Math.PI * 2);
        c.fill();
        
        // Body
        c.fillStyle = color;
        c.beginPath();
        c.ellipse(28, 35, 16, 14, 0, 0, Math.PI * 2);
        c.fill();
        c.strokeStyle = '#000';
        c.lineWidth = 2;
        c.stroke();
        
        // Head (skin tone)
        c.fillStyle = '#FFDCB1';
        c.beginPath();
        c.arc(28, 18, 10, 0, Math.PI * 2);
        c.fill();
        c.strokeStyle = '#000';
        c.lineWidth = 2;
        c.stroke();
        
        // Hair
        const hairColors = {
            'Teacher': '#654321',
            'Doctor': '#282828',
            'Artist': '#C86432',
            'Scientist': '#969696',
            'Chef': '#3C2415'
        };
        c.fillStyle = hairColors[this.occupation] || '#654321';
        c.beginPath();
        c.arc(28, 14, 10, Math.PI, Math.PI * 2);
        c.fill();
        
        // Eyes
        c.fillStyle = '#FFF';
        c.beginPath();
        c.arc(24, 17, 2, 0, Math.PI * 2);
        c.arc(32, 17, 2, 0, Math.PI * 2);
        c.fill();
        
        c.fillStyle = '#3264C8';
        c.beginPath();
        c.arc(24, 17, 1, 0, Math.PI * 2);
        c.arc(32, 17, 1, 0, Math.PI * 2);
        c.fill();
        
        // Smile
        c.strokeStyle = '#C85050';
        c.lineWidth = 1.5;
        c.beginPath();
        c.arc(28, 19, 4, 0, Math.PI);
        c.stroke();
        
        // Occupation accessories
        if (this.occupation === 'Teacher') {
            // Glasses
            c.strokeStyle = '#000';
            c.lineWidth = 2;
            c.beginPath();
            c.arc(24, 17, 3, 0, Math.PI * 2);
            c.arc(32, 17, 3, 0, Math.PI * 2);
            c.stroke();
            c.beginPath();
            c.moveTo(27, 17);
            c.lineTo(29, 17);
            c.stroke();
        } else if (this.occupation === 'Chef') {
            // Chef hat
            c.fillStyle = '#FFF';
            c.fillRect(20, 8, 16, 4);
            c.beginPath();
            c.arc(28, 8, 8, Math.PI, Math.PI * 2);
            c.fill();
            c.strokeStyle = '#000';
            c.lineWidth = 1.5;
            c.beginPath();
            c.arc(28, 8, 8, Math.PI, Math.PI * 2);
            c.stroke();
        }
        
        this.avatar = canvas;
        return canvas;
    }
}

// Simulation
class Simulation {
    constructor() {
        this.agents = [
            new Agent('Alice', 'Teacher', 'friendly'),
            new Agent('Bob', 'Writer', 'thoughtful'),
            new Agent('Charlie', 'Artist', 'creative'),
            new Agent('Diana', 'Doctor', 'caring'),
            new Agent('Eve', 'Scientist', 'curious'),
            new Agent('Frank', 'Chef', 'energetic'),
            new Agent('Grace', 'Designer', 'artistic')
        ];
        
        this.day = 1;
        this.events = [];
        this.totalInteractions = 0;
        
        // Create avatars
        const tempCanvas = document.createElement('canvas');
        const ctx = tempCanvas.getContext('2d');
        this.agents.forEach(agent => agent.createAvatar(ctx));
    }
    
    simulateDay() {
        this.events = [];
        
        // Each agent moves
        this.agents.forEach(agent => agent.move());
        
        // Random interactions
        for (let i = 0; i < 5; i++) {
            const a1 = this.agents[Math.floor(Math.random() * this.agents.length)];
            const a2 = this.agents[Math.floor(Math.random() * this.agents.length)];
            
            if (a1 !== a2 && a1.currentLocation === a2.currentLocation) {
                const event = a1.interact(a2);
                this.events.push(event);
                this.totalInteractions++;
            }
        }
        
        this.day++;
        return this.events;
    }
    
    reset() {
        this.day = 1;
        this.events = [];
        this.totalInteractions = 0;
        this.agents.forEach(agent => {
            agent.interactionCount = 0;
            agent.memory = [];
            agent.currentLocation = LOCATIONS[Math.floor(Math.random() * LOCATIONS.length)];
        });
    }
}

// Visual Effects
class Particle {
    constructor(x, y, color) {
        this.x = x;
        this.y = y;
        this.vx = (Math.random() - 0.5) * 4;
        this.vy = (Math.random() - 0.5) * 4 - 2;
        this.life = 60;
        this.color = color;
        this.size = Math.random() * 3 + 2;
    }
    
    update() {
        this.x += this.vx;
        this.y += this.vy;
        this.vy += 0.2; // gravity
        this.life--;
    }
    
    draw(ctx) {
        const alpha = this.life / 60;
        ctx.fillStyle = this.color + Math.floor(alpha * 255).toString(16).padStart(2, '0');
        ctx.beginPath();
        ctx.arc(this.x, this.y, this.size, 0, Math.PI * 2);
        ctx.fill();
    }
}

class Cloud {
    constructor(x, y, speed, size) {
        this.x = x;
        this.y = y;
        this.speed = speed;
        this.size = size;
    }
    
    update(width) {
        this.x += this.speed;
        if (this.x > width + 100) this.x = -100;
    }
    
    draw(ctx) {
        ctx.fillStyle = 'rgba(255, 255, 255, 0.7)';
        ctx.beginPath();
        ctx.arc(this.x, this.y, this.size * 0.3, 0, Math.PI * 2);
        ctx.arc(this.x + this.size * 0.3, this.y - this.size * 0.1, this.size * 0.4, 0, Math.PI * 2);
        ctx.arc(this.x + this.size * 0.6, this.y, this.size * 0.3, 0, Math.PI * 2);
        ctx.fill();
    }
}

class Car {
    constructor(x, y, direction, color) {
        this.x = x;
        this.y = y;
        this.direction = direction;
        this.color = color;
        this.speed = direction === 'horizontal' ? 2 : 1.5;
    }
    
    update(mapX, mapWidth, mapY, mapHeight) {
        if (this.direction === 'horizontal') {
            this.x += this.speed;
            if (this.x > mapX + mapWidth + 50) this.x = mapX - 50;
        } else {
            this.y += this.speed;
            if (this.y > mapY + mapHeight + 50) this.y = mapY - 50;
        }
    }
    
    draw(ctx) {
        ctx.save();
        if (this.direction === 'horizontal') {
            // Car body
            ctx.fillStyle = this.color;
            ctx.fillRect(this.x, this.y - 5, 40, 10);
            ctx.strokeStyle = '#000';
            ctx.strokeRect(this.x, this.y - 5, 40, 10);
            
            // Windows
            ctx.fillStyle = 'rgba(100, 150, 200, 0.8)';
            ctx.fillRect(this.x + 8, this.y - 3, 8, 6);
            ctx.fillRect(this.x + 24, this.y - 3, 8, 6);
            
            // Wheels
            ctx.fillStyle = '#282828';
            ctx.beginPath();
            ctx.arc(this.x + 10, this.y + 5, 4, 0, Math.PI * 2);
            ctx.arc(this.x + 30, this.y + 5, 4, 0, Math.PI * 2);
            ctx.fill();
        } else {
            // Vertical car
            ctx.fillStyle = this.color;
            ctx.fillRect(this.x - 5, this.y, 10, 40);
            ctx.strokeStyle = '#000';
            ctx.strokeRect(this.x - 5, this.y, 10, 40);
            
            // Windows
            ctx.fillStyle = 'rgba(100, 150, 200, 0.8)';
            ctx.fillRect(this.x - 3, this.y + 8, 6, 8);
            ctx.fillRect(this.x - 3, this.y + 24, 6, 8);
            
            // Wheels
            ctx.fillStyle = '#282828';
            ctx.beginPath();
            ctx.arc(this.x - 5, this.y + 10, 4, 0, Math.PI * 2);
            ctx.arc(this.x + 5, this.y + 10, 4, 0, Math.PI * 2);
            ctx.arc(this.x - 5, this.y + 30, 4, 0, Math.PI * 2);
            ctx.arc(this.x + 5, this.y + 30, 4, 0, Math.PI * 2);
            ctx.fill();
        }
        ctx.restore();
    }
}

class Tree {
    constructor(x, y) {
        this.x = x;
        this.y = y;
        this.sway = Math.random() * Math.PI * 2;
    }
    
    update() {
        this.sway += 0.02;
    }
    
    draw(ctx) {
        const swayOffset = Math.sin(this.sway) * 2;
        
        // Trunk
        ctx.fillStyle = '#654321';
        ctx.fillRect(this.x - 4 + swayOffset / 2, this.y - 20, 8, 20);
        
        // Foliage
        ctx.fillStyle = '#228B22';
        ctx.beginPath();
        ctx.arc(this.x + swayOffset, this.y - 28, 14, 0, Math.PI * 2);
        ctx.arc(this.x - 8 + swayOffset, this.y - 33, 12, 0, Math.PI * 2);
        ctx.arc(this.x + 8 + swayOffset, this.y - 33, 12, 0, Math.PI * 2);
        ctx.fill();
        
        // Highlights
        ctx.fillStyle = '#32B432';
        ctx.beginPath();
        ctx.arc(this.x - 3 + swayOffset, this.y - 36, 5, 0, Math.PI * 2);
        ctx.fill();
    }
}

// Main Renderer
class CityRenderer {
    constructor(canvas, simulation) {
        this.canvas = canvas;
        this.ctx = canvas.getContext('2d');
        this.simulation = simulation;
        this.isPlaying = false;
        this.frame = 0;
        
        // Map settings
        this.mapX = 550;
        this.mapY = 50;
        this.mapWidth = 700;
        this.mapHeight = 700;
        this.gridSize = 12;
        
        // Animations
        this.particles = [];
        this.clouds = Array(5).fill(0).map(() => 
            new Cloud(
                Math.random() * canvas.width,
                Math.random() * 100 + 50,
                Math.random() * 0.5 + 0.3,
                Math.random() * 30 + 40
            )
        );
        
        this.cars = [];
        this.spawnCars();
        
        this.trees = [];
        this.spawnTrees();
        
        this.initializeAgentPositions();
        
        // Animation loop
        this.animate = this.animate.bind(this);
        requestAnimationFrame(this.animate);
    }
    
    spawnCars() {
        const colors = ['#DC3232', '#3264C8', '#DCDC32', '#32DC64', '#B432B4'];
        
        for (let i = 0; i < 3; i++) {
            const y = this.mapY + Math.random() * this.mapHeight;
            this.cars.push(new Car(
                this.mapX + Math.random() * this.mapWidth,
                y,
                'horizontal',
                colors[Math.floor(Math.random() * colors.length)]
            ));
        }
        
        for (let i = 0; i < 3; i++) {
            const x = this.mapX + Math.random() * this.mapWidth;
            this.cars.push(new Car(
                x,
                this.mapY + Math.random() * this.mapHeight,
                'vertical',
                colors[Math.floor(Math.random() * colors.length)]
            ));
        }
    }
    
    spawnTrees() {
        for (let i = 0; i < 15; i++) {
            this.trees.push(new Tree(
                this.mapX + Math.random() * this.mapWidth,
                this.mapY + Math.random() * this.mapHeight
            ));
        }
    }
    
    initializeAgentPositions() {
        this.simulation.agents.forEach(agent => {
            const loc = agent.currentLocation;
            const cellW = this.mapWidth / this.gridSize;
            const cellH = this.mapHeight / this.gridSize;
            
            agent.x = this.mapX + loc.x * cellW + (Math.random() - 0.5) * 40;
            agent.y = this.mapY + loc.y * cellH + (Math.random() - 0.5) * 40;
            agent.targetX = agent.x;
            agent.targetY = agent.y;
        });
    }
    
    updateAgentPositions() {
        const cellW = this.mapWidth / this.gridSize;
        const cellH = this.mapHeight / this.gridSize;
        
        this.simulation.agents.forEach(agent => {
            const loc = agent.currentLocation;
            agent.targetX = this.mapX + loc.x * cellW + (Math.random() - 0.5) * 40;
            agent.targetY = this.mapY + loc.y * cellH + (Math.random() - 0.5) * 40;
        });
    }
    
    animate() {
        this.frame++;
        
        // Clear
        this.ctx.fillStyle = MD.SKY;
        this.ctx.fillRect(0, 0, this.canvas.width, this.canvas.height);
        
        // Update and draw clouds
        this.clouds.forEach(cloud => {
            cloud.update(this.canvas.width);
            cloud.draw(this.ctx);
        });
        
        // Draw map area
        this.ctx.fillStyle = MD.GRASS;
        this.ctx.fillRect(this.mapX, this.mapY, this.mapWidth, this.mapHeight);
        
        // Draw grid roads
        const cellW = this.mapWidth / this.gridSize;
        const cellH = this.mapHeight / this.gridSize;
        
        this.ctx.strokeStyle = MD.ROAD;
        this.ctx.lineWidth = 12;
        
        // Horizontal roads
        for (let i = 0; i <= this.gridSize; i++) {
            const y = this.mapY + i * cellH;
            this.ctx.beginPath();
            this.ctx.moveTo(this.mapX, y);
            this.ctx.lineTo(this.mapX + this.mapWidth, y);
            this.ctx.stroke();
            
            // Yellow lines
            if (i > 0 && i < this.gridSize) {
                this.ctx.strokeStyle = MD.ACCENT;
                this.ctx.lineWidth = 3;
                this.ctx.setLineDash([15, 15]);
                this.ctx.beginPath();
                this.ctx.moveTo(this.mapX, y);
                this.ctx.lineTo(this.mapX + this.mapWidth, y);
                this.ctx.stroke();
                this.ctx.setLineDash([]);
                this.ctx.strokeStyle = MD.ROAD;
                this.ctx.lineWidth = 12;
            }
        }
        
        // Vertical roads
        for (let i = 0; i <= this.gridSize; i++) {
            const x = this.mapX + i * cellW;
            this.ctx.beginPath();
            this.ctx.moveTo(x, this.mapY);
            this.ctx.lineTo(x, this.mapY + this.mapHeight);
            this.ctx.stroke();
            
            // Yellow lines
            if (i > 0 && i < this.gridSize) {
                this.ctx.strokeStyle = MD.ACCENT;
                this.ctx.lineWidth = 3;
                this.ctx.setLineDash([15, 15]);
                this.ctx.beginPath();
                this.ctx.moveTo(x, this.mapY);
                this.ctx.lineTo(x, this.mapY + this.mapHeight);
                this.ctx.stroke();
                this.ctx.setLineDash([]);
                this.ctx.strokeStyle = MD.ROAD;
                this.ctx.lineWidth = 12;
            }
        }
        
        // Update and draw cars
        this.cars.forEach(car => {
            car.update(this.mapX, this.mapWidth, this.mapY, this.mapHeight);
            car.draw(this.ctx);
        });
        
        // Update and draw trees
        this.trees.forEach(tree => {
            tree.update();
            tree.draw(this.ctx);
        });
        
        // Draw buildings
        LOCATIONS.forEach(loc => {
            const lx = this.mapX + loc.x * cellW;
            const ly = this.mapY + loc.y * cellH;
            const bw = cellW * 0.7;
            const bh = cellH * 0.7;
            
            // Shadow
            this.ctx.fillStyle = 'rgba(0,0,0,0.2)';
            this.ctx.fillRect(lx - bw/2 + 8, ly - bh/2 + 8, bw, bh);
            
            // Building
            const color = BUILDING_COLORS[loc.type] || BUILDING_COLORS.default;
            const gradient = this.ctx.createLinearGradient(lx - bw/2, ly - bh/2, lx - bw/2, ly + bh/2);
            gradient.addColorStop(0, color);
            gradient.addColorStop(1, this.darken(color, 0.3));
            
            this.ctx.fillStyle = gradient;
            this.ctx.fillRect(lx - bw/2, ly - bh/2, bw, bh);
            
            this.ctx.strokeStyle = MD.SURFACE;
            this.ctx.lineWidth = 3;
            this.ctx.strokeRect(lx - bw/2, ly - bh/2, bw, bh);
            
            // Windows
            for (let wx = 0; wx < 3; wx++) {
                for (let wy = 0; wy < 3; wy++) {
                    const lit = Math.random() > 0.3;
                    this.ctx.fillStyle = lit ? '#FFFFC8' : '#6478AA';
                    this.ctx.fillRect(
                        lx - bw/2 + 15 + wx * 20,
                        ly - bh/2 + 15 + wy * 20,
                        8, 8
                    );
                }
            }
            
            // Name
            this.ctx.fillStyle = MD.TEXT_PRIMARY;
            this.ctx.font = 'bold 11px sans-serif';
            this.ctx.textAlign = 'center';
            this.ctx.fillText(loc.name.split(' ')[0], lx, ly + bh/2 + 20);
        });
        
        // Update agent positions smoothly
        this.simulation.agents.forEach(agent => {
            const dx = agent.targetX - agent.x;
            const dy = agent.targetY - agent.y;
            agent.x += dx * 0.1;
            agent.y += dy * 0.1;
            
            // Draw agent
            if (agent.avatar) {
                const bounce = Math.sin(this.frame * 0.1) * 3;
                this.ctx.drawImage(agent.avatar, agent.x - 28, agent.y - 28 + bounce);
            }
        });
        
        // Update and draw particles
        this.particles = this.particles.filter(p => p.life > 0);
        this.particles.forEach(p => {
            p.update();
            p.draw(this.ctx);
        });
        
        // Sidebar
        this.drawSidebar();
        
        requestAnimationFrame(this.animate);
    }
    
    drawSidebar() {
        const w = 500;
        const h = this.canvas.height;
        
        // Background
        this.ctx.fillStyle = 'rgba(255, 255, 255, 0.98)';
        this.ctx.fillRect(0, 0, w, h);
        this.ctx.strokeStyle = '#e0e0e0';
        this.ctx.lineWidth = 1;
        this.ctx.strokeRect(w, 0, 1, h);
        
        // Agents list
        this.ctx.fillStyle = MD.TEXT_PRIMARY;
        this.ctx.font = 'bold 18px sans-serif';
        this.ctx.textAlign = 'left';
        this.ctx.fillText('👥 Agents', 20, 40);
        
        let y = 70;
        this.simulation.agents.forEach(agent => {
            const color = AGENT_COLORS[agent.name] || MD.PRIMARY;
            
            // Agent circle
            this.ctx.fillStyle = color;
            this.ctx.beginPath();
            this.ctx.arc(40, y, 15, 0, Math.PI * 2);
            this.ctx.fill();
            
            // Info
            this.ctx.fillStyle = MD.TEXT_PRIMARY;
            this.ctx.font = 'bold 14px sans-serif';
            this.ctx.fillText(agent.name, 65, y - 5);
            
            this.ctx.fillStyle = MD.TEXT_SECONDARY;
            this.ctx.font = '12px sans-serif';
            this.ctx.fillText(`${agent.personality} ${agent.occupation}`, 65, y + 10);
            
            this.ctx.fillStyle = MD.PRIMARY;
            this.ctx.fillText(`📍 ${agent.currentLocation.name}`, 65, y + 25);
            
            y += 65;
        });
        
        // Stats
        y += 20;
        this.ctx.fillStyle = MD.TEXT_PRIMARY;
        this.ctx.font = 'bold 18px sans-serif';
        this.ctx.fillText('📊 Statistics', 20, y);
        
        y += 30;
        this.ctx.font = '14px sans-serif';
        this.ctx.fillStyle = MD.TEXT_SECONDARY;
        this.ctx.fillText(`Total Interactions: ${this.simulation.totalInteractions}`, 20, y);
        y += 25;
        this.ctx.fillText(`Avg per Day: ${(this.simulation.totalInteractions / this.simulation.day).toFixed(1)}`, 20, y);
        y += 25;
        this.ctx.fillText(`Agents: ${this.simulation.agents.length}`, 20, y);
        y += 25;
        this.ctx.fillText(`Locations: ${LOCATIONS.length}`, 20, y);
        
        // Recent events
        y += 40;
        this.ctx.fillStyle = MD.TEXT_PRIMARY;
        this.ctx.font = 'bold 18px sans-serif';
        this.ctx.fillText('📝 Recent Events', 20, y);
        
        y += 25;
        this.ctx.font = '12px sans-serif';
        this.ctx.fillStyle = MD.TEXT_SECONDARY;
        
        const recentEvents = this.simulation.events.slice(-10).reverse();
        recentEvents.forEach((event, i) => {
            if (y < h - 30) {
                this.ctx.fillText(`• ${event}`, 20, y);
                y += 20;
            }
        });
    }
    
    darken(hex, amount) {
        const num = parseInt(hex.slice(1), 16);
        const r = Math.max(0, ((num >> 16) & 0xff) * (1 - amount));
        const g = Math.max(0, ((num >> 8) & 0xff) * (1 - amount));
        const b = Math.max(0, (num & 0xff) * (1 - amount));
        return `#${((1 << 24) + (r << 16) + (g << 8) + b).toString(16).slice(1)}`;
    }
    
    simulateStep() {
        this.simulation.simulateDay();
        this.updateAgentPositions();
        
        // Add celebration particles
        this.simulation.agents.forEach(agent => {
            if (Math.random() > 0.5) {
                const color = AGENT_COLORS[agent.name] || MD.PRIMARY;
                for (let i = 0; i < 8; i++) {
                    this.particles.push(new Particle(agent.x, agent.y, color));
                }
            }
        });
    }
}

// Initialize
let simulation, renderer;

window.addEventListener('load', () => {
    const canvas = document.getElementById('cityCanvas');
    const loading = document.getElementById('loading');
    
    // Set canvas size
    canvas.width = 1600;
    canvas.height = 900;
    
    // Initialize
    simulation = new Simulation();
    renderer = new CityRenderer(canvas, simulation);
    
    // Hide loading
    setTimeout(() => {
        loading.style.display = 'none';
    }, 500);
    
    // Controls
    const playBtn = document.getElementById('playBtn');
    const stepBtn = document.getElementById('stepBtn');
    const resetBtn = document.getElementById('resetBtn');
    const dayCount = document.getElementById('dayCount');
    const playIcon = document.getElementById('playIcon');
    const playText = document.getElementById('playText');
    
    let autoPlayInterval = null;
    
    playBtn.addEventListener('click', () => {
        renderer.isPlaying = !renderer.isPlaying;
        
        if (renderer.isPlaying) {
            playIcon.textContent = '⏸';
            playText.textContent = 'Pause';
            autoPlayInterval = setInterval(() => {
                renderer.simulateStep();
                dayCount.textContent = simulation.day;
            }, 2000);
        } else {
            playIcon.textContent = '▶';
            playText.textContent = 'Play';
            clearInterval(autoPlayInterval);
        }
    });
    
    stepBtn.addEventListener('click', () => {
        renderer.simulateStep();
        dayCount.textContent = simulation.day;
    });
    
    resetBtn.addEventListener('click', () => {
        simulation.reset();
        renderer.initializeAgentPositions();
        dayCount.textContent = simulation.day;
        
        if (renderer.isPlaying) {
            playBtn.click();
        }
    });
});
