import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';

// Material Design Colors
const MD = {
    PRIMARY: 0x1A73E8,
    ACCENT: 0xFBBC04,
    SUCCESS: 0x34A853,
    ERROR: 0xEA4335,
    SKY: 0x87CEEB,
    GRASS: 0x4CAF50,
    ROAD: 0x505050
};

// Agent Colors
const AGENT_COLORS = {
    'Alice': 0xE91E63,
    'Bob': 0x2196F3,
    'Charlie': 0xFF9800,
    'Diana': 0x9C27B0,
    'Eve': 0x4CAF50,
    'Frank': 0xF44336,
    'Grace': 0x00BCD4
};

// Building Colors
const BUILDING_COLORS = {
    'campus': 0x4285F4,
    'shopping': 0xFBBC04,
    'park': 0x34A853,
    'residential': 0xEA4335,
    'dining': 0xFF6F00,
    'recreation': 0x9C27B0,
    'default': 0x9AA0A6
};

// Northridge Locations (using 3D coordinates now)
const LOCATIONS = [
    { name: 'CSUN Campus', type: 'campus', x: 2, z: 2, height: 8 },
    { name: 'Northridge Mall', type: 'shopping', x: 8, z: 3, height: 6 },
    { name: 'Devonshire Park', type: 'park', x: 5, z: 5, height: 2 },
    { name: 'Lassen Apartments', type: 'residential', x: 3, z: 8, height: 12 },
    { name: 'Reseda Park', type: 'park', x: 10, z: 6, height: 2 },
    { name: 'Porter Ranch Cafe', type: 'dining', x: 7, z: 9, height: 4 },
    { name: 'Balboa Sports', type: 'recreation', x: 9, z: 10, height: 5 },
    { name: 'Granada Hills', type: 'residential', x: 1, z: 10, height: 10 },
    { name: 'Northridge Library', type: 'campus', x: 6, z: 1, height: 7 },
    { name: 'Fashion Center', type: 'shopping', x: 10, z: 2, height: 6 }
];

// Agent class
class Agent {
    constructor(name, occupation, personality, scene) {
        this.name = name;
        this.occupation = occupation;
        this.personality = personality;
        this.currentLocation = LOCATIONS[Math.floor(Math.random() * LOCATIONS.length)];
        this.memory = [];
        this.interactionCount = 0;
        this.scene = scene;
        this.currentActivity = `Arrived at ${this.currentLocation.name}`;
        this.activityTimeout = null;
        
        // 3D position
        this.position = new THREE.Vector3();
        this.targetPosition = new THREE.Vector3();
        
        // Create 3D mesh
        this.createMesh();
        this.updatePosition();
        this.createActivityBubble();
    }
    
