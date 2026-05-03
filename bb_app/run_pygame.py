#!/usr/bin/env python3
"""
Smallville Simulation - Professional Pygame Visualization
Google-level production quality with advanced graphics and animations
"""

import pygame
import sys
import math
import random
from smallville_simulation import SmallvilleSimulation
from PIL import Image, ImageDraw, ImageFont
import io

# Initialize Pygame
pygame.init()

# Material Design Colors (Google Style)
MD_PRIMARY = (26, 115, 232)      # Google Blue
MD_PRIMARY_DARK = (13, 71, 161)
MD_ACCENT = (251, 188, 4)        # Google Yellow
MD_SUCCESS = (52, 168, 83)       # Google Green
MD_ERROR = (234, 67, 53)         # Google Red
MD_SURFACE = (255, 255, 255)     # White
MD_BACKGROUND = (248, 249, 250)  # Light Gray
MD_TEXT_PRIMARY = (32, 33, 36)
MD_TEXT_SECONDARY = (95, 99, 104)
MD_DIVIDER = (218, 220, 225)

# Building Colors by Type
BUILDING_COLORS = {
    'Education': (66, 133, 244),
    'Shopping': (251, 188, 4),
    'Recreation': (52, 168, 83),
    'Dining': (234, 67, 53),
    'Work': (154, 160, 166),
    'Learning': (66, 133, 244)
}

# Agent Colors
AGENT_COLORS = {
    'Alice': (255, 107, 107),
    'Bob': (78, 205, 196),
    'Charlie': (69, 183, 209),
    'Diana': (255, 160, 122),
    'Eve': (152, 216, 200),
    'Frank': (247, 220, 111),
    'Grace': (187, 143, 206)
}

class Particle:
    """Particle effect for interactions"""
    def __init__(self, x, y, color):
        self.x = x
        self.y = y
        self.vx = random.uniform(-2, 2)
        self.vy = random.uniform(-4, -1)
        self.life = 60
        self.color = color
        self.size = random.randint(2, 5)
    
    def update(self):
        self.x += self.vx
        self.y += self.vy
        self.vy += 0.2  # Gravity
        self.life -= 1
    
    def draw(self, surface):
        alpha = int((self.life / 60) * 255)
        color = (*self.color, alpha)
        s = pygame.Surface((self.size * 2, self.size * 2), pygame.SRCALPHA)
        pygame.draw.circle(s, color, (self.size, self.size), self.size)
        surface.blit(s, (int(self.x - self.size), int(self.y - self.size)))

class Cloud:
    """Animated cloud for atmosphere"""
    def __init__(self, x, y, speed, size):
        self.x = x
        self.y = y
        self.speed = speed
        self.size = size
        self.surface = self._create_cloud()
    
    def _create_cloud(self):
        """Create a cloud surface"""
        s = pygame.Surface((int(self.size * 1.5), int(self.size)), pygame.SRCALPHA)
        white = (255, 255, 255, 180)
        
        # Multiple circles to form cloud
        pygame.draw.circle(s, white, (int(self.size * 0.3), int(self.size * 0.6)), int(self.size * 0.3))
        pygame.draw.circle(s, white, (int(self.size * 0.6), int(self.size * 0.5)), int(self.size * 0.4))
        pygame.draw.circle(s, white, (int(self.size * 0.9), int(self.size * 0.6)), int(self.size * 0.3))
        pygame.draw.circle(s, white, (int(self.size * 0.5), int(self.size * 0.7)), int(self.size * 0.25))
        
        return s
    
    def update(self, map_x, map_width):
        self.x += self.speed
        if self.x > map_x + map_width + 100:
            self.x = map_x - 100
    
    def draw(self, surface):
        surface.blit(self.surface, (int(self.x), int(self.y)))

class Car:
    """Animated car moving on roads"""
    def __init__(self, x, y, direction, color):
        self.x = x
        self.y = y
        self.direction = direction  # 'horizontal' or 'vertical'
        self.speed = random.uniform(1.5, 3)
        self.color = color
        self.surface = self._create_car()
    
    def _create_car(self):
        """Create a car surface"""
        if self.direction == 'horizontal':
            s = pygame.Surface((40, 20), pygame.SRCALPHA)
            # Car body
            pygame.draw.rect(s, self.color, pygame.Rect(0, 5, 40, 10), border_radius=5)
            # Windows
            pygame.draw.rect(s, (100, 150, 200, 200), pygame.Rect(8, 7, 8, 6))
            pygame.draw.rect(s, (100, 150, 200, 200), pygame.Rect(24, 7, 8, 6))
            # Wheels
            pygame.draw.circle(s, (40, 40, 40), (10, 15), 4)
            pygame.draw.circle(s, (40, 40, 40), (30, 15), 4)
        else:
            s = pygame.Surface((20, 40), pygame.SRCALPHA)
            # Car body
            pygame.draw.rect(s, self.color, pygame.Rect(5, 0, 10, 40), border_radius=5)
            # Windows
            pygame.draw.rect(s, (100, 150, 200, 200), pygame.Rect(7, 8, 6, 8))
            pygame.draw.rect(s, (100, 150, 200, 200), pygame.Rect(7, 24, 6, 8))
            # Wheels
            pygame.draw.circle(s, (40, 40, 40), (5, 10), 4)
            pygame.draw.circle(s, (40, 40, 40), (15, 10), 4)
            pygame.draw.circle(s, (40, 40, 40), (5, 30), 4)
            pygame.draw.circle(s, (40, 40, 40), (15, 30), 4)
        
        return s
    
    def update(self, map_x, map_width, map_y, map_height):
        if self.direction == 'horizontal':
            self.x += self.speed
            if self.x > map_x + map_width + 50:
                self.x = map_x - 50
        else:
            self.y += self.speed
            if self.y > map_y + map_height + 50:
                self.y = map_y - 50
    
    def draw(self, surface):
        surface.blit(self.surface, (int(self.x), int(self.y)))

