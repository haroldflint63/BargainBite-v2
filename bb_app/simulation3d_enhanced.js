/**
 * Enhanced Smallville-style 3D Simulation
 * Based on Stanford's Generative Agents Architecture
 * Production-grade implementation with modular design
 * 
 * @author BargainBite Team
 * @version 2.0.0
 */

import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';

//==============================================================================
// CONFIGURATION & CONSTANTS
//==============================================================================

const CONFIG = {
    // Memory Architecture
    MEMORY: {
        MAX_SIZE: 100,
        REFLECTION_THRESHOLD: 150,
        RECENCY_WEIGHT: 1.0,
        IMPORTANCE_WEIGHT: 1.0,
        RELEVANCE_WEIGHT: 1.0,
        RECENCY_DECAY: 0.99,
        RETENTION_DAYS: 30
    },
    
    // Agent Behavior
    AGENT: {
        VISION_RADIUS: 4,
        ATTENTION_BANDWIDTH: 3,
        PLANNING_HORIZON_HOURS: 24,
        INTERACTION_COOLDOWN: 5,
        REFLECTION_FREQUENCY: 3 * 60 // 3 hours in minutes
    },
    
    // Simulation
    SIMULATION: {
        TIME_SCALE: 1, // 1 second = 1 minute in simulation
        DAY_START_HOUR: 6,
        DAY_END_HOUR: 23
    }
};

const MD_COLORS = {
    PRIMARY: 0x1A73E8,
    ACCENT: 0xFBBC04,
    SUCCESS: 0x34A853,
    ERROR: 0xEA4335,
    SKY: 0x87CEEB,
    GRASS: 0x4CAF50,
    ROAD: 0x505050,
    WHITE: 0xFFFFFF
};

const AGENT_PROFILES = {
    'Alice': { color: 0xE91E63, occupation: 'Teacher', traits: ['friendly', 'organized', 'patient'] },
    'Bob': { color: 0x2196F3, occupation: 'Writer', traits: ['thoughtful', 'creative', 'introverted'] },
    'Charlie': { color: 0xFF9800, occupation: 'Artist', traits: ['creative', 'spontaneous', 'social'] },
    'Diana': { color: 0x9C27B0, occupation: 'Doctor', traits: ['caring', 'dedicated', 'analytical'] },
    'Eve': { color: 0x4CAF50, occupation: 'Scientist', traits: ['curious', 'methodical', 'innovative'] },
    'Frank': { color: 0xF44336, occupation: 'Chef', traits: ['energetic', 'passionate', 'perfectionist'] },
    'Grace': { color: 0x00BCD4, occupation: 'Designer', traits: ['artistic', 'detail-oriented', 'collaborative'] }
};

const LOCATIONS = [
    { id: 'loc_001', name: 'CSUN Campus', type: 'campus', x: 2, z: 2, height: 8, capacity: 50 },
    { id: 'loc_002', name: 'Northridge Mall', type: 'shopping', x: 8, z: 3, height: 6, capacity: 100 },
    { id: 'loc_003', name: 'Devonshire Park', type: 'park', x: 5, z: 5, height: 2, capacity: 30 },
    { id: 'loc_004', name: 'Lassen Apartments', type: 'residential', x: 3, z: 8, height: 12, capacity: 20 },
    { id: 'loc_005', name: 'Reseda Park', type: 'park', x: 10, z: 6, height: 2, capacity: 30 },
    { id: 'loc_006', name: 'Porter Ranch Cafe', type: 'dining', x: 7, z: 9, height: 4, capacity: 40 },
    { id: 'loc_007', name: 'Balboa Sports', type: 'recreation', x: 9, z: 10, height: 5, capacity: 60 },
    { id: 'loc_008', name: 'Granada Hills', type: 'residential', x: 1, z: 10, height: 10, capacity: 20 },
    { id: 'loc_009', name: 'Northridge Library', type: 'campus', x: 6, z: 1, height: 7, capacity: 40 },
    { id: 'loc_010', name: 'Fashion Center', type: 'shopping', x: 10, z: 2, height: 6, capacity: 80 }
];

//==============================================================================
// MEMORY SYSTEM - Based on Stanford's Associative Memory
//==============================================================================

class MemoryNode {
    constructor(type, content, importance, embedding = null) {
        this.id = `mem_${Date.now()}_${Math.random().toString(36).substr(2, 9)}`;
        this.type = type; // 'event', 'thought', 'conversation'
        this.content = content;
        this.importance = importance; // 1-10 scale (poignancy score)
        this.timestamp = Date.now();
        this.accessCount = 0;
        this.lastAccessed = Date.now();
        this.embedding = embedding;
        this.keywords = this.extractKeywords(content);
        this.expirationTime = Date.now() + (CONFIG.MEMORY.RETENTION_DAYS * 24 * 60 * 60 * 1000);
    }

    extractKeywords(content) {
        const stopWords = new Set(['a', 'an', 'the', 'is', 'at', 'in', 'on', 'to', 'with']);
        return content.toLowerCase()
            .split(/\W+/)
            .filter(word => word.length > 2 && !stopWords.has(word))
            .slice(0, 10);
    }

    getRecencyScore() {
        const hoursSinceCreation = (Date.now() - this.timestamp) / (1000 * 60 * 60);
        return Math.exp(-hoursSinceCreation * (1 - CONFIG.MEMORY.RECENCY_DECAY));
    }

    access() {
        this.accessCount++;
        this.lastAccessed = Date.now();
    }

    isExpired() {
        return Date.now() > this.expirationTime;
    }
}

class AssociativeMemory {
    constructor(agentName) {
        this.agentName = agentName;
        this.memories = [];
        this.importanceTrigger = CONFIG.MEMORY.REFLECTION_THRESHOLD;
        this.importanceAccumulator = 0;
    }

    addMemory(type, content, importance) {
        const memory = new MemoryNode(type, content, importance);
        this.memories.push(memory);
        this.importanceAccumulator += importance;

        // Cleanup expired memories
        this.memories = this.memories.filter(m => !m.isExpired());

        // Limit memory size
        if (this.memories.length > CONFIG.MEMORY.MAX_SIZE) {
            this.memories.sort((a, b) => a.importance - b.importance);
            this.memories.shift();
        }

        return memory;
    }

    retrieve(query, topK = 5) {
        return this.memories
            .map(memory => ({
                memory,
                score: this.calculateRetrievalScore(memory, query)
            }))
            .sort((a, b) => b.score - a.score)
            .slice(0, topK)
            .map(item => item.memory);
    }

    calculateRetrievalScore(memory, query) {
        const recency = memory.getRecencyScore();
        const importance = memory.importance / 10;
        const relevance = this.calculateRelevance(memory, query);

        return (
            CONFIG.MEMORY.RECENCY_WEIGHT * recency +
            CONFIG.MEMORY.IMPORTANCE_WEIGHT * importance +
            CONFIG.MEMORY.RELEVANCE_WEIGHT * relevance
        );
    }

    calculateRelevance(memory, query) {
        const queryWords = new Set(query.toLowerCase().split(/\W+/));
        const matches = memory.keywords.filter(kw => queryWords.has(kw)).length;
        return matches / Math.max(memory.keywords.length, queryWords.size || 1);
    }

    shouldReflect() {
        return this.importanceAccumulator >= this.importanceTrigger;
    }

    reflect() {
        if (!this.shouldReflect()) return [];

        // Generate insights from recent important memories
        const recentMemories = this.memories
            .sort((a, b) => b.timestamp - a.timestamp)
            .slice(0, 20);

        const insights = this.generateInsights(recentMemories);
        this.importanceAccumulator = 0;

        return insights;
    }

    generateInsights(memories) {
        const insights = [];
        const themes = this.identifyThemes(memories);

        themes.forEach(theme => {
            const insight = `Reflecting on ${theme.topic}: ${theme.pattern}`;
            insights.push(this.addMemory('thought', insight, 7));
        });

        return insights;
    }

    identifyThemes(memories) {
        const wordFrequency = new Map();

        memories.forEach(mem => {
            mem.keywords.forEach(kw => {
                wordFrequency.set(kw, (wordFrequency.get(kw) || 0) + 1);
            });
        });

        const topWords = Array.from(wordFrequency.entries())
            .sort((a, b) => b[1] - a[1])
            .slice(0, 3);

        return topWords.map(([word, count]) => ({
            topic: word,
            pattern: `noticed ${count} related experiences`
        }));
    }

    getRecentEvents(count = 10) {
        return this.memories
            .filter(m => m.type === 'event')
            .sort((a, b) => b.timestamp - a.timestamp)
            .slice(0, count);
    }

    getConversationHistory(otherAgent, count = 5) {
        return this.memories
            .filter(m => 
                m.type === 'conversation' && 
                m.content.includes(otherAgent)
            )
            .sort((a, b) => b.timestamp - a.timestamp)
            .slice(0, count);
    }
}