    createMesh() {
        // Create a realistic 3D person
        const group = new THREE.Group();
        
        const color = AGENT_COLORS[this.name] || MD.PRIMARY;
        const skinColor = 0xFFDCB1;
        
        // Legs
        const legGeometry = new THREE.CylinderGeometry(0.12, 0.1, 0.7, 12);
        const legMaterial = new THREE.MeshPhongMaterial({ color: 0x2C3E50, shininess: 10 });
        
        const leftLeg = new THREE.Mesh(legGeometry, legMaterial);
        leftLeg.position.set(-0.15, 0.35, 0);
        leftLeg.castShadow = true;
        group.add(leftLeg);
        
        const rightLeg = new THREE.Mesh(legGeometry, legMaterial);
        rightLeg.position.set(0.15, 0.35, 0);
        rightLeg.castShadow = true;
        group.add(rightLeg);
        
        // Torso
        const torsoGeometry = new THREE.CylinderGeometry(0.35, 0.3, 0.9, 16);
        const torsoMaterial = new THREE.MeshPhongMaterial({ 
            color: color,
            shininess: 30
        });
        const torso = new THREE.Mesh(torsoGeometry, torsoMaterial);
        torso.position.y = 1.15;
        torso.castShadow = true;
        group.add(torso);
        
        // Arms
        const armGeometry = new THREE.CylinderGeometry(0.08, 0.07, 0.7, 10);
        const armMaterial = new THREE.MeshPhongMaterial({ color: color, shininess: 20 });
        
        const leftArm = new THREE.Mesh(armGeometry, armMaterial);
        leftArm.position.set(-0.45, 1.1, 0);
        leftArm.rotation.z = 0.3;
        leftArm.castShadow = true;
        group.add(leftArm);
        
        const rightArm = new THREE.Mesh(armGeometry, armMaterial);
        rightArm.position.set(0.45, 1.1, 0);
        rightArm.rotation.z = -0.3;
        rightArm.castShadow = true;
        group.add(rightArm);
        
        // Neck
        const neckGeometry = new THREE.CylinderGeometry(0.12, 0.13, 0.15, 12);
        const neckMaterial = new THREE.MeshPhongMaterial({ color: skinColor, shininess: 15 });
        const neck = new THREE.Mesh(neckGeometry, neckMaterial);
        neck.position.y = 1.68;
        neck.castShadow = true;
        group.add(neck);
        
        // Head (more realistic proportions)
        const headGeometry = new THREE.SphereGeometry(0.28, 20, 20);
        const headMaterial = new THREE.MeshPhongMaterial({ 
            color: skinColor,
            shininess: 20
        });
        const head = new THREE.Mesh(headGeometry, headMaterial);
        head.position.y = 1.95;
        head.scale.set(1, 1.1, 1);
        head.castShadow = true;
        group.add(head);
        
        // Hair
        const hairGeometry = new THREE.SphereGeometry(0.3, 16, 16, 0, Math.PI * 2, 0, Math.PI / 2);
        const hairColors = [0x2C1810, 0x6B4423, 0xE5C8A8, 0x1C1C1C];
        const hairMaterial = new THREE.MeshPhongMaterial({ 
            color: hairColors[Math.floor(Math.random() * hairColors.length)],
            shininess: 50
        });
        const hair = new THREE.Mesh(hairGeometry, hairMaterial);
        hair.position.y = 2.05;
        hair.castShadow = true;
        group.add(hair);
        
        // Eyes (realistic with whites and pupils)
        const eyeWhiteGeometry = new THREE.SphereGeometry(0.06, 10, 10);
        const eyeWhiteMaterial = new THREE.MeshPhongMaterial({ color: 0xFFFFFF, shininess: 50 });
        
        const leftEyeWhite = new THREE.Mesh(eyeWhiteGeometry, eyeWhiteMaterial);
        leftEyeWhite.position.set(-0.12, 1.95, 0.22);
        group.add(leftEyeWhite);
        
        const rightEyeWhite = new THREE.Mesh(eyeWhiteGeometry, eyeWhiteMaterial);
        rightEyeWhite.position.set(0.12, 1.95, 0.22);
        group.add(rightEyeWhite);
        
        const pupilGeometry = new THREE.SphereGeometry(0.03, 8, 8);
        const pupilMaterial = new THREE.MeshPhongMaterial({ color: 0x1A1A1A });
        
        const leftPupil = new THREE.Mesh(pupilGeometry, pupilMaterial);
        leftPupil.position.set(-0.12, 1.95, 0.27);
        group.add(leftPupil);
        
        const rightPupil = new THREE.Mesh(pupilGeometry, pupilMaterial);
        rightPupil.position.set(0.12, 1.95, 0.27);
        group.add(rightPupil);
        
        // Nose
        const noseGeometry = new THREE.ConeGeometry(0.05, 0.1, 4);
        const noseMaterial = new THREE.MeshPhongMaterial({ color: 0xFFCCA8, shininess: 10 });
        const nose = new THREE.Mesh(noseGeometry, noseMaterial);
        nose.position.set(0, 1.88, 0.28);
        nose.rotation.x = Math.PI / 2;
        group.add(nose);
        
        // Name label (sprite)
        const canvas = document.createElement('canvas');
        canvas.width = 256;
        canvas.height = 64;
        const ctx = canvas.getContext('2d');
        ctx.fillStyle = 'rgba(255, 255, 255, 0.9)';
        ctx.fillRect(0, 0, 256, 64);
        ctx.fillStyle = '#1A73E8';
        ctx.font = 'bold 24px Arial';
        ctx.textAlign = 'center';
        ctx.fillText(this.name, 128, 40);
        
        const texture = new THREE.CanvasTexture(canvas);
        const spriteMaterial = new THREE.SpriteMaterial({ map: texture });
        const sprite = new THREE.Sprite(spriteMaterial);
        sprite.scale.set(2, 0.5, 1);
        sprite.position.y = 2;
        group.add(sprite);
        
        this.mesh = group;
        this.scene.add(this.mesh);
    }
    
