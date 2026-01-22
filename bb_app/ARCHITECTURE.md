# 🏗️ Search Page Architecture

## System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      User Interface Layer                    │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │   Header     │  │  Stats Bar   │  │  Search Bar  │      │
│  │  Component   │  │  Component   │  │  Component   │      │
│  └──────────────┘  └──────────────┘  └──────────────┘      │
│                                                               │
│  ┌──────────────────────────────────────────────────────┐   │
│  │          Category Filter Chips                       │   │
│  └──────────────────────────────────────────────────────┘   │
│                                                               │
│  ┌──────────────────────────────────────────────────────┐   │
│  │         Food Items List (Animated)                   │   │
│  │  ┌────────────────────────────────────────────┐      │   │
│  │  │  FoodItemCard (Expandable)                 │      │   │
│  │  │  ├─ Image (Cached)                         │      │   │
│  │  │  ├─ Name & Category                        │      │   │
│  │  │  ├─ Price & Stock Status                   │      │   │
│  │  │  └─ Nutrition (Expandable Section)         │      │   │
│  │  └────────────────────────────────────────────┘      │   │
│  └──────────────────────────────────────────────────────┘   │
│                                                               │
└─────────────────────────────────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────┐
│                    State Management Layer                    │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  SearchPageState:                                             │
│  ├─ _foodItems: List<FoodItemDisplay>                       │
│  ├─ _filteredItems: List<FoodItemDisplay>                   │
│  ├─ _searchQuery: String                                     │
│  ├─ _selectedCategory: String                                │
│  ├─ _isLoading: bool                                         │
│  ├─ _isSearching: bool                                       │
│  └─ Animation Controllers (fade, slide, expand)              │
│                                                               │
└─────────────────────────────────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────┐
│                     Service Layer                            │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  FoodAPIService:                                              │
│  ├─ fetchMealsByCategory(category)                          │
│  ├─ fetchMealDetails(mealId)                                │
│  └─ searchMeals(query)                                       │
│                                                               │
│  Database Services:                                           │
│  ├─ AppDatabaseFoodItemCrud                                  │
│  ├─ AppDatabaseStoreFoodItemCrud                             │
│  └─ AppDatabaseFoodStoreCrud                                 │
│                                                               │
└─────────────────────────────────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────┐
│                     Data Sources                             │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │  TheMealDB   │  │  PostgreSQL  │  │   Sample     │      │
│  │     API      │  │   Database   │  │     Data     │      │
│  └──────────────┘  └──────────────┘  └──────────────┘      │
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

## Data Flow

```
User Action (Search/Filter)
         │
         ▼
    Debounce (500ms)
         │
         ▼
   Update State
         │
         ├─────────────────┬─────────────────┐
         ▼                 ▼                 ▼
   Local Filter      API Search      Database Query
         │                 │                 │
         ▼                 ▼                 ▼
   _applyFilters()   FoodAPIService   Database CRUD
         │                 │                 │
         └─────────────────┴─────────────────┘
                           │
                           ▼
                  Merge & Deduplicate
                           │
                           ▼
                    Update UI State
                           │
                           ▼
                  Trigger Animations
                           │
                           ▼
                   Render Components
```

## Animation Flow

```
Page Load
    │
    ├─ FadeAnimation (800ms)
    │  └─ Entire page fades in
    │
    ├─ SlideAnimation (600ms)
    │  └─ Stats section slides up
    │
    └─ List appears
       │
       └─ Each item (staggered 50ms)
          └─ TweenAnimationBuilder
             ├─ Opacity: 0 → 1
             └─ Offset: (0, 50) → (0, 0)

Card Interaction
    │
    └─ Tap "More Info"
       │
       └─ SizeTransition (300ms)
          └─ Nutrition section expands
```

## API Integration Pattern

```
┌──────────────────────────────────────┐
│  initState()                          │
├──────────────────────────────────────┤
│                                       │
│  1. Load Sample Data (instant)       │
│     └─ setState() → UI updates       │
│                                       │
│  2. Fetch API Data (background)      │
│     ├─ For each category             │
│     │  ├─ GET /filter.php?c=...     │
│     │  └─ For each meal              │
│     │     └─ GET /lookup.php?i=...  │
│     │                                 │
│     └─ On success:                   │
│        └─ Merge with sample data     │
│           └─ setState() → UI updates │
│                                       │
│  3. Database Query (if available)    │
│     └─ Merge with existing data      │
│        └─ setState() → UI updates    │
│                                       │
└──────────────────────────────────────┘
```