//==============================================================================
// PLANNING SYSTEM - Daily and Hourly Planning
//==============================================================================

class PlanningModule {
    constructor(agent) {
        this.agent = agent;
        this.dailyPlan = [];
        this.currentPlan = null;
        this.planIndex = 0;
    }

    generateDailyPlan(date) {
        const profile = AGENT_PROFILES[this.agent.name];
        const plans = [];

        // Morning routine
        plans.push({
            time: 7,
            duration: 60,
            activity: 'Wake up and morning routine',
            location: this.getHomeLocation(),
            importance: 5
        });

        // Occupation-based activities
        const workActivities = this.getOccupationActivities(profile.occupation);
        plans.push(...workActivities);

        // Social/leisure activities based on traits
        if (profile.traits.includes('social') || profile.traits.includes('friendly')) {
            plans.push({
                time: 12,
                duration: 60,
                activity: 'Meet friends for lunch',
                location: this.getLocationByType('dining'),
                importance: 6
            });
        }

        // Evening routine
        plans.push({
            time: 22,
            duration: 120,
            activity: 'Evening routine and sleep',
            location: this.getHomeLocation(),
            importance: 7
        });

        this.dailyPlan = plans.sort((a, b) => a.time - b.time);
        return this.dailyPlan;
    }

    getOccupationActivities(occupation) {
        const activities = {
            'Teacher': [
                { time: 9, duration: 180, activity: 'Teach classes', location: this.getLocationByType('campus'), importance: 8 },
                { time: 15, duration: 120, activity: 'Grade papers', location: this.getLocationByType('campus'), importance: 6 }
            ],
            'Writer': [
                { time: 10, duration: 240, activity: 'Writing session', location: this.getLocationByType('park'), importance: 8 },
                { time: 16, duration: 60, activity: 'Research at library', location: this.getLocationByType('campus'), importance: 6 }
            ],
            'Artist': [
                { time: 10, duration: 180, activity: 'Create artwork', location: this.getLocationByType('park'), importance: 8 },
                { time: 15, duration: 120, activity: 'Gallery visit', location: this.getLocationByType('shopping'), importance: 6 }
            ],
            'Doctor': [
                { time: 8, duration: 240, activity: 'Patient consultations', location: this.getLocationByType('campus'), importance: 9 },
                { time: 14, duration: 120, activity: 'Medical research', location: this.getLocationByType('campus'), importance: 7 }
            ],
            'Scientist': [
                { time: 9, duration: 240, activity: 'Laboratory work', location: this.getLocationByType('campus'), importance: 9 },
                { time: 16, duration: 90, activity: 'Research documentation', location: this.getLocationByType('campus'), importance: 7 }
            ],
            'Chef': [
                { time: 11, duration: 180, activity: 'Prepare meals', location: this.getLocationByType('dining'), importance: 8 },
                { time: 18, duration: 120, activity: 'Evening service', location: this.getLocationByType('dining'), importance: 8 }
            ],
            'Designer': [
                { time: 9, duration: 240, activity: 'Design work', location: this.getLocationByType('shopping'), importance: 8 },
                { time: 16, duration: 90, activity: 'Client meetings', location: this.getLocationByType('shopping'), importance: 7 }
            ]
        };

        return activities[occupation] || [];
    }

    getHomeLocation() {
        return LOCATIONS.find(loc => loc.type === 'residential') || LOCATIONS[0];
    }

    getLocationByType(type) {
        const locs = LOCATIONS.filter(loc => loc.type === type);
        return locs[Math.floor(Math.random() * locs.length)] || LOCATIONS[0];
    }

    getCurrentActivity(currentHour) {
        const currentPlan = this.dailyPlan.find((plan, index) => {
            const nextPlan = this.dailyPlan[index + 1];
            return currentHour >= plan.time && (!nextPlan || currentHour < nextPlan.time);
        });

        return currentPlan || this.dailyPlan[this.dailyPlan.length - 1];
    }

    updatePlan(newActivity) {
        this.currentPlan = newActivity;
    }
}

//==============================================================================
// AGENT CLASS - Enhanced with Memory and Planning
//==============================================================================

class GenerativeAgent {
    constructor(name, scene) {
        this.name = name;
        this.profile = AGENT_PROFILES[name];
        this.scene = scene;
        
        // Core modules
        this.memory = new AssociativeMemory(name);
        this.planner = new PlanningModule(this);
        
        // State
        this.currentLocation = LOCATIONS[Math.floor(Math.random() * LOCATIONS.length)];
        this.currentActivity = null;
        this.interactionCooldowns = new Map();
        this.lastReflectionTime = Date.now();
        
        // 3D representation
        this.position = new THREE.Vector3();
        this.targetPosition = new THREE.Vector3();
        this.createMesh();
        this.updatePosition();
        this.createActivityBubble();

        // Initialize with background
        this.initializeBackground();
    }

    initializeBackground() {
        const background = `${this.name} is a ${this.profile.occupation} who is ${this.profile.traits.join(', ')}.`;
        this.memory.addMemory('thought', background, 8);
        
        // Generate initial daily plan
        this.planner.generateDailyPlan(new Date());
    }

    perceive(allAgents) {
        const perceived = [];
        const nearbyAgents = allAgents.filter(agent => {
            if (agent === this) return false;
            const distance = this.position.distanceTo(agent.position);
            return distance < CONFIG.AGENT.VISION_RADIUS;
        });

        nearbyAgents.forEach(agent => {
            const event = `Observed ${agent.name} ${agent.currentActivity || 'nearby'} at ${this.currentLocation.name}`;
            const importance = this.calculateImportance(event);
            this.memory.addMemory('event', event, importance);
            perceived.push({ agent, event });
        });

        return perceived;
    }

    calculateImportance(event) {
        let importance = 5; // base importance

        // Increase for social interactions
        if (event.includes('met') || event.includes('talking')) importance += 2;
        
        // Increase for occupation-related events
        if (event.toLowerCase().includes(this.profile.occupation.toLowerCase())) importance += 2;
        
        // Increase for trait-related events
        this.profile.traits.forEach(trait => {
            if (event.toLowerCase().includes(trait.toLowerCase())) importance += 1;
        });

        return Math.min(10, importance);
    }

    plan(currentTime) {
        const currentHour = currentTime.getHours();
        const activity = this.planner.getCurrentActivity(currentHour);

        if (activity && activity.location !== this.currentLocation) {
            this.moveTo(activity.location);
            this.currentActivity = activity.activity;
            this.updateActivityBubble(`${activity.activity}`);
            
            const event = `Starting: ${activity.activity} at ${activity.location.name}`;
            this.memory.addMemory('event', event, activity.importance);
        }
    }

    interact(otherAgent) {
        // Check cooldown
        const cooldown = this.interactionCooldowns.get(otherAgent.name) || 0;
        if (cooldown > 0) return null;

        // Retrieve relevant memories
        const myMemories = this.memory.getConversationHistory(otherAgent.name, 3);
        const context = myMemories.map(m => m.content).join('. ');

        // Generate conversation
        const conversation = this.generateConversation(otherAgent, context);
        
        // Record conversation
        const importance = 7;
        this.memory.addMemory('conversation', `Talked with ${otherAgent.name}: ${conversation}`, importance);
        otherAgent.memory.addMemory('conversation', `Talked with ${this.name}: ${conversation}`, importance);

        // Set cooldown
        this.interactionCooldowns.set(otherAgent.name, CONFIG.AGENT.INTERACTION_COOLDOWN);
        otherAgent.interactionCooldowns.set(this.name, CONFIG.AGENT.INTERACTION_COOLDOWN);

        // Update UI
        this.updateActivityBubble(`Talking with ${otherAgent.name}`);
        otherAgent.updateActivityBubble(`Talking with ${this.name}`);

        return conversation;
    }

    generateConversation(otherAgent, context) {
        const topics = [
            `discussed their work as a ${this.profile.occupation}`,
            `talked about their day`,
            `shared thoughts about ${this.currentLocation.name}`,
            `discussed common interests`,
            `made plans to meet again`
        ];

        return topics[Math.floor(Math.random() * topics.length)];
    }

    reflect() {
        const timeSinceLastReflection = Date.now() - this.lastReflectionTime;
        const shouldReflect = 
            this.memory.shouldReflect() || 
            timeSinceLastReflection > (CONFIG.AGENT.REFLECTION_FREQUENCY * 60 * 1000);

        if (shouldReflect) {
            const insights = this.memory.reflect();
            insights.forEach(insight => {
                console.log(`${this.name} reflects: ${insight.content}`);
            });
            this.lastReflectionTime = Date.now();
        }
    }