    createActivityBubble() {
        // Activity text bubble
        const canvas = document.createElement('canvas');
        canvas.width = 512;
        canvas.height = 128;
        const ctx = canvas.getContext('2d');
        
        // Draw speech bubble background
        ctx.fillStyle = 'rgba(255, 255, 255, 0.95)';
        ctx.strokeStyle = '#1A73E8';
        ctx.lineWidth = 4;
        
        // Rounded rectangle
        const x = 10, y = 10, width = 492, height = 90, radius = 15;
        ctx.beginPath();
        ctx.moveTo(x + radius, y);
        ctx.lineTo(x + width - radius, y);
        ctx.quadraticCurveTo(x + width, y, x + width, y + radius);
        ctx.lineTo(x + width, y + height - radius);
        ctx.quadraticCurveTo(x + width, y + height, x + width - radius, y + height);
        ctx.lineTo(x + radius, y + height);
        ctx.quadraticCurveTo(x, y + height, x, y + height - radius);
        ctx.lineTo(x, y + radius);
        ctx.quadraticCurveTo(x, y, x + radius, y);
        ctx.closePath();
        ctx.fill();
        ctx.stroke();
        
        // Add emoji and text
        ctx.font = 'bold 32px Arial';
        ctx.textAlign = 'left';
        ctx.fillStyle = '#1A73E8';
        ctx.fillText('💭', 20, 65);
        
        ctx.font = '28px Arial';
        ctx.fillStyle = '#333';
        ctx.fillText(this.currentActivity, 70, 65);
        
        const texture = new THREE.CanvasTexture(canvas);
        const spriteMaterial = new THREE.SpriteMaterial({ 
            map: texture,
            transparent: true,
            opacity: 0.95
        });
        this.activitySprite = new THREE.Sprite(spriteMaterial);
        this.activitySprite.scale.set(8, 2, 1);
        this.activitySprite.position.y = 3.5;
        this.mesh.add(this.activitySprite);
    }
    
    updateActivityBubble(activity) {
        this.currentActivity = activity;
        
        // Recreate the canvas with new text
        const canvas = document.createElement('canvas');
        canvas.width = 512;
        canvas.height = 128;
        const ctx = canvas.getContext('2d');
        
        // Draw speech bubble background
        ctx.fillStyle = 'rgba(255, 255, 255, 0.95)';
        ctx.strokeStyle = '#1A73E8';
        ctx.lineWidth = 4;
        
        const x = 10, y = 10, width = 492, height = 90, radius = 15;
        ctx.beginPath();
        ctx.moveTo(x + radius, y);
        ctx.lineTo(x + width - radius, y);
        ctx.quadraticCurveTo(x + width, y, x + width, y + radius);
        ctx.lineTo(x + width, y + height - radius);
        ctx.quadraticCurveTo(x + width, y + height, x + width - radius, y + height);
        ctx.lineTo(x + radius, y + height);
        ctx.quadraticCurveTo(x, y + height, x, y + height - radius);
        ctx.lineTo(x, y + radius);
        ctx.quadraticCurveTo(x, y, x + radius, y);
        ctx.closePath();
        ctx.fill();
        ctx.stroke();
        
        // Choose emoji based on activity
        let emoji = '💭';
        if (activity.includes('Walking')) emoji = '🚶';
        else if (activity.includes('Shopping') || activity.includes('Mall')) emoji = '🛍️';
        else if (activity.includes('Cafe') || activity.includes('dining')) emoji = '☕';
        else if (activity.includes('Park')) emoji = '🌳';
        else if (activity.includes('Campus') || activity.includes('Library')) emoji = '📚';
        else if (activity.includes('Sports') || activity.includes('recreation')) emoji = '⚽';
        else if (activity.includes('met') || activity.includes('talking')) emoji = '💬';
        
        ctx.font = 'bold 32px Arial';
        ctx.textAlign = 'left';
        ctx.fillStyle = '#1A73E8';
        ctx.fillText(emoji, 20, 65);
        
        // Wrap text if too long
        ctx.font = '24px Arial';
        ctx.fillStyle = '#333';
        const maxWidth = 400;
        if (ctx.measureText(activity).width > maxWidth) {
            const words = activity.split(' ');
            let line = '';
            let y = 50;
            for (let word of words) {
                const testLine = line + word + ' ';
                if (ctx.measureText(testLine).width > maxWidth && line !== '') {
                    ctx.fillText(line, 70, y);
                    line = word + ' ';
                    y += 30;
                } else {
                    line = testLine;
                }
            }
            ctx.fillText(line, 70, y);
        } else {
            ctx.fillText(activity, 70, 65);
        }
        
        const texture = new THREE.CanvasTexture(canvas);
        this.activitySprite.material.map = texture;
        this.activitySprite.material.needsUpdate = true;
        
        // Make bubble more visible temporarily
        this.activitySprite.material.opacity = 1.0;
        clearTimeout(this.activityTimeout);
        this.activityTimeout = setTimeout(() => {
            if (this.activitySprite) {
                this.activitySprite.material.opacity = 0.85;
            }
        }, 3000);
    }
    
