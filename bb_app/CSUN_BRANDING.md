# 🎓 CSUN Branding Implementation

## ✅ Completed Changes

### Color Scheme Updated
The app now uses **official CSUN colors** throughout:

- **Primary Color**: `#D22630` (CSUN Red)
- **Secondary Color**: `#000000` (CSUN Black)
- **Accent Colors**: Variations of CSUN Red

### Where CSUN Colors Applied

1. **App Theme**
   - Primary color scheme
   - Button backgrounds
   - Focus borders
   - Card shadows

2. **App Bar**
   - Gradient: CSUN Red → Dark Red → Black
   - Updated app name to "CSUN BargainBites"
   - Changed icon from restaurant to school (🎓)

3. **Welcome Card**
   - Gradient background with CSUN colors
   - "Find Deals Now" button in CSUN red

4. **Navigation Bar**
   - CSUN red indicator for selected tabs
   - CSUN red icons when selected
   - Red-tinted shadow

5. **Home Page Elements**
   - Accent bars in CSUN red/black
   - Icon gradients using CSUN colors
   - Deal cards with red highlights

6. **Background**
   - Subtle red-tinted gradient instead of purple/pink

---

## 📸 Adding CSUN Logo

### Step 1: Get Official CSUN Logo
1. Download the official CSUN logo from [CSUN Brand Guidelines](https://www.csun.edu/brand)
2. Recommended formats: PNG with transparent background
3. Suggested sizes:
   - `csun_logo.png` (512x512 for high-res)
   - `csun_logo_white.png` (white version for dark backgrounds)

### Step 2: Add Logo to Project
```bash
# Place logo files in:
/Users/harold/BargainBite-6-1/bb_app/assets/images/

# Files to add:
- csun_logo.png
- csun_logo_white.png (optional)
```

### Step 3: Update App to Show Logo

**Option 1: Replace school icon in AppBar**
```dart
// In lib/main.dart, line ~238, replace:
child: const Icon(
  Icons.school_rounded,
  color: Colors.white,
  size: 26,
),

// With:
child: Image.asset(
  'assets/images/csun_logo_white.png',
  height: 26,
  width: 26,
  color: Colors.white,
),
```

**Option 2: Add logo to Welcome Card**
```dart
// In HomeContent, add before "Welcome to" text:
Container(
  height: 60,
  child: Image.asset(
    'assets/images/csun_logo_white.png',
    color: Colors.white,
  ),
),
const SizedBox(height: 12),
```

**Option 3: Add to Splash Screen** (create splash_screen.dart)
```dart
Center(
  child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Image.asset(
        'assets/images/csun_logo.png',
        width: 150,
        height: 150,
      ),
      const SizedBox(height: 24),
      const Text(
        'CSUN BargainBites',
        style: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: Color(0xFFD22630),
        ),
      ),
    ],
  ),
)
```

### Step 4: Run Flutter Pub Get
```bash
cd /Users/harold/BargainBite-6-1/bb_app
flutter pub get
```

---

## 🎨 Color Reference

### CSUN Official Colors

| Color Name | Hex Code | RGB | Usage |
|------------|----------|-----|-------|
| CSUN Red | `#D22630` | rgb(210, 38, 48) | Primary brand color |
| CSUN Black | `#000000` | rgb(0, 0, 0) | Secondary brand color |
| White | `#FFFFFF` | rgb(255, 255, 255) | Background, text on red |

### Supporting Colors (Already in App)

| Purpose | Color | Hex Code |
|---------|-------|----------|
| Dark Red | Dark Red | `#B71C1C` |
| Light Red Tint | Very Light Red | `#FFF5F5` |
| Red Accent | Light Red | `#FFEBEE` |

---

## 🔍 Changed Files

1. **lib/main.dart**
   - Theme colors updated to CSUN red/black
   - AppBar gradient with CSUN colors
   - App name changed to "CSUN BargainBites"
   - Icon changed to school symbol
   - All gradients updated throughout
   - Navigation bar using CSUN red

2. **pubspec.yaml**
   - Added assets folder configuration
   - Ready for logo images

---

## 📱 Current Branding Features

✅ CSUN Red (#D22630) as primary color
✅ CSUN Black (#000000) as secondary
✅ App name: "CSUN BargainBites"
✅ School icon (🎓) in app bar
✅ Red/black gradients throughout
✅ Consistent CSUN color scheme
⏳ CSUN logo image (pending - add as described above)

---

## 🎯 CSUN Brand Compliance

This implementation follows CSUN brand guidelines:

1. **Color Accuracy**: Official CSUN Red (#D22630) used consistently
2. **Professional Appearance**: Clean, modern design
3. **Accessibility**: High contrast ratios maintained
4. **Consistency**: CSUN colors used throughout all screens

### Additional Recommendations

1. **Typography**: Consider using CSUN's official fonts if available
2. **Imagery**: Use CSUN campus photos in backgrounds
3. **Tagline**: Add "Powered by CSUN Students" or similar
4. **About Page**: Include CSUN branding and acknowledgment

---

## 🚀 Testing

After adding the logo, test on:
- Different screen sizes
- Light/dark mode (if implemented)
- Different Android/iOS versions
- Ensure logo displays clearly

---

## 📞 Resources

- **CSUN Brand Guidelines**: [www.csun.edu/brand](https://www.csun.edu/brand)
- **CSUN Colors**: Official color specifications
- **CSUN Logos**: Download center for approved logos
- **Usage Guidelines**: Proper logo usage rules

---

## ✨ Future Enhancements

Consider adding:
1. CSUN Matador mascot integration
2. Campus-specific deals highlighting
3. CSUN student verification for special deals
4. Integration with CSUN ID system
5. Campus map with CSUN building locations
6. CSUN dining hall specific features

---

**The app now proudly represents CSUN with official colors and branding! 🎓❤️**