    update(deltaTime, allAgents, currentTime) {
        // Reduce interaction cooldowns
        for (let [name, cooldown] of this.interactionCooldowns) {
            if (cooldown > 0) {
                this.interactionCooldowns.set(name, cooldown - deltaTime);
            }
        }

        // Movement
        const distance = this.position.distanceTo(this.targetPosition);
        if (distance > 0.1) {
            this.position.lerp(this.targetPosition, 0.05);
            this.animateMovement();
        } else {
            this.animateIdle();
        }
        
        this.mesh.position.copy(this.position);

        // Rotate to face movement direction
        if (distance > 0.1) {
            const angle = Math.atan2(
                this.targetPosition.x - this.position.x,
                this.targetPosition.z - this.position.z
            );
            this.mesh.rotation.y = angle;
        }
    }

    moveTo(location) {
        this.currentLocation = location;
        this.updatePosition();
        const event = `Moving to ${location.name}`;
        this.memory.addMemory('event', event, 4);
    }

    updatePosition() {
        const gridSize = 12;
        const cellSize = 10;
        const loc = this.currentLocation;
        
        this.targetPosition.set(
            (loc.x - gridSize / 2) * cellSize + (Math.random() - 0.5) * 3,
            0.1,
            (loc.z - gridSize / 2) * cellSize + (Math.random() - 0.5) * 3
        );
    }

    // Visual methods remain similar to original implementation
    createMesh() {
        const group = new THREE.Group();
        const color = this.profile.color;
        const skinTones = [0xFFDCB1, 0xF1C27D, 0xE0AC69, 0xC68642, 0x8D5524];
        const skinColor = skinTones[Math.floor(Math.random() * skinTones.length)];

        // Feet
        const footGeometry = new THREE.BoxGeometry(0.22, 0.1, 0.35);
        const shoeMaterial = new THREE.MeshStandardMaterial({ color: 0x2C3E50, roughness: 0.8 });
        
        const leftFoot = new THREE.Mesh(footGeometry, shoeMaterial);
        leftFoot.position.set(-0.15, 0.05, 0.05);
        leftFoot.castShadow = true;
        group.add(leftFoot);
        
        const rightFoot = new THREE.Mesh(footGeometry, shoeMaterial);
        rightFoot.position.set(0.15, 0.05, 0.05);
        rightFoot.castShadow = true;
        group.add(rightFoot);

        // Legs
        const legGeometry = new THREE.CylinderGeometry(0.12, 0.1, 0.7, 12);
        const legMaterial = new THREE.MeshStandardMaterial({ color: 0x34495E, roughness: 0.7 });
        
        const leftLeg = new THREE.Mesh(legGeometry, legMaterial);
        leftLeg.position.set(-0.15, 0.4, 0);
        leftLeg.castShadow = true;
        group.add(leftLeg);
        
        const rightLeg = new THREE.Mesh(legGeometry, legMaterial);
        rightLeg.position.set(0.15, 0.4, 0);
        rightLeg.castShadow = true;
        group.add(rightLeg);

        // Torso
        const torsoGeometry = new THREE.CylinderGeometry(0.35, 0.3, 0.9, 16);
        const torsoMaterial = new THREE.MeshStandardMaterial({ 
            color, 
            roughness: 0.6,
            metalness: 0.1
        });
        const torso = new THREE.Mesh(torsoGeometry, torsoMaterial);
        torso.position.y = 1.15;
        torso.castShadow = true;
        group.add(torso);
        this.torso = torso;

        // Arms
        const armGeometry = new THREE.CylinderGeometry(0.08, 0.07, 0.7, 10);
        const armMaterial = new THREE.MeshStandardMaterial({ 
            color, 
            roughness: 0.6,
            metalness: 0.1
        });
        
        const leftArm = new THREE.Mesh(armGeometry, armMaterial);
        leftArm.position.set(-0.45, 1.1, 0);
        leftArm.rotation.z = 0.3;
        leftArm.castShadow = true;
        group.add(leftArm);
        this.leftArm = leftArm;
        
        const rightArm = new THREE.Mesh(armGeometry, armMaterial);
        rightArm.position.set(0.45, 1.1, 0);
        rightArm.rotation.z = -0.3;
        rightArm.castShadow = true;
        group.add(rightArm);
        this.rightArm = rightArm;

        // Hands
        const handGeometry = new THREE.SphereGeometry(0.08, 8, 8);
        const handMaterial = new THREE.MeshStandardMaterial({ color: skinColor, roughness: 0.8 });
        
        const leftHand = new THREE.Mesh(handGeometry, handMaterial);
        leftHand.position.set(-0.45, 0.7, 0);
        leftHand.castShadow = true;
        group.add(leftHand);
        this.leftHand = leftHand;
        
        const rightHand = new THREE.Mesh(handGeometry, handMaterial);
        rightHand.position.set(0.45, 0.7, 0);
        rightHand.castShadow = true;
        group.add(rightHand);
        this.rightHand = rightHand;

        // Neck
        const neckGeometry = new THREE.CylinderGeometry(0.12, 0.13, 0.2, 12);
        const neckMaterial = new THREE.MeshStandardMaterial({ color: skinColor, roughness: 0.7 });
        const neck = new THREE.Mesh(neckGeometry, neckMaterial);
        neck.position.y = 1.7;
        neck.castShadow = true;
        group.add(neck);

        // Head
        const headGeometry = new THREE.SphereGeometry(0.28, 24, 24);
        const headMaterial = new THREE.MeshStandardMaterial({ 
            color: skinColor, 
            roughness: 0.7,
            metalness: 0.05
        });
        const head = new THREE.Mesh(headGeometry, headMaterial);
        head.position.y = 2.0;
        head.scale.set(1, 1.1, 1);
        head.castShadow = true;
        group.add(head);
        this.head = head;

        // Hair
        const hairColors = [0x2C1810, 0x6B4423, 0xE5C8A8, 0x1C1C1C, 0xB55239];
        const hairColor = hairColors[Math.floor(Math.random() * hairColors.length)];
        const hairGeometry = new THREE.SphereGeometry(0.3, 16, 16, 0, Math.PI * 2, 0, Math.PI * 0.6);
        const hairMaterial = new THREE.MeshStandardMaterial({ color: hairColor, roughness: 0.9 });
        const hair = new THREE.Mesh(hairGeometry, hairMaterial);
        hair.position.y = 2.1;
        hair.castShadow = true;
        group.add(hair);

        // Eyes
        const eyeWhiteGeometry = new THREE.SphereGeometry(0.07, 12, 12);
        const eyeWhiteMaterial = new THREE.MeshStandardMaterial({ color: 0xFFFFFF, roughness: 0.3 });
        
        const leftEyeWhite = new THREE.Mesh(eyeWhiteGeometry, eyeWhiteMaterial);
        leftEyeWhite.position.set(-0.12, 2.0, 0.25);
        group.add(leftEyeWhite);
        
        const rightEyeWhite = new THREE.Mesh(eyeWhiteGeometry, eyeWhiteMaterial);
        rightEyeWhite.position.set(0.12, 2.0, 0.25);
        group.add(rightEyeWhite);
        
        // Pupils
        const eyeColors = [0x4A90E2, 0x7B68EE, 0x2E8B57, 0x8B4513];
        const eyeColor = eyeColors[Math.floor(Math.random() * eyeColors.length)];
        const pupilGeometry = new THREE.SphereGeometry(0.04, 10, 10);
        const pupilMaterial = new THREE.MeshStandardMaterial({ 
            color: eyeColor,
            emissive: eyeColor,
            emissiveIntensity: 0.1
        });
        
        const leftPupil = new THREE.Mesh(pupilGeometry, pupilMaterial);
        leftPupil.position.set(-0.12, 2.0, 0.3);
        group.add(leftPupil);
        this.leftPupil = leftPupil;
        
        const rightPupil = new THREE.Mesh(pupilGeometry, pupilMaterial);
        rightPupil.position.set(0.12, 2.0, 0.3);
        group.add(rightPupil);
        this.rightPupil = rightPupil;

        // Nose
        const noseGeometry = new THREE.ConeGeometry(0.05, 0.12, 4);
        const noseMaterial = new THREE.MeshStandardMaterial({ color: skinColor, roughness: 0.8 });
        const nose = new THREE.Mesh(noseGeometry, noseMaterial);
        nose.position.set(0, 1.92, 0.28);
        nose.rotation.x = Math.PI / 2;
        group.add(nose);

        // Mouth
        const mouthGeometry = new THREE.TorusGeometry(0.08, 0.02, 8, 16, Math.PI);
        const mouthMaterial = new THREE.MeshStandardMaterial({ color: 0xFF6B8A, roughness: 0.6 });
        const mouth = new THREE.Mesh(mouthGeometry, mouthMaterial);
        mouth.position.set(0, 1.85, 0.28);
        mouth.rotation.set(Math.PI, 0, 0);
        group.add(mouth);
        this.mouth = mouth;

        // Enhanced name badge
        const canvas = document.createElement('canvas');
        canvas.width = 512;
        canvas.height = 128;
        const ctx = canvas.getContext('2d');
        
        const gradient = ctx.createLinearGradient(0, 0, 512, 0);
        gradient.addColorStop(0, '#1A73E8');
        gradient.addColorStop(1, '#4285F4');
        ctx.fillStyle = gradient;
        ctx.fillRect(0, 0, 512, 128);
        
        ctx.strokeStyle = '#FFFFFF';
        ctx.lineWidth = 6;
        ctx.strokeRect(3, 3, 506, 122);
        
        ctx.fillStyle = '#FFFFFF';
        ctx.font = 'bold 48px Arial';
        ctx.textAlign = 'center';
        ctx.shadowColor = 'rgba(0,0,0,0.5)';
        ctx.shadowBlur = 4;
        ctx.fillText(this.name, 256, 70);
        
        ctx.font = '24px Arial';
        ctx.fillText(this.profile.occupation, 256, 105);
        
        const texture = new THREE.CanvasTexture(canvas);
        const spriteMaterial = new THREE.SpriteMaterial({ map: texture, transparent: true });
        const sprite = new THREE.Sprite(spriteMaterial);
        sprite.scale.set(3, 0.75, 1);
        sprite.position.y = 3;
        group.add(sprite);

        this.mesh = group;
        this.walkCycle = 0;
        this.blinkTimer = 0;
        this.scene.add(this.mesh);
    }