    updatePosition() {
        const loc = this.currentLocation;
        const gridSize = 12;
        const cellSize = 10;
        
        this.targetPosition.set(
            (loc.x - gridSize / 2) * cellSize + (Math.random() - 0.5) * 3,
            0.1,
            (loc.z - gridSize / 2) * cellSize + (Math.random() - 0.5) * 3
        );
    }
    
    update() {
        // Smooth movement towards target
        const wasMoving = this.position.distanceTo(this.targetPosition) > 0.1;
        const isMoving = this.position.distanceTo(this.targetPosition) > 0.1;
        this.position.lerp(this.targetPosition, isMoving ? 0.05 : 0.01);
        this.mesh.position.copy(this.position);
        
        // Update activity when arriving at destination
        if (wasMoving && !isMoving && this.currentActivity.includes('Walking')) {
            const activities = {
                'campus': ['Studying', 'Attending class', 'Reading'],
                'shopping': ['Shopping', 'Window shopping', 'Looking around'],
                'park': ['Relaxing', 'Enjoying nature', 'Taking a walk'],
                'residential': ['At home', 'Resting'],
                'dining': ['Having coffee', 'Eating lunch', 'Getting food'],
                'recreation': ['Playing sports', 'Exercising', 'Working out']
            };
            const typeActivities = activities[this.currentLocation.type] || ['Visiting'];
            const activity = typeActivities[Math.floor(Math.random() * typeActivities.length)];
            this.updateActivityBubble(`${activity} at ${this.currentLocation.name}`);
        }
        
        // Walking animation
        const time = Date.now() * 0.005;
        if (isMoving) {
            // Bob up and down while walking
            this.mesh.position.y = this.position.y + Math.abs(Math.sin(time * 3)) * 0.08;
            
            // Swing arms
            const leftArm = this.mesh.children[2];
            const rightArm = this.mesh.children[3];
            if (leftArm && rightArm) {
                leftArm.rotation.x = Math.sin(time * 3) * 0.5;
                rightArm.rotation.x = Math.sin(time * 3 + Math.PI) * 0.5;
            }
            
            // Swing legs
            const leftLeg = this.mesh.children[0];
            const rightLeg = this.mesh.children[1];
            if (leftLeg && rightLeg) {
                leftLeg.rotation.x = Math.sin(time * 3) * 0.3;
                rightLeg.rotation.x = Math.sin(time * 3 + Math.PI) * 0.3;
            }
        } else {
            // Idle breathing animation
            this.mesh.position.y = this.position.y + Math.sin(time) * 0.02;
        }
        
        // Rotate to face movement direction
        if (isMoving) {
            const angle = Math.atan2(
                this.targetPosition.x - this.position.x,
                this.targetPosition.z - this.position.z
            );
            this.mesh.rotation.y = angle;
        }
    }
    
    move() {
        const options = LOCATIONS.filter(loc => {
            if (this.personality === 'outgoing') return loc.type === 'shopping' || loc.type === 'dining';
            if (this.personality === 'studious') return loc.type === 'campus';
            if (this.personality === 'active') return loc.type === 'recreation' || loc.type === 'park';
            return true;
        });
        
        this.currentLocation = options.length > 0 
            ? options[Math.floor(Math.random() * options.length)]
            : LOCATIONS[Math.floor(Math.random() * LOCATIONS.length)];
        
        this.updatePosition();
        this.updateActivityBubble(`Walking to ${this.currentLocation.name}`);
    }
    
    interact(other) {
        this.interactionCount++;
        other.interactionCount++;
        
        const interaction = `${this.name} met ${other.name} at ${this.currentLocation.name}`;
        this.memory.push(interaction);
        other.memory.push(interaction);
        
        // Show interaction activity
        this.updateActivityBubble(`Talking with ${other.name}`);
        other.updateActivityBubble(`Talking with ${this.name}`);
        
        if (this.memory.length > 50) this.memory.shift();
        if (other.memory.length > 50) other.memory.shift();
        
        return interaction;
    }
}