## Error Handling Strategy

```
┌─────────────────────────────────────────┐
│       Try API Request                   │
├─────────────────────────────────────────┤
│                                          │
│  try {                                   │
│    response = await http.get(...)       │
│      .timeout(Duration(seconds: 10))    │
│                                          │
│    if (response.statusCode == 200) {    │
│      // Parse & use data                │
│    } else {                              │
│      // Log error, use fallback         │
│    }                                     │
│  } catch (e) {                           │
│    // Log error, graceful degradation   │
│  }                                       │
│                                          │
│  ▼                                       │
│  Always have sample data as fallback    │
│                                          │
└─────────────────────────────────────────┘
```

## Component Hierarchy

```
SearchPage (StatefulWidget)
│
├─ AnimationControllers
│  ├─ _fadeController
│  ├─ _slideController
│  └─ Various per-card controllers
│
├─ _buildHeader()
│  └─ Container with gradient
│     ├─ App icon
│     ├─ Title
│     └─ Notification icon
│
├─ _buildStatsSection()
│  └─ Animated stats cards
│     ├─ Food items count
│     ├─ Stores count
│     └─ Live deals indicator
│
├─ _buildSearchBar()
│  └─ TextField with debouncing
│     ├─ Gradient prefix icon
│     ├─ Search input
│     └─ Clear button (conditional)
│
├─ _buildCategoryFilter()
│  └─ Horizontal scroll
│     └─ FilterChips (8 categories)
│
└─ _buildFoodList()
   ├─ Loading state (Lottie)
   ├─ Empty state (Lottie)
   └─ ListView.builder
      └─ FoodItemCard (repeated)
         ├─ Image (CachedNetworkImage)
         ├─ Food details
         ├─ Location cards
         ├─ Expandable nutrition
         └─ Action buttons
```

## Performance Optimizations

```
┌──────────────────────────────────────────────┐
│  Optimization Strategies                      │
├──────────────────────────────────────────────┤
│                                               │
│  1. Lazy Loading                              │
│     └─ ListView.builder (renders visible)    │
│                                               │
│  2. Image Caching                             │
│     └─ CachedNetworkImage (disk cache)       │
│                                               │
│  3. Debouncing                                │
│     └─ Timer(500ms) before search            │
│                                               │
│  4. Conditional Rendering                     │
│     └─ if (_isLoading) ... else ...          │
│                                               │
│  5. Const Constructors                        │
│     └─ const Icon(...), const Text(...)      │
│                                               │
│  6. Animation Disposal                        │
│     └─ dispose() → controller.dispose()      │
│                                               │
│  7. Request Batching                          │
│     └─ Parallel Future.wait() for categories │
│                                               │
└──────────────────────────────────────────────┘
```

## Memory Management

```
Widget Lifecycle:
    │
    ▼
initState()
├─ Create controllers
├─ Load initial data
└─ Start animations
    │
    ▼
build() (multiple times)
├─ Render UI
└─ Respond to setState()
    │
    ▼
dispose()
├─ _fadeController.dispose()
├─ _slideController.dispose()
├─ _expandController.dispose()
├─ _debounceTimer?.cancel()
└─ _searchController.dispose()
```

## Key Design Patterns

1. **Service Layer Pattern**
   - `FoodAPIService` abstracts API logic
   - Easy to mock for testing
   - Centralized error handling

2. **Repository Pattern (Ready)**
   - Data layer abstraction
   - Multiple data sources (API + DB)
   - Easy to extend

3. **Observer Pattern**
   - setState() notifies framework
   - AnimationController listeners
   - Ready for Provider/Riverpod

4. **Factory Pattern**
   - API response parsing
   - Model creation from JSON

5. **Strategy Pattern (Filtering)**
   - Different filter strategies
   - Composable filters
   - Easy to add new filters

---

This architecture demonstrates production-level thinking with:
✅ Clear separation of concerns
✅ Testable components
✅ Scalable structure
✅ Performance optimizations
✅ Proper error handling
✅ Clean code principles