    createActivityBubble() {
        const canvas = document.createElement('canvas');
        canvas.width = 512;
        canvas.height = 128;
        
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
        
        this.updateActivityBubble('Thinking...');
    }

    updateActivityBubble(activity) {
        const canvas = document.createElement('canvas');
        canvas.width = 512;
        canvas.height = 128;
        const ctx = canvas.getContext('2d');
        
        // Background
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
        
        // Emoji
        const emoji = this.getActivityEmoji(activity);
        ctx.font = 'bold 32px Arial';
        ctx.fillStyle = '#1A73E8';
        ctx.fillText(emoji, 20, 65);
        
        // Text
        ctx.font = '24px Arial';
        ctx.fillStyle = '#333';
        ctx.fillText(activity, 70, 65);
        
        const texture = new THREE.CanvasTexture(canvas);
        this.activitySprite.material.map = texture;
        this.activitySprite.material.needsUpdate = true;
    }

    getActivityEmoji(activity) {
        if (activity.includes('Walking') || activity.includes('Moving')) return '🚶';
        if (activity.includes('Shopping') || activity.includes('Mall')) return '🛍️';
        if (activity.includes('Cafe') || activity.includes('dining') || activity.includes('meal')) return '☕';
        if (activity.includes('Park')) return '🌳';
        if (activity.includes('Campus') || activity.includes('Library') || activity.includes('class')) return '📚';
        if (activity.includes('Sports') || activity.includes('recreation')) return '⚽';
        if (activity.includes('Talking') || activity.includes('met')) return '💬';
        if (activity.includes('work') || activity.includes('writing') || activity.includes('research')) return '💼';
        if (activity.includes('sleep')) return '😴';
        return '💭';
    }

    animateMovement() {
        if (!this.mesh) return;
        
        const time = Date.now() * 0.001;
        this.walkCycle += 0.15;
        
        // Natural walking bob
        const bobHeight = Math.abs(Math.sin(this.walkCycle * 2)) * 0.1;
        this.mesh.position.y = this.position.y + bobHeight;
        
        // Arm swing (opposite to leg movement)
        if (this.leftArm && this.rightArm) {
            const armSwing = Math.sin(this.walkCycle) * 0.6;
            this.leftArm.rotation.x = armSwing;
            this.leftArm.rotation.z = 0.3 + Math.cos(this.walkCycle) * 0.1;
            
            this.rightArm.rotation.x = -armSwing;
            this.rightArm.rotation.z = -0.3 - Math.cos(this.walkCycle) * 0.1;
        }
        
        // Hand movement follows arms
        if (this.leftHand && this.rightHand) {
            const handSwing = Math.sin(this.walkCycle) * 0.35;
            this.leftHand.position.y = 0.7 + handSwing * 0.2;
            this.rightHand.position.y = 0.7 - handSwing * 0.2;
        }
        
        // Torso subtle lean
        if (this.torso) {
            this.torso.rotation.z = Math.sin(this.walkCycle) * 0.05;
            this.torso.rotation.x = 0.1; // Slight forward lean when walking
        }
        
        // Head movement - natural slight bobbing and looking around
        if (this.head) {
            this.head.rotation.y = Math.sin(time * 0.3) * 0.2;
            this.head.rotation.x = Math.sin(this.walkCycle * 0.5) * 0.05;
        }
        
        // Eye tracking - pupils follow direction
        if (this.leftPupil && this.rightPupil) {
            const lookX = Math.sin(time * 0.5) * 0.02;
            const lookY = Math.cos(time * 0.3) * 0.01;
            this.leftPupil.position.x = -0.12 + lookX;
            this.leftPupil.position.y = 2.0 + lookY;
            this.rightPupil.position.x = 0.12 + lookX;
            this.rightPupil.position.y = 2.0 + lookY;
        }
        
        // Mouth animation - subtle talking motion
        if (this.mouth) {
            this.mouth.rotation.x = Math.PI + Math.sin(time * 8) * 0.05;
        }
    }

    animateIdle() {
        if (!this.mesh) return;
        
        const time = Date.now() * 0.001;
        
        // Gentle breathing
        this.mesh.position.y = this.position.y + Math.sin(time * 1.5) * 0.03;
        
        // Torso breathing expansion
        if (this.torso) {
            const breathScale = 1 + Math.sin(time * 1.5) * 0.02;
            this.torso.scale.set(1, breathScale, 1);
            this.torso.rotation.x = 0; // Stand straight when idle
        }
        
        // Arm relaxation
        if (this.leftArm && this.rightArm) {
            this.leftArm.rotation.x = Math.sin(time * 0.5) * 0.05;
            this.rightArm.rotation.x = Math.sin(time * 0.5 + Math.PI) * 0.05;
        }
        
        // Natural head movement - looking around
        if (this.head) {
            this.head.rotation.y = Math.sin(time * 0.3) * 0.3;
            this.head.rotation.x = Math.sin(time * 0.2) * 0.1;
        }
        
        // Blinking animation
        this.blinkTimer += 0.016;
        if (this.blinkTimer > 3) { // Blink every ~3 seconds
            const blinkPhase = (this.blinkTimer - 3) * 20;
            if (blinkPhase < Math.PI) {
                const blinkScale = Math.max(0.1, 1 - Math.sin(blinkPhase) * 0.9);
                if (this.leftPupil && this.rightPupil) {
                    this.leftPupil.scale.y = blinkScale;
                    this.rightPupil.scale.y = blinkScale;
                }
            } else {
                if (this.leftPupil && this.rightPupil) {
                    this.leftPupil.scale.y = 1;
                    this.rightPupil.scale.y = 1;
                }
                this.blinkTimer = 0;
            }
        }
        
        // Subtle weight shifting
        if (this.mesh) {
            this.mesh.rotation.y = Math.sin(time * 0.2) * 0.05;
        }
        
        // Eye tracking - random gaze
        if (this.leftPupil && this.rightPupil) {
            const gazeX = Math.sin(time * 0.4) * 0.03;
            const gazeY = Math.cos(time * 0.3) * 0.02;
            this.leftPupil.position.x = -0.12 + gazeX;
            this.leftPupil.position.y = 2.0 + gazeY;
            this.rightPupil.position.x = 0.12 + gazeX;
            this.rightPupil.position.y = 2.0 + gazeY;
        }
    }
}

//==============================================================================
// SIMULATION CONTROLLER
//==============================================================================

class SmallvilleSimulation {
    constructor(scene) {
        this.scene = scene;
        this.agents = [];
        this.simulationTime = new Date(2026, 1, 14, 8, 0, 0); // Feb 14, 2026, 8:00 AM
        this.lastUpdateTime = Date.now();
        this.stats = {
            totalInteractions: 0,
            totalReflections: 0,
            totalEvents: 0
        };

        this.initialize();
    }

    initialize() {
        // Create agents
        Object.keys(AGENT_PROFILES).forEach(name => {
            const agent = new GenerativeAgent(name, this.scene);
            this.agents.push(agent);
        });

        console.log(`Initialized ${this.agents.length} generative agents`);
    }