class Tree:
    """Decorative tree for city environment"""
    def __init__(self, x, y):
        self.x = x
        self.y = y
        self.sway = random.random() * 3.14
    
    def update(self):
        self.sway += 0.02
    
    def draw(self, surface):
        import math
        sway_offset = math.sin(self.sway) * 2
        
        # Trunk
        trunk_rect = pygame.Rect(int(self.x - 4 + sway_offset/2), int(self.y - 20), 8, 20)
        pygame.draw.rect(surface, (101, 67, 33), trunk_rect, border_radius=2)
        
        # Foliage (3 circles for natural look)
        foliage_color = (34, 139, 34)
        dark_foliage = (25, 100, 25)
        
        # Shadow circles
        pygame.draw.circle(surface, dark_foliage, (int(self.x + sway_offset), int(self.y - 25)), 14)
        pygame.draw.circle(surface, dark_foliage, (int(self.x - 8 + sway_offset), int(self.y - 30)), 12)
        pygame.draw.circle(surface, dark_foliage, (int(self.x + 8 + sway_offset), int(self.y - 30)), 12)
        
        # Main foliage
        pygame.draw.circle(surface, foliage_color, (int(self.x + sway_offset), int(self.y - 28)), 14)
        pygame.draw.circle(surface, foliage_color, (int(self.x - 8 + sway_offset), int(self.y - 33)), 12)
        pygame.draw.circle(surface, foliage_color, (int(self.x + 8 + sway_offset), int(self.y - 33)), 12)
        
        # Highlights
        pygame.draw.circle(surface, (50, 180, 50), (int(self.x - 3 + sway_offset), int(self.y - 36)), 5)

class Bench:
    """Park bench decoration"""
    def __init__(self, x, y):
        self.x = x
        self.y = y
    
    def draw(self, surface):
        # Bench seat
        seat_color = (139, 90, 43)
        pygame.draw.rect(surface, seat_color, pygame.Rect(self.x - 15, self.y, 30, 6), border_radius=2)
        # Bench back
        pygame.draw.rect(surface, seat_color, pygame.Rect(self.x - 15, self.y - 12, 30, 4), border_radius=2)
        # Legs
        pygame.draw.rect(surface, (80, 80, 80), pygame.Rect(self.x - 12, self.y + 6, 3, 8))
        pygame.draw.rect(surface, (80, 80, 80), pygame.Rect(self.x + 9, self.y + 6, 3, 8))

class TrafficLight:
    """Animated traffic light"""
    def __init__(self, x, y):
        self.x = x
        self.y = y
        self.state = 0  # 0=red, 1=yellow, 2=green
        self.timer = 0
    
    def update(self):
        self.timer += 1
        if self.timer > 120:  # Change every 2 seconds
            self.state = (self.state + 1) % 3
            self.timer = 0
    
    def draw(self, surface):
        # Pole
        pygame.draw.rect(surface, (60, 60, 60), pygame.Rect(self.x - 2, self.y, 4, 30))
        
        # Light box
        box_rect = pygame.Rect(self.x - 8, self.y - 28, 16, 28)
        pygame.draw.rect(surface, (40, 40, 40), box_rect, border_radius=3)
        pygame.draw.rect(surface, (80, 80, 80), box_rect, 1, border_radius=3)
        
        # Lights
        red_color = (200, 50, 50) if self.state == 0 else (80, 30, 30)
        yellow_color = (200, 200, 50) if self.state == 1 else (80, 80, 30)
        green_color = (50, 200, 50) if self.state == 2 else (30, 80, 30)
        
        pygame.draw.circle(surface, red_color, (self.x, self.y - 22), 5)
        pygame.draw.circle(surface, yellow_color, (self.x, self.y - 14), 5)
        pygame.draw.circle(surface, green_color, (self.x, self.y - 6), 5)
        
        # Glow effect on active light
        if self.state == 0:
            glow_surf = pygame.Surface((20, 20), pygame.SRCALPHA)
            pygame.draw.circle(glow_surf, (200, 50, 50, 60), (10, 10), 10)
            surface.blit(glow_surf, (self.x - 10, self.y - 32))
        elif self.state == 2:
            glow_surf = pygame.Surface((20, 20), pygame.SRCALPHA)
            pygame.draw.circle(glow_surf, (50, 200, 50, 60), (10, 10), 10)
            surface.blit(glow_surf, (self.x - 10, self.y - 16))