// Car class
class Car {
    constructor(scene, lane) {
        this.scene = scene;
        this.lane = lane; // 0-3 for different roads
        this.position = new THREE.Vector3();
        this.speed = 0.1 + Math.random() * 0.05;
        this.createMesh();
        this.setInitialPosition();
    }
    
    createMesh() {
        const group = new THREE.Group();
        const carColors = [0xE53935, 0x1E88E5, 0xFFB300, 0x43A047, 0x8E24AA, 0x00ACC1];
        const color = carColors[Math.floor(Math.random() * carColors.length)];
        
        // Car body
        const bodyGeometry = new THREE.BoxGeometry(1.8, 0.6, 3.5);
        const bodyMaterial = new THREE.MeshPhongMaterial({ color: color, shininess: 80 });
        const body = new THREE.Mesh(bodyGeometry, bodyMaterial);
        body.position.y = 0.5;
        body.castShadow = true;
        group.add(body);
        
        // Car roof/cabin
        const cabinGeometry = new THREE.BoxGeometry(1.6, 0.5, 2);
        const cabin = new THREE.Mesh(cabinGeometry, bodyMaterial);
        cabin.position.set(0, 1.05, -0.2);
        cabin.castShadow = true;
        group.add(cabin);
        
        // Windshield
        const glassGeometry = new THREE.BoxGeometry(1.55, 0.45, 0.1);
        const glassMaterial = new THREE.MeshPhongMaterial({ 
            color: 0x4FC3F7, 
            transparent: true, 
            opacity: 0.5,
            shininess: 100
        });
        const windshield = new THREE.Mesh(glassGeometry, glassMaterial);
        windshield.position.set(0, 1.05, 0.75);
        group.add(windshield);
        
        // Wheels
        const wheelGeometry = new THREE.CylinderGeometry(0.3, 0.3, 0.2, 16);
        const wheelMaterial = new THREE.MeshPhongMaterial({ color: 0x212121 });
        
        const wheelPositions = [
            [-0.9, 0.3, 1.2],   // front left
            [0.9, 0.3, 1.2],    // front right
            [-0.9, 0.3, -1.2],  // back left
            [0.9, 0.3, -1.2]    // back right
        ];
        
        wheelPositions.forEach(pos => {
            const wheel = new THREE.Mesh(wheelGeometry, wheelMaterial);
            wheel.rotation.z = Math.PI / 2;
            wheel.position.set(pos[0], pos[1], pos[2]);
            wheel.castShadow = true;
            group.add(wheel);
        });
        
        // Headlights
        const lightGeometry = new THREE.CircleGeometry(0.15, 16);
        const lightMaterial = new THREE.MeshBasicMaterial({ color: 0xFFFFAA });
        
        const leftLight = new THREE.Mesh(lightGeometry, lightMaterial);
        leftLight.position.set(-0.6, 0.5, 1.76);
        group.add(leftLight);
        
        const rightLight = new THREE.Mesh(lightGeometry, lightMaterial);
        rightLight.position.set(0.6, 0.5, 1.76);
        group.add(rightLight);
        
        this.mesh = group;
        this.scene.add(this.mesh);
    }
    
    setInitialPosition() {
        const gridSize = 12;
        const cellSize = 10;
        
        if (this.lane === 0) { // horizontal, top
            this.position.set(-60, 0.2, 20);
            this.mesh.rotation.y = Math.PI / 2;
            this.direction = new THREE.Vector3(1, 0, 0);
        } else if (this.lane === 1) { // horizontal, bottom
            this.position.set(60, 0.2, -20);
            this.mesh.rotation.y = -Math.PI / 2;
            this.direction = new THREE.Vector3(-1, 0, 0);
        } else if (this.lane === 2) { // vertical, left
            this.position.set(-20, 0.2, -60);
            this.mesh.rotation.y = 0;
            this.direction = new THREE.Vector3(0, 0, 1);
        } else { // vertical, right
            this.position.set(20, 0.2, 60);
            this.mesh.rotation.y = Math.PI;
            this.direction = new THREE.Vector3(0, 0, -1);
        }
        
        this.mesh.position.copy(this.position);
    }
    
    update() {
        // Move car
        this.position.add(this.direction.clone().multiplyScalar(this.speed));
        this.mesh.position.copy(this.position);
        
        // Rotate wheels
        const wheels = [this.mesh.children[2], this.mesh.children[3], this.mesh.children[4], this.mesh.children[5]];
        wheels.forEach(wheel => {
            if (wheel) wheel.rotation.x += this.speed * 0.5;
        });
        
        // Reset position if out of bounds
        if (Math.abs(this.position.x) > 70 || Math.abs(this.position.z) > 70) {
            this.setInitialPosition();
        }
    }
}