    step() {
        const currentTime = Date.now();
        const deltaTime = (currentTime - this.lastUpdateTime) / 1000;
        this.lastUpdateTime = currentTime;

        // Advance simulation time (1 second = 1 minute)
        this.simulationTime = new Date(this.simulationTime.getTime() + deltaTime * 60 * 1000);

        // Update all agents
        this.agents.forEach(agent => {
            // Perceive environment
            const perceived = agent.perceive(this.agents);

            // Plan actions
            agent.plan(this.simulationTime);

            // Attempt interactions
            perceived.forEach(({ agent: otherAgent }) => {
                if (Math.random() < 0.1) { // 10% chance per frame
                    const conversation = agent.interact(otherAgent);
                    if (conversation) {
                        this.stats.totalInteractions++;
                    }
                }
            });

            // Reflect periodically
            agent.reflect();

            // Update visual state
            agent.update(deltaTime, this.agents, this.simulationTime);
        });

        this.updateUI();
    }

    updateUI() {
        // Update time display
        const timeElement = document.getElementById('simTime');
        if (timeElement) {
            timeElement.textContent = this.simulationTime.toLocaleTimeString('en-US', { 
                hour: '2-digit', 
                minute: '2-digit' 
            });
        }

        // Update interaction count
        const interactionElement = document.getElementById('interactionCount');
        if (interactionElement) {
            interactionElement.textContent = this.stats.totalInteractions;
        }

        // Update total memory count
        const memoryElement = document.getElementById('memoryCount');
        if (memoryElement) {
            const totalMemories = this.agents.reduce((sum, agent) => sum + agent.memory.memories.length, 0);
            memoryElement.textContent = totalMemories;
        }

        // Update agent list
        const agentListElement = document.getElementById('agentList');
        if (agentListElement) {
            agentListElement.innerHTML = this.agents.map(agent => {
                const activity = agent.currentActivity || 'Idle';
                const location = agent.currentLocation.name;
                return `
                    <div class="agent-item" data-agent="${agent.name}">
                        <div class="agent-name">${agent.name}</div>
                        <div class="agent-status">
                            ${activity}<br>
                            📍 ${location}
                        </div>
                    </div>
                `;
            }).join('');

            // Add click handlers for agent details
            agentListElement.querySelectorAll('.agent-item').forEach(item => {
                item.addEventListener('click', () => {
                    const agentName = item.getAttribute('data-agent');
                    this.showAgentDetails(agentName);
                });
            });
        }
    }

    showAgentDetails(agentName) {
        const summary = this.getAgentSummary(agentName);
        if (!summary) return;

        const memories = summary.recentMemories.slice(0, 5).join('\n• ');
        alert(`
👤 ${summary.name}
💼 ${summary.occupation}
✨ Traits: ${summary.traits.join(', ')}

📍 Location: ${summary.currentLocation}
🎯 Activity: ${summary.currentActivity || 'Idle'}

💭 Recent Memories:
• ${memories || 'No recent memories'}

🧠 Total Memories: ${summary.memoryCount}
        `.trim());
    }

    reset() {
        this.agents.forEach(agent => {
            if (agent.mesh) {
                this.scene.remove(agent.mesh);
            }
        });

        this.agents = [];
        this.simulationTime = new Date(2026, 1, 14, 8, 0, 0);
        this.stats = {
            totalInteractions: 0,
            totalReflections: 0,
            totalEvents: 0
        };

        this.initialize();
    }

    getAgentSummary(agentName) {
        const agent = this.agents.find(a => a.name === agentName);
        if (!agent) return null;

        return {
            name: agent.name,
            occupation: agent.profile.occupation,
            traits: agent.profile.traits,
            currentLocation: agent.currentLocation.name,
            currentActivity: agent.currentActivity,
            recentMemories: agent.memory.getRecentEvents(5).map(m => m.content),
            memoryCount: agent.memory.memories.length
        };
    }
}

//==============================================================================
// MAIN 3D SCENE
//==============================================================================

class City3D {
    constructor() {
        this.isPlaying = false;
        this.setupRenderer();
        this.setupScene();
        this.setupCamera();
        this.setupLights();
        this.setupEnvironment();
        
        this.simulation = new SmallvilleSimulation(this.scene);
        
        this.animate();
        this.setupEventListeners();
    }

    setupRenderer() {
        const container = document.getElementById('container');
        this.renderer = new THREE.WebGLRenderer({ 
            antialias: true,
            alpha: true,
            powerPreference: 'high-performance'
        });
        this.renderer.setSize(window.innerWidth, window.innerHeight);
        this.renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
        this.renderer.shadowMap.enabled = true;
        this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
        this.renderer.outputEncoding = THREE.sRGBEncoding;
        this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
        this.renderer.toneMappingExposure = 1.2;
        container.appendChild(this.renderer.domElement);
    }

    setupScene() {
        this.scene = new THREE.Scene();
        
        // Better sky with gradient effect
        const skyColor = 0x87CEEB;
        this.scene.background = new THREE.Color(skyColor);
        this.scene.fog = new THREE.FogExp2(skyColor, 0.003);
    }

    setupCamera() {
        this.camera = new THREE.PerspectiveCamera(
            75,
            window.innerWidth / window.innerHeight,
            0.1,
            1000
        );
        this.camera.position.set(50, 50, 50);
        this.camera.lookAt(0, 0, 0);

        this.controls = new OrbitControls(this.camera, this.renderer.domElement);
        this.controls.enableDamping = true;
        this.controls.dampingFactor = 0.05;
        this.controls.maxPolarAngle = Math.PI / 2.1;
    }

    setupLights() {
        // Ambient light for base illumination
        const ambientLight = new THREE.AmbientLight(0xffffff, 0.5);
        this.scene.add(ambientLight);

        // Main sun light with warm tone
        const sunLight = new THREE.DirectionalLight(0xfff4e6, 1.2);
        sunLight.position.set(60, 80, 40);
        sunLight.castShadow = true;
        sunLight.shadow.mapSize.width = 4096;
        sunLight.shadow.mapSize.height = 4096;
        sunLight.shadow.camera.near = 0.5;
        sunLight.shadow.camera.far = 500;
        sunLight.shadow.camera.left = -100;
        sunLight.shadow.camera.right = 100;
        sunLight.shadow.camera.top = 100;
        sunLight.shadow.camera.bottom = -100;
        sunLight.shadow.bias = -0.0001;
        sunLight.shadow.radius = 2;
        this.scene.add(sunLight);

        // Hemisphere light for natural sky lighting
        const hemisphereLight = new THREE.HemisphereLight(0x87CEEB, 0x8B7355, 0.6);
        this.scene.add(hemisphereLight);

        // Warm fill light
        const fillLight = new THREE.DirectionalLight(0xffd7a3, 0.3);
        fillLight.position.set(-50, 30, -50);
        this.scene.add(fillLight);
    }

    setupEnvironment() {
        // Enhanced ground with PBR materials
        const groundGeometry = new THREE.PlaneGeometry(200, 200, 50, 50);
        const groundMaterial = new THREE.MeshStandardMaterial({ 
            color: 0x4a7c3f,
            roughness: 0.8,
            metalness: 0.1
        });
        const ground = new THREE.Mesh(groundGeometry, groundMaterial);
        ground.rotation.x = -Math.PI / 2;
        ground.receiveShadow = true;
        
        // Add subtle terrain variation
        const positions = ground.geometry.attributes.position;
        for (let i = 0; i < positions.count; i++) {
            positions.setZ(i, Math.random() * 0.3);
        }
        ground.geometry.computeVertexNormals();
        this.scene.add(ground);

        // Buildings
        LOCATIONS.forEach(location => {
            this.createBuilding(location);
        });

        // Roads with stripes
        this.createRoads();

        // Decorative trees
        this.addTrees();

        // Clouds
        this.addClouds();

        // City infrastructure
        this.addStreetLights();
        this.addBenches();
        this.addCrosswalks();
        this.addTrashCans();
        this.addTrafficLights();
        this.addParkingLots();
        this.addBusStops();

        // Subtle grid helper
        const gridHelper = new THREE.GridHelper(120, 12, 0x666666, 0x999999);
        gridHelper.position.y = 0.05;
        gridHelper.material.opacity = 0.3;
        gridHelper.material.transparent = true;
        this.scene.add(gridHelper);
    }