class SpeechBubble:
    """Speech bubble for agent interactions"""
    def __init__(self, x, y, text):
        self.x = x
        self.y = y
        self.text = text
        self.life = 120  # 2 seconds at 60 FPS
        self.alpha = 255
    
    def update(self):
        self.life -= 1
        if self.life < 30:
            self.alpha = int((self.life / 30) * 255)
    
    def draw(self, surface, font):
        if self.life <= 0:
            return
        
        # Create bubble surface
        text_surf = font.render(self.text, True, MD_TEXT_PRIMARY)
        padding = 10
        bubble_width = text_surf.get_width() + padding * 2
        bubble_height = text_surf.get_height() + padding * 2
        
        bubble_surf = pygame.Surface((bubble_width, bubble_height + 10), pygame.SRCALPHA)
        
        # Bubble background
        bubble_rect = pygame.Rect(0, 0, bubble_width, bubble_height)
        pygame.draw.rect(bubble_surf, (*MD_SURFACE, self.alpha), bubble_rect, border_radius=8)
        pygame.draw.rect(bubble_surf, (*MD_PRIMARY, self.alpha), bubble_rect, 2, border_radius=8)
        
        # Pointer triangle
        points = [
            (bubble_width // 2 - 8, bubble_height),
            (bubble_width // 2, bubble_height + 10),
            (bubble_width // 2 + 8, bubble_height)
        ]
        pygame.draw.polygon(bubble_surf, (*MD_SURFACE, self.alpha), points)
        
        # Text
        text_with_alpha = text_surf.copy()
        text_with_alpha.set_alpha(self.alpha)
        bubble_surf.blit(text_with_alpha, (padding, padding))
        
        surface.blit(bubble_surf, (int(self.x - bubble_width // 2), int(self.y - bubble_height - 40)))

class Button:
    """Professional Material Design 3 Button with ripple effect"""
    def __init__(self, x, y, width, height, text, color, text_color=MD_SURFACE, icon=None):
        self.rect = pygame.Rect(x, y, width, height)
        self.text = text
        self.color = color
        self.text_color = text_color
        self.icon = icon
        self.hover = False
        self.pressed = False
        self.elevation = 6
        self.original_y = y
        self.ripples = []
        self.glow_alpha = 0
    
    def draw(self, surface, font):
        # Animate glow
        if self.hover:
            self.glow_alpha = min(255, self.glow_alpha + 15)
        else:
            self.glow_alpha = max(0, self.glow_alpha - 15)
        
        # Draw glow effect
        if self.glow_alpha > 0:
            glow_surf = pygame.Surface((self.rect.width + 20, self.rect.height + 20), pygame.SRCALPHA)
            for i in range(5):
                alpha = int((self.glow_alpha / 5) * (5 - i) / 5)
                glow_rect = pygame.Rect(10 - i * 2, 10 - i * 2, 
                                       self.rect.width + i * 4, self.rect.height + i * 4)
                pygame.draw.rect(glow_surf, (*self.color, alpha), glow_rect, border_radius=12 + i)
            surface.blit(glow_surf, (self.rect.x - 10, self.rect.y - 10))
        
        # Multi-layer shadow for depth
        for i in range(self.elevation):
            shadow_offset = i + 2
            shadow_alpha = max(10, 60 - i * 8)
            shadow_rect = self.rect.copy()
            shadow_rect.y += shadow_offset
            shadow_surf = pygame.Surface((self.rect.width + 4, self.rect.height + 4), pygame.SRCALPHA)
            pygame.draw.rect(shadow_surf, (0, 0, 0, shadow_alpha), 
                           pygame.Rect(2, 2, self.rect.width, self.rect.height), 
                           border_radius=12)
            surface.blit(shadow_surf, (shadow_rect.x - 2, shadow_rect.y - 2))
        
        # Button background with gradient
        button_surf = pygame.Surface(self.rect.size, pygame.SRCALPHA)
        
        # Create vertical gradient
        base_color = self.color
        if self.hover and not self.pressed:
            base_color = tuple(min(255, c + 30) for c in self.color)
        elif self.pressed:
            base_color = tuple(max(0, c - 20) for c in self.color)
        
        for i in range(self.rect.height):
            ratio = i / self.rect.height
            gradient_color = tuple(
                int(base_color[j] * (1 - ratio * 0.2)) for j in range(3)
            )
            pygame.draw.line(button_surf, gradient_color, 
                           (0, i), (self.rect.width, i))
        
        # Border highlight
        highlight_surf = pygame.Surface(self.rect.size, pygame.SRCALPHA)
        pygame.draw.rect(highlight_surf, (255, 255, 255, 40), 
                        pygame.Rect(0, 0, self.rect.width, self.rect.height // 2),
                        border_radius=12)
        button_surf.blit(highlight_surf, (0, 0), special_flags=pygame.BLEND_RGBA_ADD)
        
        # Rounded rectangle mask
        mask_surf = pygame.Surface(self.rect.size, pygame.SRCALPHA)
        pygame.draw.rect(mask_surf, (255, 255, 255, 255), 
                        pygame.Rect(0, 0, self.rect.width, self.rect.height), 
                        border_radius=12)
        button_surf.blit(mask_surf, (0, 0), special_flags=pygame.BLEND_RGBA_MIN)
        
        # Draw ripples
        for ripple in self.ripples[:]:
            ripple['radius'] += 8
            ripple['alpha'] = max(0, ripple['alpha'] - 10)
            if ripple['alpha'] <= 0:
                self.ripples.remove(ripple)
            else:
                ripple_surf = pygame.Surface(self.rect.size, pygame.SRCALPHA)
                pygame.draw.circle(ripple_surf, (255, 255, 255, ripple['alpha']),
                                 (ripple['x'], ripple['y']), int(ripple['radius']))
                button_surf.blit(ripple_surf, (0, 0), special_flags=pygame.BLEND_RGBA_ADD)
        
        surface.blit(button_surf, self.rect)
        
        # Outer border with subtle color
        border_color = tuple(min(255, c + 40) for c in self.color) if self.hover else self.color
        pygame.draw.rect(surface, border_color, self.rect, 2, border_radius=12)
        
        # Icon and text
        text_x = self.rect.centerx
        
        # Render text with shadow
        text_shadow = font.render(self.text, True, (0, 0, 0, 100))
        text_surface = font.render(self.text, True, self.text_color)
        
        text_rect = text_surface.get_rect(center=(text_x, self.rect.centery))
        shadow_rect = text_rect.copy()
        shadow_rect.y += 2
        
        # Text shadow
        shadow_surf = pygame.Surface(text_shadow.get_size(), pygame.SRCALPHA)
        shadow_surf.blit(text_shadow, (0, 0))
        shadow_surf.set_alpha(50)
        surface.blit(shadow_surf, shadow_rect)
        
        # Main text
        surface.blit(text_surface, text_rect)
    
    def handle_event(self, event):
        if event.type == pygame.MOUSEMOTION:
            self.hover = self.rect.collidepoint(event.pos)
            if self.hover:
                self.rect.y = self.original_y - 3
            else:
                self.rect.y = self.original_y
                self.pressed = False
        elif event.type == pygame.MOUSEBUTTONDOWN and event.button == 1:
            if self.rect.collidepoint(event.pos):
                self.pressed = True
                # Add ripple effect
                local_x = event.pos[0] - self.rect.x
                local_y = event.pos[1] - self.rect.y
                self.ripples.append({
                    'x': local_x,
                    'y': local_y,
                    'radius': 0,
                    'alpha': 100
                })
        elif event.type == pygame.MOUSEBUTTONUP and event.button == 1:
            if self.rect.collidepoint(event.pos) and self.pressed:
                self.pressed = False
                return True
        return False

class AnimatedAgent:
    """Smooth animated agent with custom avatar and path interpolation"""
    def __init__(self, agent, start_x, start_y):
        self.agent = agent
        self.x = start_x
        self.y = start_y
        self.target_x = start_x
        self.target_y = start_y
        self.size = 24
        self.angle = 0
        self.trail = []
        self.max_trail = 25
        self.bounce = 0
        self.bounce_speed = 0.1
        self.avatar = self._create_avatar()
    
    def _create_avatar(self):
        """Create realistic avatar sprite with occupation-based appearance"""
        size = 56
        img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
        draw = ImageDraw.Draw(img)
        
        # Agent color
        color = AGENT_COLORS.get(self.agent.name, MD_PRIMARY)
        
        # Shadow
        draw.ellipse([6, 50, size-6, 54], fill=(0, 0, 0, 80))
        
        # Body (circle)
        draw.ellipse([8, 20, size-8, size-4], fill=color, outline=(0, 0, 0), width=2)
        
        # Head (skin tone)
        skin = (255, 220, 177)
        draw.ellipse([14, 8, size-14, 32], fill=skin, outline=(0, 0, 0), width=2)
        
        # Hair based on occupation
        hair_color = (101, 67, 33)  # Brown
        if 'Doctor' in self.agent.occupation:
            hair_color = (40, 40, 40)  # Dark
        elif 'Artist' in self.agent.occupation:
            hair_color = (200, 100, 50)  # Reddish
        elif 'Scientist' in self.agent.occupation:
            hair_color = (150, 150, 150)  # Gray
        
        # Hair top
        draw.arc([12, 6, size-12, 28], 180, 360, fill=hair_color, width=6)
        
        # Eyes
        draw.ellipse([20, 16, 24, 20], fill=(255, 255, 255))
        draw.ellipse([32, 16, 36, 20], fill=(255, 255, 255))
        draw.ellipse([21, 17, 23, 19], fill=(50, 100, 200))  # Blue eyes
        draw.ellipse([33, 17, 35, 19], fill=(50, 100, 200))
        
        # Smile
        draw.arc([22, 20, 34, 28], 0, 180, fill=(200, 80, 80), width=2)
        
        # Occupation badge/accessory
        badge_color = color
        if 'Teacher' in self.agent.occupation:
            # Glasses
            draw.ellipse([18, 14, 26, 22], outline=(0, 0, 0), width=2)
            draw.ellipse([30, 14, 38, 22], outline=(0, 0, 0), width=2)
            draw.line([26, 18, 30, 18], fill=(0, 0, 0), width=2)
        elif 'Doctor' in self.agent.occupation:
            # Stethoscope
            draw.line([16, 30, 16, 38], fill=(100, 100, 100), width=2)
            draw.arc([12, 34, 20, 42], 90, 270, fill=(100, 100, 100), width=2)
        elif 'Chef' in self.agent.occupation:
            # Chef hat
            draw.rectangle([18, 4, 38, 10], fill=(255, 255, 255), outline=(0, 0, 0))
            draw.ellipse([16, 0, 40, 8], fill=(255, 255, 255), outline=(0, 0, 0), width=2)
        
        # Add occupation badge
        badge_size = 16
        badge_x, badge_y = size - badge_size - 2, size - badge_size - 2
        
        badge_color = {
            'Teacher': (66, 133, 244),
            'Writer': (234, 67, 53),
            'Artist': (251, 188, 4),
            'Doctor': (52, 168, 83),
            'Scientist': (154, 160, 166),
            'Chef': (255, 109, 0),
            'Designer': (156, 39, 176)
        }.get(self.agent.occupation, (128, 128, 128))
        
        draw.ellipse([badge_x, badge_y, badge_x + badge_size, badge_y + badge_size], 
                    fill=badge_color, outline=(255, 255, 255), width=2)
        
        # Convert PIL image to pygame surface
        mode = img.mode
        size = img.size
        data = img.tobytes()
        
        py_img = pygame.image.fromstring(data, size, mode)
        return py_img
    
    def set_target(self, x, y):
        self.target_x = x
        self.target_y = y
    
    def update(self):
        # Smooth movement with easing
        dx = self.target_x - self.x
        dy = self.target_y - self.y
        distance = math.sqrt(dx*dx + dy*dy)
        
        if distance > 1:
            # Ease-out cubic
            speed = min(distance * 0.15, 8)
            self.x += (dx / distance) * speed
            self.y += (dy / distance) * speed
            
            # Calculate angle for rotation
            self.angle = math.atan2(dy, dx)
            
            # Add to trail
            self.trail.append((int(self.x), int(self.y)))
            if len(self.trail) > self.max_trail:
                self.trail.pop(0)
        
        # Bouncing animation
        self.bounce += self.bounce_speed
    
    def draw(self, surface, font_small):
        # Draw trail with gradient
        for i, (tx, ty) in enumerate(self.trail):
            alpha = int((i / len(self.trail)) * 120)
            size = int(3 + (i / len(self.trail)) * 2)
            s = pygame.Surface((size * 2, size * 2), pygame.SRCALPHA)
            color = AGENT_COLORS.get(self.agent.name, MD_PRIMARY)
            pygame.draw.circle(s, (*color, alpha), (size, size), size)
            surface.blit(s, (tx - size, ty - size))
        
        # Bounce offset
        bounce_offset = math.sin(self.bounce) * 5
        
        # Agent shadow
        shadow_size = self.size
        shadow_surf = pygame.Surface((shadow_size * 3, shadow_size * 3), pygame.SRCALPHA)
        pygame.draw.circle(shadow_surf, (0, 0, 0, 80), 
                          (shadow_size * 1.5, shadow_size * 1.5), shadow_size)
        surface.blit(shadow_surf, (int(self.x - shadow_size * 1.5), 
                                   int(self.y - shadow_size * 1.5 + 5)))
        
        # Draw avatar
        avatar_rect = self.avatar.get_rect(center=(int(self.x), int(self.y + bounce_offset)))
        surface.blit(self.avatar, avatar_rect)
        
        # Name label with enhanced styling
        name_surf = font_small.render(self.agent.name, True, MD_TEXT_PRIMARY)
        name_padding = 6
        name_bg = pygame.Surface((name_surf.get_width() + name_padding * 2, 
                                 name_surf.get_height() + name_padding), pygame.SRCALPHA)
        
        # Gradient background for name
        for i in range(name_bg.get_height()):
            alpha = 240 - int((i / name_bg.get_height()) * 40)
            pygame.draw.line(name_bg, (*MD_SURFACE, alpha), 
                           (0, i), (name_bg.get_width(), i))
        
        pygame.draw.rect(name_bg, MD_PRIMARY, name_bg.get_rect(), 2, border_radius=6)
        name_bg.blit(name_surf, (name_padding, name_padding // 2))
        
        surface.blit(name_bg, (int(self.x - name_surf.get_width() // 2 - name_padding), 
                               int(self.y - self.size - 35 + bounce_offset)))

class SmallvillePygameUI:
    """Professional Pygame UI with Google Material Design"""
    
    def __init__(self):
        # Screen setup
        self.width = 1600
        self.height = 900
        self.screen = pygame.display.set_mode((self.width, self.height))
        pygame.display.set_caption("Smallville Simulation - Northridge, California")
        
        # Fonts
        self.font_large = pygame.font.SysFont('SF Pro Display,Roboto,Arial', 36, bold=True)
        self.font_medium = pygame.font.SysFont('SF Pro Display,Roboto,Arial', 20, bold=True)
        self.font_normal = pygame.font.SysFont('SF Pro Display,Roboto,Arial', 16)
        self.font_small = pygame.font.SysFont('SF Pro Display,Roboto,Arial', 12)
        
        # Simulation
        self.simulation = SmallvilleSimulation()
        self.clock = pygame.time.Clock()
        self.running = True
        self.auto_play = False
        self.frame_count = 0
        self.day_timer = 0
        self.day_interval = 180  # 3 seconds at 60 FPS
        
        # Map settings
        self.map_x = 350
        self.map_y = 120
        self.map_width = 900
        self.map_height = 700
        self.grid_size = 12
        
        # Animated agents
        self.animated_agents = {}
        self._initialize_agents()
        
        # Particles
        self.particles = []
        
        # Clouds
        self.clouds = [
            Cloud(random.randint(0, self.width), random.randint(50, 150), 
                  random.uniform(0.3, 0.8), random.randint(40, 70))
            for _ in range(5)
        ]
        
        # Cars
        self.cars = []
        self._spawn_cars()
        
        # Trees for decoration
        self.trees = []
        self._spawn_trees()
        
        # Benches
        self.benches = []
        self._spawn_benches()
        
        # Traffic lights
        self.traffic_lights = []
        self._spawn_traffic_lights()
        
        # Speech bubbles
        self.speech_bubbles = []
        
        # Event log
        self.events = []
        self.max_events = 15
        
        # Buttons
        self.buttons = {
            'play': Button(20, 100, 150, 60, '▶ Play', MD_SUCCESS),
            'step': Button(180, 100, 150, 60, '→ Step', MD_PRIMARY),
            'reset': Button(340, 100, 150, 60, '↺ Reset', MD_ERROR)
        }
    
    def _spawn_cars(self):
        """Spawn cars on roads"""
        car_colors = [(220, 50, 50), (50, 100, 220), (220, 220, 50), 
                     (50, 220, 100), (180, 50, 180)]
        
        # Horizontal cars
        for i in range(3):
            y = self.map_y + random.randint(1, 11) * (self.map_height / 12)
            car = Car(self.map_x + random.randint(0, self.map_width), y, 
                     'horizontal', random.choice(car_colors))
            self.cars.append(car)
        
        # Vertical cars
        for i in range(3):
            x = self.map_x + random.randint(1, 11) * (self.map_width / 12)
            car = Car(x, self.map_y + random.randint(0, self.map_height), 
                     'vertical', random.choice(car_colors))
            self.cars.append(car)
    
    def _spawn_trees(self):
        """Spawn trees around the city"""
        cell_width = self.map_width / self.grid_size
        cell_height = self.map_height / self.grid_size
        
        # Add trees near buildings
        for _ in range(15):
            x = self.map_x + random.randint(0, int(self.map_width))
            y = self.map_y + random.randint(0, int(self.map_height))
            self.trees.append(Tree(x, y))
    
    def _spawn_benches(self):
        """Spawn benches in park areas"""
        # Add benches near parks
        for _ in range(8):
            x = self.map_x + random.randint(0, int(self.map_width))
            y = self.map_y + random.randint(0, int(self.map_height))
            self.benches.append(Bench(x, y))
    
    def _spawn_traffic_lights(self):
        """Spawn traffic lights at intersections"""
        cell_width = self.map_width / self.grid_size
        cell_height = self.map_height / self.grid_size
        
        # Add traffic lights at some intersections
        for i in range(1, self.grid_size):
            for j in range(1, self.grid_size):
                if random.random() > 0.7:  # 30% chance
                    x = self.map_x + i * cell_width
                    y = self.map_y + j * cell_height
                    self.traffic_lights.append(TrafficLight(int(x), int(y)))
    
    def _initialize_agents(self):
        """Initialize animated agent positions"""
        for agent in self.simulation.get_agents():
            if agent.current_location:
                x, y = self._get_location_screen_pos(agent.current_location)
                self.animated_agents[agent.name] = AnimatedAgent(agent, x, y)
    
    def _get_location_screen_pos(self, location):
        """Convert location coordinates to screen position"""
        cell_width = self.map_width / self.grid_size
        cell_height = self.map_height / self.grid_size
        
        x = self.map_x + location.x * cell_width
        y = self.map_y + location.y * cell_height
        
        # Add slight random offset for multiple agents
        x += random.randint(-20, 20)
        y += random.randint(-20, 20)
        
        return x, y
    
    def _draw_gradient_rect(self, surface, rect, color1, color2, vertical=True):
        """Draw a gradient rectangle"""
        if vertical:
            for i in range(rect.height):
                ratio = i / rect.height
                color = tuple(int(color1[j] + (color2[j] - color1[j]) * ratio) 
                            for j in range(3))
                pygame.draw.line(surface, color, 
                               (rect.x, rect.y + i), 
                               (rect.x + rect.width, rect.y + i))
        else:
            for i in range(rect.width):
                ratio = i / rect.width
                color = tuple(int(color1[j] + (color2[j] - color1[j]) * ratio) 
                            for j in range(3))
                pygame.draw.line(surface, color, 
                               (rect.x + i, rect.y), 
                               (rect.x + i, rect.y + rect.height))
    
    def _draw_header(self):
        """Draw professional header with gradient"""
        header_rect = pygame.Rect(0, 0, self.width, 90)
        self._draw_gradient_rect(self.screen, header_rect, 
                                MD_PRIMARY, MD_PRIMARY_DARK)
        
        # Title with shadow
        title_shadow = self.font_large.render("🏙️ Smallville - Northridge, CA", True, (0, 0, 0))
        title = self.font_large.render("🏙️ Smallville - Northridge, CA", True, MD_SURFACE)
        
        shadow_surf = pygame.Surface(title_shadow.get_size(), pygame.SRCALPHA)
        shadow_surf.blit(title_shadow, (0, 0))
        shadow_surf.set_alpha(80)
        self.screen.blit(shadow_surf, (22, 17))
        self.screen.blit(title, (20, 15))
        
        # Subtitle
        subtitle = self.font_normal.render(
            "Multi-Agent Generative Simulation • Premium Material Design", 
            True, (255, 255, 255, 200))
        self.screen.blit(subtitle, (20, 55))
        
        # Day counter with enhanced styling
        day_bg = pygame.Surface((220, 50), pygame.SRCALPHA)
        
        # Gradient background for day counter
        for i in range(50):
            alpha = 200 - int((i / 50) * 50)
            color = (*MD_ACCENT, alpha)
            pygame.draw.line(day_bg, color, (0, i), (220, i))
        
        pygame.draw.rect(day_bg, (255, 255, 255, 100), day_bg.get_rect(), 3, border_radius=10)
        self.screen.blit(day_bg, (self.width - 240, 20))
        
        day_text = self.font_large.render(f"Day {self.simulation.get_day()}", 
                                         True, MD_TEXT_PRIMARY)
        self.screen.blit(day_text, (self.width - 230, 28))
    
    def _draw_map(self):
        """Draw the city map with buildings and roads"""
        # Map background
        map_rect = pygame.Rect(self.map_x, self.map_y, self.map_width, self.map_height)
        
        # Sky gradient with animated effect
        for i in range(self.map_height // 3):
            ratio = i / (self.map_height // 3)
            color = tuple(int(135 + (176 - 135) * ratio) if j == 0 else
                         int(206 + (224 - 206) * ratio) if j == 1 else
                         int(235 + (230 - 235) * ratio)
                         for j in range(3))
            pygame.draw.line(self.screen, color,
                           (self.map_x, self.map_y + i),
                           (self.map_x + self.map_width, self.map_y + i))
        
        # Draw clouds
        for cloud in self.clouds:
            cloud.draw(self.screen)
        
        # Grass with texture
        grass_rect = pygame.Rect(self.map_x, self.map_y + self.map_height // 3, 
                                self.map_width, self.map_height * 2 // 3)
        pygame.draw.rect(self.screen, (144, 238, 144), grass_rect)
        
        # Add some grass texture
        for _ in range(50):
            gx = random.randint(grass_rect.x, grass_rect.x + grass_rect.width)
            gy = random.randint(grass_rect.y, grass_rect.y + grass_rect.height)
            grass_shade = random.choice([(120, 220, 120), (130, 230, 130), (140, 240, 140)])
            pygame.draw.circle(self.screen, grass_shade, (gx, gy), 2)
        
        # Draw roads
        cell_width = self.map_width / self.grid_size
        cell_height = self.map_height / self.grid_size
        
        # Horizontal roads
        for i in range(self.grid_size + 1):
            y = self.map_y + i * cell_height
            pygame.draw.line(self.screen, (80, 80, 80), 
                           (self.map_x, y), 
                           (self.map_x + self.map_width, y), 12)
            
            # Yellow center line
            if i > 0 and i < self.grid_size:
                for x in range(0, self.map_width, 30):
                    pygame.draw.line(self.screen, MD_ACCENT, 
                                   (self.map_x + x, y), 
                                   (self.map_x + x + 15, y), 3)
        
        # Vertical roads
        for i in range(self.grid_size + 1):
            x = self.map_x + i * cell_width
            pygame.draw.line(self.screen, (80, 80, 80), 
                           (x, self.map_y), 
                           (x, self.map_y + self.map_height), 12)
            
            # Yellow center line
            if i > 0 and i < self.grid_size:
                for y in range(0, self.map_height, 30):
                    pygame.draw.line(self.screen, MD_ACCENT, 
                                   (x, self.map_y + y), 
                                   (x, self.map_y + y + 15), 3)
        
        # Draw cars
        for car in self.cars:
            car.draw(self.screen)
        
        # Draw trees
        for tree in self.trees:
            tree.draw(self.screen)
        
        # Draw benches
        for bench in self.benches:
            bench.draw(self.screen)
        
        # Draw traffic lights
        for light in self.traffic_lights:
            light.draw(self.screen)
        
        # Draw buildings with enhanced 3D effect
        for location in self.simulation.get_locations():
            lx = self.map_x + location.x * cell_width
            ly = self.map_y + location.y * cell_height
            
            bw = cell_width * 0.7
            bh = cell_height * 0.7
            
            building_rect = pygame.Rect(lx - bw/2, ly - bh/2, bw, bh)
            
            # Building shadow (larger and more realistic)
            shadow_offset = 8
            shadow_rect = building_rect.copy()
            shadow_rect.x += shadow_offset
            shadow_rect.y += shadow_offset
            for i in range(5):
                alpha = 80 - i * 15
                s = pygame.Surface((bw + 10, bh + 10), pygame.SRCALPHA)
                pygame.draw.rect(s, (0, 0, 0, alpha), 
                               pygame.Rect(i, i, bw + 10 - i * 2, bh + 10 - i * 2), 
                               border_radius=8)
                self.screen.blit(s, (shadow_rect.x, shadow_rect.y))
            
            # Building with gradient
            color = BUILDING_COLORS.get(location.location_type, (154, 160, 166))
            darker_color = tuple(max(0, c - 30) for c in color)
            
            # Create gradient building
            for i in range(int(bh)):
                ratio = i / bh
                grad_color = tuple(int(color[j] + (darker_color[j] - color[j]) * ratio) 
                                 for j in range(3))
                pygame.draw.line(self.screen, grad_color,
                               (building_rect.x, building_rect.y + i),
                               (building_rect.x + building_rect.width, building_rect.y + i))
            
            pygame.draw.rect(self.screen, MD_SURFACE, building_rect, 3, border_radius=8)
            
            # Windows with lights (some lit, some not)
            window_size = 8
            for wx in range(3):
                for wy in range(3):
                    window_rect = pygame.Rect(
                        building_rect.x + 15 + wx * 20,
                        building_rect.y + 15 + wy * 20,
                        window_size, window_size
                    )
                    # Random lit windows
                    if random.random() > 0.3:
                        pygame.draw.rect(self.screen, (255, 255, 200), window_rect)
                    else:
                        pygame.draw.rect(self.screen, (100, 120, 140), window_rect)
            
            # Building name with better styling
            name_parts = location.name.split()
            name = name_parts[0] if name_parts else location.name
            name_surf = self.font_small.render(name, True, MD_TEXT_PRIMARY)
            
            # Name background
            name_bg = pygame.Surface((name_surf.get_width() + 12, name_surf.get_height() + 6), 
                                    pygame.SRCALPHA)
            for i in range(name_bg.get_height()):
                alpha = 240 - int((i / name_bg.get_height()) * 40)
                pygame.draw.line(name_bg, (*MD_SURFACE, alpha), 
                               (0, i), (name_bg.get_width(), i))
            
            pygame.draw.rect(name_bg, color, name_bg.get_rect(), 2, border_radius=6)
            name_bg.blit(name_surf, (6, 3))
            self.screen.blit(name_bg, (lx - name_surf.get_width() // 2 - 6, 
                                      ly + bh/2 + 12))
            
            # Agent count badge (enhanced)
            agent_count = len(location.get_agents())
            if agent_count > 0:
                badge_x = int(lx + bw/2 - 15)
                badge_y = int(ly - bh/2 + 10)
                
                # Badge glow
                for i in range(3):
                    glow_surf = pygame.Surface((35, 35), pygame.SRCALPHA)
                    pygame.draw.circle(glow_surf, (*MD_ERROR, 30 - i * 10), (17, 17), 17 - i * 2)
                    self.screen.blit(glow_surf, (badge_x - 17, badge_y - 17))
                
                pygame.draw.circle(self.screen, MD_ERROR, (badge_x, badge_y), 15)
                pygame.draw.circle(self.screen, MD_SURFACE, (badge_x, badge_y), 15, 2)
                count_surf = self.font_small.render(str(agent_count), True, MD_SURFACE)
                count_rect = count_surf.get_rect(center=(badge_x, badge_y))
                self.screen.blit(count_surf, count_rect)
    
    def _draw_sidebar(self):
        """Draw left sidebar with agents"""
        sidebar_rect = pygame.Rect(20, 110, 310, self.height - 130)
        
        # Panel background
        s = pygame.Surface(sidebar_rect.size, pygame.SRCALPHA)
        pygame.draw.rect(s, (*MD_SURFACE, 250), s.get_rect(), border_radius=12)
        self.screen.blit(s, sidebar_rect)
        
        # Title
        title = self.font_medium.render("👥 Active Agents", True, MD_PRIMARY)
        self.screen.blit(title, (35, 125))
        
        # Agent list
        y = 165
        for agent in self.simulation.get_agents():
            if y > self.height - 80:
                break
            
            # Agent item
            item_rect = pygame.Rect(30, y, 290, 70)
            color = AGENT_COLORS.get(agent.name, MD_PRIMARY)
            
            # Background
            pygame.draw.rect(self.screen, (248, 249, 250), item_rect, border_radius=8)
            pygame.draw.line(self.screen, color, 
                           (item_rect.x, item_rect.y), 
                           (item_rect.x, item_rect.bottom), 4)
            
            # Agent circle
            circle_x = item_rect.x + 30
            circle_y = item_rect.centery
            pygame.draw.circle(self.screen, color, (circle_x, circle_y), 15)
            pygame.draw.circle(self.screen, MD_SURFACE, (circle_x, circle_y), 15, 2)
            
            # Info
            name = self.font_normal.render(agent.name, True, MD_TEXT_PRIMARY)
            self.screen.blit(name, (item_rect.x + 55, item_rect.y + 8))
            
            desc = self.font_small.render(
                f"{agent.personality} {agent.occupation}", 
                True, MD_TEXT_SECONDARY)
            self.screen.blit(desc, (item_rect.x + 55, item_rect.y + 30))
            
            loc = self.font_small.render(
                f"📍 {agent.current_location.name if agent.current_location else 'None'}", 
                True, MD_PRIMARY)
            self.screen.blit(loc, (item_rect.x + 55, item_rect.y + 48))
            
            y += 80
    
    def _draw_stats(self):
        """Draw statistics panel"""
        stats_rect = pygame.Rect(self.width - 330, 110, 310, 400)
        
        # Panel background
        s = pygame.Surface(stats_rect.size, pygame.SRCALPHA)
        pygame.draw.rect(s, (*MD_SURFACE, 250), s.get_rect(), border_radius=12)
        self.screen.blit(s, stats_rect)
        
        # Title
        title = self.font_medium.render("📊 Statistics", True, MD_PRIMARY)
        self.screen.blit(title, (self.width - 315, 125))
        
        # Stats
        stats = self.simulation.get_stats()
        y = 165
        
        stat_items = [
            ("Total Interactions", stats['total_interactions'], MD_PRIMARY),
            ("Avg per Day", f"{stats['avg_interactions']:.1f}", MD_SUCCESS),
            ("Agents", stats['agents'], MD_TEXT_PRIMARY),
            ("Locations", stats['locations'], MD_TEXT_PRIMARY),
        ]
        
        for label, value, color in stat_items:
            label_surf = self.font_normal.render(label, True, MD_TEXT_SECONDARY)
            self.screen.blit(label_surf, (self.width - 315, y))
            
            value_surf = self.font_medium.render(str(value), True, color)
            self.screen.blit(value_surf, (self.width - 80, y - 2))
            
            y += 50
        
        # Most active agent
        if stats['most_active']:
            y += 20
            most_label = self.font_normal.render("Most Active:", True, MD_TEXT_SECONDARY)
            self.screen.blit(most_label, (self.width - 315, y))
            
            agent_name = self.font_normal.render(
                stats['most_active'].name, True, MD_PRIMARY)
            self.screen.blit(agent_name, (self.width - 315, y + 25))
            
            count = self.font_small.render(
                f"{stats['most_active'].interaction_count} interactions", 
                True, MD_TEXT_SECONDARY)
            self.screen.blit(count, (self.width - 315, y + 50))
    
    def _draw_event_log(self):
        """Draw event log"""
        log_rect = pygame.Rect(self.width - 330, 530, 310, 350)
        
        # Panel background
        s = pygame.Surface(log_rect.size, pygame.SRCALPHA)
        pygame.draw.rect(s, (30, 30, 30, 250), s.get_rect(), border_radius=12)
        self.screen.blit(s, log_rect)
        
        # Title
        title = self.font_medium.render("📝 Activity Log", True, MD_SURFACE)
        self.screen.blit(title, (self.width - 315, 545))
        
        # Events
        y = 585
        for event in self.events[-12:]:
            if y > log_rect.bottom - 30:
                break
            
            event_surf = self.font_small.render(event, True, (220, 220, 220))
            # Truncate if too long
            if event_surf.get_width() > 280:
                event = event[:40] + "..."
                event_surf = self.font_small.render(event, True, (220, 220, 220))
            
            self.screen.blit(event_surf, (self.width - 315, y))
            y += 22
    
    def run_simulation_step(self):
        """Run one simulation day"""
        def logger(msg):
            self.events.append(msg)
            if len(self.events) > 100:
                self.events.pop(0)
            
            # Add speech bubbles for interactions
            if "met" in msg.lower():
                # Extract agent names and create speech bubble
                words = msg.split()
                if len(words) > 2:
                    agent_name = words[0]
                    if agent_name in self.animated_agents:
                        agent = self.animated_agents[agent_name]
                        bubble_text = "👋 Hi!"
                        self.speech_bubbles.append(
                            SpeechBubble(agent.x, agent.y, bubble_text)
                        )
        
        # Create particles for interactions
        interactions_before = self.simulation.get_total_interactions()
        
        self.simulation.simulate_day(logger)
        
        # Update agent positions
        for agent in self.simulation.get_agents():
            if agent.current_location:
                x, y = self._get_location_screen_pos(agent.current_location)
                if agent.name in self.animated_agents:
                    self.animated_agents[agent.name].set_target(x, y)
                    
                    # Add particles for new interactions
                    if agent.interaction_count > 0 and random.random() > 0.7:
                        for _ in range(5):
                            color = AGENT_COLORS.get(agent.name, MD_PRIMARY)
                            self.particles.append(Particle(x, y, color))
    
    def run(self):
        """Main game loop"""
        while self.running:
            self.frame_count += 1
            
            # Handle events
            for event in pygame.event.get():
                if event.type == pygame.QUIT:
                    self.running = False
                
                # Button clicks
                if self.buttons['play'].handle_event(event):
                    self.auto_play = not self.auto_play
                    self.buttons['play'].text = '⏸ Pause' if self.auto_play else '▶ Play'
                
                if self.buttons['step'].handle_event(event):
                    self.run_simulation_step()
                
                if self.buttons['reset'].handle_event(event):
                    self.simulation.reset()
                    self._initialize_agents()
                    self.events.clear()
                    self.particles.clear()
            
            # Auto-play
            if self.auto_play:
                self.day_timer += 1
                if self.day_timer >= self.day_interval:
                    self.run_simulation_step()
                    self.day_timer = 0
            
            # Update
            for agent_anim in self.animated_agents.values():
                agent_anim.update()
            
            # Update particles
            self.particles = [p for p in self.particles if p.life > 0]
            for particle in self.particles:
                particle.update()
            
            # Update clouds, cars, trees, and traffic lights
            for cloud in self.clouds:
                cloud.update(self.map_x, self.map_width)
            
            for car in self.cars:
                car.update(self.map_x, self.map_width, self.map_y, self.map_height)
            
            for tree in self.trees:
                tree.update()
            
            for light in self.traffic_lights:
                light.update()
            
            # Update speech bubbles
            self.speech_bubbles = [b for b in self.speech_bubbles if b.life > 0]
            for bubble in self.speech_bubbles:
                bubble.update()
            
            # Draw
            self.screen.fill(MD_BACKGROUND)
            
            self._draw_header()
            self._draw_map()
            
            # Draw particles
            for particle in self.particles:
                particle.draw(self.screen)
            
            # Draw agents
            for agent_anim in self.animated_agents.values():
                agent_anim.draw(self.screen, self.font_small)
            
            # Draw speech bubbles
            for bubble in self.speech_bubbles:
                bubble.draw(self.screen, self.font_small)
            
            self._draw_sidebar()
            self._draw_stats()
            self._draw_event_log()
            
            # Draw buttons
            for button in self.buttons.values():
                button.draw(self.screen, self.font_normal)
            
            pygame.display.flip()
            self.clock.tick(60)  # 60 FPS
        
        pygame.quit()
        sys.exit()

if __name__ == "__main__":
    ui = SmallvillePygameUI()
    ui.run()