// Simulation class
class Simulation {
    constructor(scene) {
        this.scene = scene;
        this.agents = [
            new Agent('Alice', 'Teacher', 'friendly', scene),
            new Agent('Bob', 'Writer', 'thoughtful', scene),
            new Agent('Charlie', 'Artist', 'creative', scene),
            new Agent('Diana', 'Doctor', 'caring', scene),
            new Agent('Eve', 'Scientist', 'curious', scene),
            new Agent('Frank', 'Chef', 'energetic', scene),
            new Agent('Grace', 'Designer', 'artistic', scene)
        ];
        
        // Add cars
        this.cars = [];
        for (let i = 0; i < 12; i++) {
            this.cars.push(new Car(scene, i % 4));
        }
        
        this.day = 1;
        this.events = [];
        this.totalInteractions = 0;
    }
    
    simulateDay() {
        this.events = [];
        
        this.agents.forEach(agent => agent.move());
        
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
    
    update() {
        this.agents.forEach(agent => agent.update());
        this.cars.forEach(car => car.update());
    }
    
    reset() {
        this.day = 1;
        this.events = [];
        this.totalInteractions = 0;
        this.agents.forEach(agent => {
            agent.interactionCount = 0;
            agent.memory = [];
            agent.currentLocation = LOCATIONS[Math.floor(Math.random() * LOCATIONS.length)];
            agent.updatePosition();
        });
    }
}

// 3D City Renderer
class City3D {
    constructor() {
        this.container = document.getElementById('container');
        this.canvas = document.getElementById('cityCanvas');
        
        this.init();
        this.createLights();
        this.createCity();
        this.createEnvironment();
        
        this.simulation = new Simulation(this.scene);
        
        this.animate = this.animate.bind(this);
        this.onWindowResize = this.onWindowResize.bind(this);
        
        window.addEventListener('resize', this.onWindowResize);
        
        this.animate();
        
        // Hide loading
        setTimeout(() => {
            document.getElementById('loading').style.display = 'none';
        }, 1000);
    }
    
    init() {
        // Scene
        this.scene = new THREE.Scene();
        this.scene.background = new THREE.Color(MD.SKY);
        this.scene.fog = new THREE.Fog(MD.SKY, 50, 200);
        
        // Camera
        this.camera = new THREE.PerspectiveCamera(
            60,
            window.innerWidth / window.innerHeight,
            0.1,
            1000
        );
        this.camera.position.set(40, 40, 40);
        this.camera.lookAt(0, 0, 0);
        
        // Renderer
        this.renderer = new THREE.WebGLRenderer({ 
            canvas: this.canvas,
            antialias: true,
            alpha: true
        });
        this.renderer.setSize(window.innerWidth, window.innerHeight);
        this.renderer.setPixelRatio(window.devicePixelRatio);
        this.renderer.shadowMap.enabled = true;
        this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
        
        // Controls
        this.controls = new OrbitControls(this.camera, this.renderer.domElement);
        this.controls.enableDamping = true;
        this.controls.dampingFactor = 0.05;
        this.controls.maxPolarAngle = Math.PI / 2.2;
        this.controls.minDistance = 20;
        this.controls.maxDistance = 100;
    }
    
    createLights() {
        // Ambient light
        const ambient = new THREE.AmbientLight(0xffffff, 0.6);
        this.scene.add(ambient);
        
        // Directional light (sun)
        const sun = new THREE.DirectionalLight(0xffffff, 0.8);
        sun.position.set(50, 80, 30);
        sun.castShadow = true;
        sun.shadow.mapSize.width = 2048;
        sun.shadow.mapSize.height = 2048;
        sun.shadow.camera.left = -80;
        sun.shadow.camera.right = 80;
        sun.shadow.camera.top = 80;
        sun.shadow.camera.bottom = -80;
        this.scene.add(sun);
        
        // Hemisphere light for natural sky lighting
        const hemiLight = new THREE.HemisphereLight(0x87CEEB, 0x4CAF50, 0.4);
        this.scene.add(hemiLight);
    }
    