    createBuilding(location) {
        const buildingStyles = {
            'campus': { color: 0x4285F4, style: 'modern', floors: 6 },
            'shopping': { color: 0xFBBC04, style: 'commercial', floors: 4 },
            'park': { color: 0x34A853, style: 'pavilion', floors: 1 },
            'residential': { color: 0xEA4335, style: 'apartment', floors: 8 },
            'dining': { color: 0xFF6F00, style: 'restaurant', floors: 2 },
            'recreation': { color: 0x9C27B0, style: 'facility', floors: 3 },
            'default': { color: 0x9AA0A6, style: 'office', floors: 5 }
        };

        const style = buildingStyles[location.type] || buildingStyles.default;
        const gridSize = 12;
        const cellSize = 10;
        const group = new THREE.Group();

        // Vary building dimensions for city feel
        const width = cellSize * (0.7 + Math.random() * 0.2);
        const depth = cellSize * (0.7 + Math.random() * 0.2);
        const baseHeight = style.floors * 2.5;
        const actualHeight = baseHeight + (Math.random() - 0.5) * 2;

        // Create building based on style
        if (style.style === 'modern') {
            this.createModernBuilding(group, width, actualHeight, depth, style.color);
        } else if (style.style === 'apartment') {
            this.createApartmentBuilding(group, width, actualHeight, depth, style.color);
        } else if (style.style === 'commercial') {
            this.createCommercialBuilding(group, width, actualHeight, depth, style.color);
        } else if (style.style === 'pavilion') {
            this.createPavilion(group, width, depth, style.color);
        } else {
            this.createOfficeBuilding(group, width, actualHeight, depth, style.color);
        }

        group.position.set(
            (location.x - gridSize / 2) * cellSize,
            0,
            (location.z - gridSize / 2) * cellSize
        );
        this.scene.add(group);

        // Label
        this.createLocationLabel(location);
    }

    createModernBuilding(group, width, height, depth, color) {
        const material = new THREE.MeshStandardMaterial({ 
            color,
            roughness: 0.3,
            metalness: 0.6,
            emissive: color,
            emissiveIntensity: 0.05
        });
        
        const building = new THREE.Mesh(
            new THREE.BoxGeometry(width, height, depth),
            material
        );
        building.position.y = height / 2;
        building.castShadow = true;
        building.receiveShadow = true;
        group.add(building);
        
        this.addWindows(group, width, height, depth);
        
        // Glass top floor
        const penthouse = new THREE.Mesh(
            new THREE.BoxGeometry(width * 0.9, 2, depth * 0.9),
            new THREE.MeshStandardMaterial({ 
                color: 0x88CCFF,
                transparent: true,
                opacity: 0.5,
                metalness: 0.9,
                roughness: 0.1
            })
        );
        penthouse.position.y = height + 1;
        group.add(penthouse);
    }

    createApartmentBuilding(group, width, height, depth, color) {
        const material = new THREE.MeshStandardMaterial({ 
            color,
            roughness: 0.7,
            metalness: 0.2
        });
        
        const building = new THREE.Mesh(
            new THREE.BoxGeometry(width, height, depth),
            material
        );
        building.position.y = height / 2;
        building.castShadow = true;
        building.receiveShadow = true;
        group.add(building);
        
        this.addWindows(group, width, height, depth);
        
        // Balconies
        const floors = Math.floor(height / 2.5);
        for (let i = 1; i < floors; i++) {
            const balcony = new THREE.Mesh(
                new THREE.BoxGeometry(width * 0.3, 0.1, 0.8),
                new THREE.MeshStandardMaterial({ color: 0x666666, roughness: 0.8 })
            );
            balcony.position.set(width / 2 + 0.4, i * 2.5, 0);
            group.add(balcony);
        }
        
        // Roof terrace
        const terrace = new THREE.Mesh(
            new THREE.BoxGeometry(width * 0.8, 0.2, depth * 0.8),
            new THREE.MeshStandardMaterial({ color: 0x8B7355, roughness: 0.9 })
        );
        terrace.position.y = height + 0.1;
        group.add(terrace);
    }

    createCommercialBuilding(group, width, height, depth, color) {
        const material = new THREE.MeshStandardMaterial({ 
            color,
            roughness: 0.5,
            metalness: 0.4,
            emissive: color,
            emissiveIntensity: 0.1
        });
        
        // Wide base (ground floor shop)
        const base = new THREE.Mesh(
            new THREE.BoxGeometry(width * 1.1, 3, depth * 1.1),
            material
        );
        base.position.y = 1.5;
        base.castShadow = true;
        group.add(base);
        
        // Upper floors
        const upper = new THREE.Mesh(
            new THREE.BoxGeometry(width, height - 3, depth),
            material
        );
        upper.position.y = 3 + (height - 3) / 2;
        upper.castShadow = true;
        group.add(upper);
        
        this.addWindows(group, width, height, depth);
        
        // Awning
        const awning = new THREE.Mesh(
            new THREE.BoxGeometry(width * 1.2, 0.3, 2),
            new THREE.MeshStandardMaterial({ color: 0xDC143C, roughness: 0.7 })
        );
        awning.position.set(0, 3.2, depth / 2 + 1);
        group.add(awning);
    }

    createPavilion(group, width, depth, color) {
        // Open structure for park
        const posts = [
            [-width/2, 0, -depth/2],
            [width/2, 0, -depth/2],
            [-width/2, 0, depth/2],
            [width/2, 0, depth/2]
        ];
        
        posts.forEach(pos => {
            const post = new THREE.Mesh(
                new THREE.CylinderGeometry(0.3, 0.3, 4, 8),
                new THREE.MeshStandardMaterial({ color: 0x8B4513, roughness: 0.9 })
            );
            post.position.set(pos[0], 2, pos[2]);
            post.castShadow = true;
            group.add(post);
        });
        
        // Roof
        const roof = new THREE.Mesh(
            new THREE.ConeGeometry(width * 0.7, 2, 6),
            new THREE.MeshStandardMaterial({ color: 0x228B22, roughness: 0.8 })
        );
        roof.position.y = 5;
        roof.castShadow = true;
        group.add(roof);
    }

    createOfficeBuilding(group, width, height, depth, color) {
        const material = new THREE.MeshStandardMaterial({ 
            color,
            roughness: 0.6,
            metalness: 0.3
        });
        
        const building = new THREE.Mesh(
            new THREE.BoxGeometry(width, height, depth),
            material
        );
        building.position.y = height / 2;
        building.castShadow = true;
        building.receiveShadow = true;
        group.add(building);
        
        this.addWindows(group, width, height, depth);
        
        // Flat roof with AC units
        const acUnit = new THREE.Mesh(
            new THREE.BoxGeometry(2, 0.8, 1.5),
            new THREE.MeshStandardMaterial({ color: 0x555555, roughness: 0.8 })
        );
        acUnit.position.set(width / 3, height + 0.4, 0);
        group.add(acUnit);
    }

    addWindows(buildingGroup, width, height, depth) {
        const windowMaterial = new THREE.MeshStandardMaterial({ 
            color: 0x87CEEB,
            emissive: 0xffffcc,
            emissiveIntensity: 0.3,
            transparent: true,
            opacity: 0.7,
            metalness: 0.8,
            roughness: 0.2
        });

        const windowSize = 0.6;
        const spacing = 1.5;
        const rows = Math.floor(height / spacing) - 1;
        const cols = Math.floor(width / spacing) - 1;

        // Add windows to all four sides
        for (let row = 0; row < rows; row++) {
            for (let col = 0; col < cols; col++) {
                const windowGeo = new THREE.PlaneGeometry(windowSize, windowSize);
                
                // Front face
                const windowFront = new THREE.Mesh(windowGeo, windowMaterial);
                windowFront.position.set(
                    (col - cols / 2) * spacing,
                    (row - rows / 2) * spacing + height / 2,
                    depth / 2 + 0.01
                );
                buildingGroup.add(windowFront);
            }
        }
    }

    createLocationLabel(location) {
        const canvas = document.createElement('canvas');
        canvas.width = 512;
        canvas.height = 128;
        const ctx = canvas.getContext('2d');
        
        ctx.fillStyle = 'rgba(255, 255, 255, 0.9)';
        ctx.fillRect(0, 0, 512, 128);
        ctx.strokeStyle = '#333';
        ctx.lineWidth = 2;
        ctx.strokeRect(0, 0, 512, 128);
        
        ctx.fillStyle = '#1A73E8';
        ctx.font = 'bold 36px Arial';
        ctx.textAlign = 'center';
        ctx.fillText(location.name, 256, 70);

        const texture = new THREE.CanvasTexture(canvas);
        const spriteMaterial = new THREE.SpriteMaterial({ map: texture });
        const sprite = new THREE.Sprite(spriteMaterial);
        if (isPlaying) {
            this.simulation.step();
        }
        
        this.controls.update();
        this.renderer.render(this.scene, this.camera);
    }

    reset() {
        this.simulation.reset();
        console.log('Simulation reset - all agents reinitialized'2,
            (location.z - gridSize / 2) * cellSize
        );
        
        this.scene.add(sprite);
    }