    createCity() {
        const gridSize = 12;
        const cellSize = 10;
        
        // Ground plane
        const groundGeometry = new THREE.PlaneGeometry(gridSize * cellSize, gridSize * cellSize);
        const groundMaterial = new THREE.MeshPhongMaterial({ 
            color: MD.GRASS,
            shininess: 5
        });
        const ground = new THREE.Mesh(groundGeometry, groundMaterial);
        ground.rotation.x = -Math.PI / 2;
        ground.receiveShadow = true;
        this.scene.add(ground);
        
        // Roads (grid)
        const roadMaterial = new THREE.MeshPhongMaterial({ 
            color: MD.ROAD,
            shininess: 10
        });
        
        // Horizontal roads
        for (let i = 0; i <= gridSize; i++) {
            const roadGeometry = new THREE.BoxGeometry(gridSize * cellSize, 0.05, 1.5);
            const road = new THREE.Mesh(roadGeometry, roadMaterial);
            road.position.set(0, 0.03, (i - gridSize / 2) * cellSize);
            road.receiveShadow = true;
            this.scene.add(road);
            
            // Yellow lines
            if (i > 0 && i < gridSize) {
                const lineMaterial = new THREE.MeshBasicMaterial({ color: MD.ACCENT });
                const lineGeometry = new THREE.BoxGeometry(gridSize * cellSize, 0.06, 0.1);
                const line = new THREE.Mesh(lineGeometry, lineMaterial);
                line.position.set(0, 0.04, (i - gridSize / 2) * cellSize);
                this.scene.add(line);
            }
        }
        
        // Vertical roads
        for (let i = 0; i <= gridSize; i++) {
            const roadGeometry = new THREE.BoxGeometry(1.5, 0.05, gridSize * cellSize);
            const road = new THREE.Mesh(roadGeometry, roadMaterial);
            road.position.set((i - gridSize / 2) * cellSize, 0.03, 0);
            road.receiveShadow = true;
            this.scene.add(road);
            
            // Yellow lines
            if (i > 0 && i < gridSize) {
                const lineMaterial = new THREE.MeshBasicMaterial({ color: MD.ACCENT });
                const lineGeometry = new THREE.BoxGeometry(0.1, 0.06, gridSize * cellSize);
                const line = new THREE.Mesh(lineGeometry, lineMaterial);
                line.position.set((i - gridSize / 2) * cellSize, 0.04, 0);
                this.scene.add(line);
            }
        }
        
        // Buildings
        LOCATIONS.forEach(loc => {
            const x = (loc.x - gridSize / 2) * cellSize;
            const z = (loc.z - gridSize / 2) * cellSize;
            const height = loc.height;
            
            const buildingGeometry = new THREE.BoxGeometry(6, height, 6);
            const buildingMaterial = new THREE.MeshPhongMaterial({ 
                color: BUILDING_COLORS[loc.type] || BUILDING_COLORS.default,
                shininess: 30
            });
            const building = new THREE.Mesh(buildingGeometry, buildingMaterial);
            building.position.set(x, height / 2, z);
            building.castShadow = true;
            building.receiveShadow = true;
            this.scene.add(building);
            
            // Windows
            const windowMaterial = new THREE.MeshBasicMaterial({ 
                color: 0xFFFFCC,
                transparent: true,
                opacity: 0.8
            });
            
            // Front windows
            for (let wx = 0; wx < 3; wx++) {
                for (let wy = 0; wy < Math.floor(height / 2); wy++) {
                    if (Math.random() > 0.3) {
                        const windowGeometry = new THREE.PlaneGeometry(0.6, 0.8);
                        const window = new THREE.Mesh(windowGeometry, windowMaterial);
                        window.position.set(
                            x - 1.5 + wx * 1.5,
                            wy * 2 + 1,
                            z + 3.01
                        );
                        this.scene.add(window);
                    }
                }
            }
            
            // Name label
            const canvas = document.createElement('canvas');
            canvas.width = 512;
            canvas.height = 128;
            const ctx = canvas.getContext('2d');
            ctx.fillStyle = 'rgba(255, 255, 255, 0.95)';
            ctx.fillRect(0, 0, 512, 128);
            ctx.fillStyle = '#1A73E8';
            ctx.font = 'bold 40px Arial';
            ctx.textAlign = 'center';
            ctx.fillText(loc.name, 256, 80);
            
            const texture = new THREE.CanvasTexture(canvas);
            const spriteMaterial = new THREE.SpriteMaterial({ map: texture });
            const sprite = new THREE.Sprite(spriteMaterial);
            sprite.scale.set(8, 2, 1);
            sprite.position.set(x, height + 2, z);
            this.scene.add(sprite);
        });
    }
    