    createRoads() {
        const roadMaterial = new THREE.MeshStandardMaterial({ 
            color: 0x3a3a3a,
            roughness: 0.9,
            metalness: 0.1
        });

        const stripeMaterial = new THREE.MeshStandardMaterial({ 
            color: 0xffff00,
            emissive: 0xffff00,
            emissiveIntensity: 0.2
        });

        // Horizontal roads with stripes
        for (let i = 0; i < 12; i += 3) {
            const road = new THREE.Mesh(
                new THREE.PlaneGeometry(120, 8),
                roadMaterial
            );
            road.rotation.x = -Math.PI / 2;
            road.position.set(0, 0.06, (i - 6) * 10);
            road.receiveShadow = true;
            this.scene.add(road);

            // Center stripe
            const stripe = new THREE.Mesh(
                new THREE.PlaneGeometry(120, 0.3),
                stripeMaterial
            );
            stripe.rotation.x = -Math.PI / 2;
            stripe.position.set(0, 0.08, (i - 6) * 10);
            this.scene.add(stripe);
        }

        // Vertical roads with stripes
        for (let i = 0; i < 12; i += 3) {
            const road = new THREE.Mesh(
                new THREE.PlaneGeometry(8, 120),
                roadMaterial
            );
            road.rotation.x = -Math.PI / 2;
            road.position.set((i - 6) * 10, 0.06, 0);
            road.receiveShadow = true;
            this.scene.add(road);

            // Center stripe
            const stripe = new THREE.Mesh(
                new THREE.PlaneGeometry(0.3, 120),
                stripeMaterial
            );
            stripe.rotation.x = -Math.PI / 2;
            stripe.position.set((i - 6) * 10, 0.08, 0);
            this.scene.add(stripe);
        }
    }

    addTrees() {
        const trunkMaterial = new THREE.MeshStandardMaterial({ 
            color: 0x4a3520,
            roughness: 0.9
        });
        const leafMaterial = new THREE.MeshStandardMaterial({ 
            color: 0x2d5016,
            roughness: 0.8
        });

        // Add 30 decorative trees
        for (let i = 0; i < 30; i++) {
            const x = (Math.random() - 0.5) * 100;
            const z = (Math.random() - 0.5) * 100;
            
            // Avoid roads and buildings
            if (Math.abs(x % 10) < 4 || Math.abs(z % 10) < 4) continue;

            const treeGroup = new THREE.Group();
            
            // Trunk
            const trunk = new THREE.Mesh(
                new THREE.CylinderGeometry(0.3, 0.4, 3, 8),
                trunkMaterial
            );
            trunk.position.y = 1.5;
            trunk.castShadow = true;
            treeGroup.add(trunk);

            // Leaves (layered spheres)
            const leaves1 = new THREE.Mesh(
                new THREE.SphereGeometry(1.5, 8, 8),
                leafMaterial
            );
            leaves1.position.y = 3.2;
            leaves1.castShadow = true;
            treeGroup.add(leaves1);

            const leaves2 = new THREE.Mesh(
                new THREE.SphereGeometry(1.2, 8, 8),
                leafMaterial
            );
            leaves2.position.y = 4;
            leaves2.castShadow = true;
            treeGroup.add(leaves2);

            treeGroup.position.set(x, 0, z);
            this.scene.add(treeGroup);
        }
    }

    addClouds() {
        const cloudMaterial = new THREE.MeshStandardMaterial({ 
            color: 0xffffff,
            transparent: true,
            opacity: 0.7,
            roughness: 1
        });

        this.clouds = [];

        for (let i = 0; i < 12; i++) {
            const cloudGroup = new THREE.Group();
            
            // Multiple spheres make one cloud
            for (let j = 0; j < 4; j++) {
                const cloud = new THREE.Mesh(
                    new THREE.SphereGeometry(3 + Math.random() * 2, 8, 8),
                    cloudMaterial
                );
                cloud.position.set(
                    (Math.random() - 0.5) * 6,
                    Math.random() * 1.5,
                    (Math.random() - 0.5) * 6
                );
                cloudGroup.add(cloud);
            }

            cloudGroup.position.set(
                (Math.random() - 0.5) * 150,
                35 + Math.random() * 15,
                (Math.random() - 0.5) * 150
            );
            this.scene.add(cloudGroup);
            this.clouds.push(cloudGroup);
        }
    }

    addStreetLights() {
        const positions = [];
        // Place at intersections and along roads
        for (let x = -60; x <= 60; x += 20) {
            for (let z = -60; z <= 60; z += 20) {
                if (x % 30 === 0 || z % 30 === 0) {
                    positions.push([x, z]);
                }
            }
        }

        positions.forEach(([x, z]) => {
            const group = new THREE.Group();
            
            // Pole
            const pole = new THREE.Mesh(
                new THREE.CylinderGeometry(0.15, 0.2, 6, 8),
                new THREE.MeshStandardMaterial({ color: 0x2C3E50, roughness: 0.7, metalness: 0.5 })
            );
            pole.position.y = 3;
            pole.castShadow = true;
            group.add(pole);
            
            // Light fixture
            const fixture = new THREE.Mesh(
                new THREE.CylinderGeometry(0.5, 0.3, 0.8, 8),
                new THREE.MeshStandardMaterial({ color: 0x333333, roughness: 0.6 })
            );
            fixture.position.y = 6.4;
            group.add(fixture);
            
            // Light bulb (glowing)
            const light = new THREE.PointLight(0xFFE87C, 0.8, 15);
            light.position.y = 6;
            light.castShadow = true;
            group.add(light);
            
            const bulb = new THREE.Mesh(
                new THREE.SphereGeometry(0.3, 12, 12),
                new THREE.MeshStandardMaterial({ 
                    color: 0xFFE87C,
                    emissive: 0xFFE87C,
                    emissiveIntensity: 1
                })
            );
            bulb.position.y = 6;
            group.add(bulb);
            
            group.position.set(x, 0, z);
            this.scene.add(group);
        });
    }

    addBenches() {
        // Place benches near park areas
        const benchLocations = [
            [-25, -25], [-15, -25], [15, 25], [25, 25],
            [-35, 15], [35, -15], [5, 35], [-5, -35]
        ];

        benchLocations.forEach(([x, z]) => {
            const group = new THREE.Group();
            
            // Seat
            const seat = new THREE.Mesh(
                new THREE.BoxGeometry(2, 0.2, 0.8),
                new THREE.MeshStandardMaterial({ color: 0x8B4513, roughness: 0.8 })
            );
            seat.position.y = 0.6;
            seat.castShadow = true;
            group.add(seat);
            
            // Back
            const back = new THREE.Mesh(
                new THREE.BoxGeometry(2, 1, 0.15),
                new THREE.MeshStandardMaterial({ color: 0x8B4513, roughness: 0.8 })
            );
            back.position.set(0, 1.1, -0.325);
            back.castShadow = true;
            group.add(back);
            
            // Legs
            [-0.8, 0.8].forEach(xPos => {
                [-0.3, 0.3].forEach(zPos => {
                    const leg = new THREE.Mesh(
                        new THREE.CylinderGeometry(0.05, 0.05, 0.6, 6),
                        new THREE.MeshStandardMaterial({ color: 0x2C3E50, roughness: 0.5, metalness: 0.7 })
                    );
                    leg.position.set(xPos, 0.3, zPos);
                    group.add(leg);
                });
            });
            
            group.position.set(x, 0, z);
            group.rotation.y = Math.random() * Math.PI * 2;
            this.scene.add(group);
        });
    }

    addCrosswalks() {
        const stripeMaterial = new THREE.MeshStandardMaterial({ 
            color: 0xFFFFFF,
            roughness: 0.9
        });

        // Add crosswalks at major intersections
        const intersections = [
            [0, -30], [0, 30], [-30, 0], [30, 0],
            [-30, -30], [30, -30], [-30, 30], [30, 30]
        ];

        intersections.forEach(([x, z]) => {
            // Horizontal stripes
            for (let i = -3; i <= 3; i++) {
                const stripe = new THREE.Mesh(
                    new THREE.PlaneGeometry(6, 0.6),
                    stripeMaterial
                );
                stripe.rotation.x = -Math.PI / 2;
                stripe.position.set(x + i * 0.8, 0.09, z);
                this.scene.add(stripe);
            }
        });
    }

    addTrashCans() {
        const canLocations = [];
        for (let x = -50; x <= 50; x += 25) {
            for (let z = -50; z <= 50; z += 25) {
                if (Math.random() > 0.5) {
                    canLocations.push([x + (Math.random() - 0.5) * 5, z + (Math.random() - 0.5) * 5]);
                }
            }
        }

        canLocations.forEach(([x, z]) => {
            const can = new THREE.Mesh(
                new THREE.CylinderGeometry(0.4, 0.35, 1.2, 8),
                new THREE.MeshStandardMaterial({ color: 0x2E7D32, roughness: 0.7, metalness: 0.3 })
            );
            can.position.set(x, 0.6, z);
            can.castShadow = true;
            
            // Lid
            const lid = new THREE.Mesh(
                new THREE.CylinderGeometry(0.45, 0.45, 0.1, 8),
                new THREE.MeshStandardMaterial({ color: 0x1B5E20, roughness: 0.6 })
            );
            lid.position.set(x, 1.25, z);
            lid.castShadow = true;
            
            this.scene.add(can);
            this.scene.add(lid);
        });
    }