    createEnvironment() {
        // Trees
        for (let i = 0; i < 20; i++) {
            const x = (Math.random() - 0.5) * 100;
            const z = (Math.random() - 0.5) * 100;
            
            // Skip if too close to roads
            if (Math.abs(x % 10) < 2 || Math.abs(z % 10) < 2) continue;
            
            this.createTree(x, z);
        }
        
        // Clouds (3D)
        for (let i = 0; i < 10; i++) {
            this.createCloud(
                (Math.random() - 0.5) * 150,
                20 + Math.random() * 20,
                (Math.random() - 0.5) * 150
            );
        }
    }
    
    createTree(x, z) {
        const group = new THREE.Group();
        
        // Trunk
        const trunkGeometry = new THREE.CylinderGeometry(0.2, 0.3, 2, 8);
        const trunkMaterial = new THREE.MeshPhongMaterial({ color: 0x654321 });
        const trunk = new THREE.Mesh(trunkGeometry, trunkMaterial);
        trunk.position.y = 1;
        trunk.castShadow = true;
        group.add(trunk);
        
        // Foliage
        const foliageGeometry = new THREE.SphereGeometry(1.5, 8, 8);
        const foliageMaterial = new THREE.MeshPhongMaterial({ 
            color: 0x228B22,
            shininess: 10
        });
        const foliage = new THREE.Mesh(foliageGeometry, foliageMaterial);
        foliage.position.y = 3;
        foliage.castShadow = true;
        group.add(foliage);
        
        group.position.set(x, 0, z);
        this.scene.add(group);
    }
    
    createCloud(x, y, z) {
        const group = new THREE.Group();
        const cloudMaterial = new THREE.MeshPhongMaterial({ 
            color: 0xFFFFFF,
            transparent: true,
            opacity: 0.7
        });
        
        // Multiple spheres for cloud shape
        for (let i = 0; i < 5; i++) {
            const size = 2 + Math.random() * 2;
            const cloudGeometry = new THREE.SphereGeometry(size, 8, 8);
            const cloudPart = new THREE.Mesh(cloudGeometry, cloudMaterial);
            cloudPart.position.set(
                (Math.random() - 0.5) * 6,
                (Math.random() - 0.5) * 2,
                (Math.random() - 0.5) * 6
            );
            group.add(cloudPart);
        }
        
        group.position.set(x, y, z);
        this.scene.add(group);
    }
    
    onWindowResize() {
        this.camera.aspect = window.innerWidth / window.innerHeight;
        this.camera.updateProjectionMatrix();
        this.renderer.setSize(window.innerWidth, window.innerHeight);
    }
    
    animate() {
        requestAnimationFrame(this.animate);
        
        this.controls.update();
        this.simulation.update();
        
        this.renderer.render(this.scene, this.camera);
    }
    
    simulateStep() {
        this.simulation.simulateDay();
        this.updateUI();
    }
    
    reset() {
        this.simulation.reset();
        this.updateUI();
    }
    
    updateUI() {
        document.getElementById('dayCount').textContent = this.simulation.day;
        document.getElementById('totalInteractions').textContent = this.simulation.totalInteractions;
        document.getElementById('avgPerDay').textContent = 
            (this.simulation.totalInteractions / this.simulation.day).toFixed(1);
    }
}

// Initialize
let city;
let autoPlayInterval = null;

window.addEventListener('load', () => {
    city = new City3D();
    
    // Controls
    const playBtn = document.getElementById('playBtn');
    const stepBtn = document.getElementById('stepBtn');
    const resetBtn = document.getElementById('resetBtn');
    const playIcon = document.getElementById('playIcon');
    const playText = document.getElementById('playText');
    
    let isPlaying = false;
    
    playBtn.addEventListener('click', () => {
        isPlaying = !isPlaying;
        
        if (isPlaying) {
            playIcon.textContent = '⏸';
            playText.textContent = 'Pause';
            autoPlayInterval = setInterval(() => {
                city.simulateStep();
            }, 3000);
        } else {
            playIcon.textContent = '▶';
            playText.textContent = 'Play';
            clearInterval(autoPlayInterval);
        }
    });
    
    stepBtn.addEventListener('click', () => {
        city.simulateStep();
    });
    
    resetBtn.addEventListener('click', () => {
        city.reset();
        
        if (isPlaying) {
            playBtn.click();
        }
    });
});