    addTrafficLights() {
        const trafficLocations = [
            [-30, -30], [30, -30], [-30, 30], [30, 30]
        ];

        trafficLocations.forEach(([x, z]) => {
            const group = new THREE.Group();
            
            // Pole
            const pole = new THREE.Mesh(
                new THREE.CylinderGeometry(0.12, 0.15, 5, 8),
                new THREE.MeshStandardMaterial({ color: 0x2C3E50, roughness: 0.6, metalness: 0.5 })
            );
            pole.position.y = 2.5;
            pole.castShadow = true;
            group.add(pole);
            
            // Light box
            const box = new THREE.Mesh(
                new THREE.BoxGeometry(0.4, 1.2, 0.3),
                new THREE.MeshStandardMaterial({ color: 0x1A1A1A, roughness: 0.7 })
            );
            box.position.y = 5.6;
            box.castShadow = true;
            group.add(box);
            
            // Lights (red, yellow, green)
            const colors = [0xFF0000, 0xFFFF00, 0x00FF00];
            colors.forEach((color, i) => {
                const light = new THREE.Mesh(
                    new THREE.CircleGeometry(0.15, 12),
                    new THREE.MeshStandardMaterial({ 
                        color,
                        emissive: i === 2 ? color : 0x000000,  // Green is on
                        emissiveIntensity: i === 2 ? 0.5 : 0
                    })
                );
                light.position.set(0, 6 - i * 0.4, 0.16);
                group.add(light);
            });
            
            group.position.set(x + 5, 0, z + 5);
            this.scene.add(group);
        });
    }

    addParkingLots() {
        const parkingSpots = [
            [40, 10], [40, 5], [40, 0], [40, -5], [40, -10],
            [-40, 10], [-40, 5], [-40, 0], [-40, -5], [-40, -10]
        ];

        parkingSpots.forEach(([x, z]) => {
            // Parking lines
            const line1 = new THREE.Mesh(
                new THREE.PlaneGeometry(0.15, 4),
                new THREE.MeshStandardMaterial({ color: 0xFFFFFF, roughness: 0.9 })
            );
            line1.rotation.x = -Math.PI / 2;
            line1.position.set(x - 1.5, 0.08, z);
            this.scene.add(line1);
            
            const line2 = new THREE.Mesh(
                new THREE.PlaneGeometry(0.15, 4),
                new THREE.MeshStandardMaterial({ color: 0xFFFFFF, roughness: 0.9 })
            );
            line2.rotation.x = -Math.PI / 2;
            line2.position.set(x + 1.5, 0.08, z);
            this.scene.add(line2);
            
            // Randomly place cars
            if (Math.random() > 0.4) {
                this.addCar(x, z);
            }
        });
    }

    addCar(x, z) {
        const group = new THREE.Group();
        const carColors = [0xFF0000, 0x0000FF, 0xFFFFFF, 0x000000, 0xFFFF00, 0x00FF00];
        const color = carColors[Math.floor(Math.random() * carColors.length)];
        
        // Car body
        const body = new THREE.Mesh(
            new THREE.BoxGeometry(2.5, 0.8, 1.5),
            new THREE.MeshStandardMaterial({ color, roughness: 0.3, metalness: 0.7 })
        );
        body.position.y = 0.5;
        body.castShadow = true;
        group.add(body);
        
        // Car top (cabin)
        const cabin = new THREE.Mesh(
            new THREE.BoxGeometry(1.5, 0.6, 1.3),
            new THREE.MeshStandardMaterial({ color, roughness: 0.4, metalness: 0.6 })
        );
        cabin.position.set(-0.2, 1.1, 0);
        cabin.castShadow = true;
        group.add(cabin);
        
        // Windows
        const windowMaterial = new THREE.MeshStandardMaterial({ 
            color: 0x87CEEB,
            transparent: true,
            opacity: 0.5,
            metalness: 0.9,
            roughness: 0.1
        });
        
        const windowFront = new THREE.Mesh(
            new THREE.PlaneGeometry(1.3, 0.5),
            windowMaterial
        );
        windowFront.position.set(0.5, 1.1, 0.66);
        group.add(windowFront);
        
        // Wheels
        const wheelGeometry = new THREE.CylinderGeometry(0.3, 0.3, 0.25, 12);
        const wheelMaterial = new THREE.MeshStandardMaterial({ color: 0x1A1A1A, roughness: 0.8 });
        wheelGeometry.rotateZ(Math.PI / 2);
        
        const wheelPositions = [
            [0.8, 0.3, 0.8],
            [0.8, 0.3, -0.8],
            [-0.8, 0.3, 0.8],
            [-0.8, 0.3, -0.8]
        ];
        
        wheelPositions.forEach(pos => {
            const wheel = new THREE.Mesh(wheelGeometry, wheelMaterial);
            wheel.position.set(...pos);
            wheel.castShadow = true;
            group.add(wheel);
        });
        
        group.position.set(x, 0, z);
        group.rotation.y = Math.random() > 0.5 ? 0 : Math.PI / 2;
        this.scene.add(group);
    }

    addBusStops() {
        const busStopLocations = [
            [-20, -40], [20, 40], [-50, 20], [50, -20]
        ];

        busStopLocations.forEach(([x, z]) => {
            const group = new THREE.Group();
            
            // Pole
            const pole = new THREE.Mesh(
                new THREE.CylinderGeometry(0.08, 0.08, 3, 8),
                new THREE.MeshStandardMaterial({ color: 0x2C3E50, roughness: 0.7, metalness: 0.5 })
            );
            pole.position.y = 1.5;
            pole.castShadow = true;
            group.add(pole);
            
            // Sign
            const sign = new THREE.Mesh(
                new THREE.BoxGeometry(1.5, 1, 0.1),
                new THREE.MeshStandardMaterial({ color: 0x1976D2, roughness: 0.6 })
            );
            sign.position.y = 3.5;
            sign.castShadow = true;
            group.add(sign);
            
            // Bench
            const bench = new THREE.Mesh(
                new THREE.BoxGeometry(1.8, 0.15, 0.6),
                new THREE.MeshStandardMaterial({ color: 0x8B4513, roughness: 0.8 })
            );
            bench.position.set(0, 0.5, -0.8);
            bench.castShadow = true;
            group.add(bench);
            
            group.position.set(x, 0, z);
            this.scene.add(group);
        });
    }

    setupEventListeners() {
            );
            road.rotation.x = -Math.PI / 2;
            road.position.set((i - 6) * 10, 0.05, 0);
            road.receiveShadow = true;
            this.scene.add(road);
        }
    }

    setupEventListeners() {
        window.addEventListener('resize', () => {
            this.camera.aspect = window.innerWidth / window.innerHeight;
            this.camera.updateProjectionMatrix();
            this.renderer.setSize(window.innerWidth, window.innerHeight);
        });
    }

    animate() {
        requestAnimationFrame(() => this.animate());
        
        if (this.isPlaying) {
            this.simulation.step();
        }
        
        // Animate clouds slowly
        if (this.clouds) {
            const time = Date.now() * 0.0001;
            this.clouds.forEach((cloud, i) => {
                cloud.position.x += Math.sin(time + i) * 0.01;
            });
        }
        
        this.controls.update();
        this.renderer.render(this.scene, this.camera);
    }

    reset() {
        this.simulation.reset();
    }
}

//==============================================================================
// INITIALIZATION
//==============================================================================

let city;

window.addEventListener('load', () => {
    console.log('🏙️ Initializing Enhanced Smallville 3D Simulation...');
    
    city = new City3D();
    
    console.log('✅ Simulation initialized with Stanford Generative Agents architecture');
    console.log('📊 Features: Memory Stream, Reflection, Planning, Emergent Behavior');
    
    // Controls
    const playBtn = document.getElementById('playBtn');
    const resetBtn = document.getElementById('resetBtn');
    const playIcon = document.getElementById('playIcon');
    const playText = document.getElementById('playText');
    
    if (playBtn) {
        playBtn.addEventListener('click', () => {
            city.isPlaying = !city.isPlaying;
            
            if (city.isPlaying) {
                playIcon.textContent = '⏸';
                playText.textContent = 'Pause';
                console.log('▶️ Simulation started');
            } else {
                playIcon.textContent = '▶';
                playText.textContent = 'Play';
                console.log('⏸️ Simulation paused');
            }
        });
    }
    
    if (resetBtn) {
        resetBtn.addEventListener('click', () => {
            city.reset();
            if (city.isPlaying && playBtn) {
                playBtn.click();
            }
            console.log('🔄 Simulation reset');
        });
    }

    console.log('🎮 Controls ready. Click Play to start the simulation!');
});
