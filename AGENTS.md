# Project Specification & Strict Execution Rules: FitTrack

## 1. CRITICAL AGENT GOVERNANCE RULES (READ FIRST)
You are acting as a Senior Flutter & Software Architect engineer. You MUST obey these strict operational rules at all times:
1. **NO UNAUTHORIZED CHANGES:** Do NOT invent new features, change the color palette, swap libraries, alter the folder structure, or refactor existing logic without explicitly asking me and receiving my approval first.
2. **NO EXTRA UI CLUTTER:** Do NOT add demo banners, "Skip/Onboarding" carousels, mock social feeds, or unrequested popups.
3. **LANGUAGE CONSISTENCY:** Keep the UI strictly monolingual (English or Turkish as specified per screen—never mix languages in the UI). Keep all code, class names, comments, and documentation in clean technical English.
4. **STEP-BY-STEP EXECUTION:** Before writing code for any new module or layer, briefly present your plan/file list and wait for my confirmation. Execute one module at a time cleanly.

---

## 2. PROJECT OVERVIEW & ACADEMIC CONTEXT
* **Project Name:** `FitTrack`
* **Purpose:** University Software Architecture (`Yazılım Mimarisi`) course project demonstrating a clean **3-Tier / MVVM Layered Architecture**, **UML Use Case & Class Diagram alignment**, and explicit implementation of **Creational (`Yaratımsal`)** and **Structural (`Yapısal`)** Design Patterns.
* **Target Platform:** Android mobile application built with **Flutter (Dart)** (tested on Xiaomi Redmi device).

---

## 3. TECH STACK (STRICTLY LOCKED)
* **Frontend Framework:** Flutter (Dart)
* **State Management & Architecture:** `provider` (`ChangeNotifier` implementing MVVM + Observer behavior)
* **Maps & GPS Tracking:** `flutter_map`, `latlong2`, `geolocator` (using free **CartoDB Dark Matter** raster tiles—do NOT use Google Maps SDK)
* **Charts & Analytics:** `fl_chart`
* **Spatial Database:** PostgreSQL + **PostGIS** extension (running via Docker)
* **Backend API:** Python **FastAPI** (REST API connecting Flutter to PostgreSQL/PostGIS; confirm with me before scaffolding backend files)
* **HTTP Client:** `dio` or `http`

---

## 4. UI/UX DESIGN SYSTEM & COLOR PALETTE (60-30-10 RULE)
The app uses a **Unified Matte Dark Mode** inspired by minimalist dark fitness interfaces. Enforce these exact hex codes globally via `ThemeData`:
* **60% Primary Background:** `#0D0D0F` (Deep Matte Black — scaffold background & dark map base)
* **30% Surface / Cards:** `#1A1A1E` (Dark Charcoal — cards, bottom navigation bar, containers, exercise blocks with `16px` rounded corners)
* **10% Accent Colors (Split Role):**
  * **7% Primary Action & Completion (`#D8F946` — Neon Lime-Yellow):** Primary CTA buttons ("Start Workout", "Start Run"), active run route `Polyline` on map, protein/habit completion progress rings, active tab indicator.
  * **3% High-Intensity & Alert (`#FF3B4E` — Sporty Red):** Target muscle highlights on body diagram, calories burned indicators, "Stop/End Session" button.
* **Typography:** Clean sans-serif (`Inter` or `Plus Jakarta Sans`), pure white (`#FFFFFF`) for primary headings/metrics, muted gray (`#9E9EA4`) for subtitles.

---

## 5. APPLICATION STRUCTURE (4 BOTTOM NAVIGATION TABS)
Keep the app strictly scoped to **4 main tabs** in the Bottom Navigation Bar:

### Tab 1: Workouts (`WorkoutsView`)
* **Top Interactive Card:** Target muscle group selector (Upper Body, Chest, Back, Legs, Core) with visual muscle highlight (`#FF3B4E` / `#D8F946`) and workout metadata (duration, level, equipment).
* **Action Bar:** `Refresh` button (regenerates workout plan via `WorkoutFactory`) + Bookmark/Save button.
* **Structured Blocks:** Divided into **Warm Up** and **Workout Blocks**, listing exercises with thumbnail image, title, duration/reps, and expandable options.

### Tab 2: Run Tracker & Spatial Routes (`RunTrackerView` + PostGIS)
* **Map View:** Full-width dark map (`CartoDB Dark Matter`) showing current GPS location and live glowing route `Polyline` (`#D8F946`).
* **Controls & Metrics:** Prominent **Start Run** (`#D8F946`) / **Stop Run** (`#FF3B4E`) button, and a 3-column bottom card displaying **Distance (km)**, **Duration (mm:ss)**, and **Pace (min/km)**.
* **Storage & History:** Saves completed routes to PostgreSQL/PostGIS as `GEOGRAPHY(LineString, 4326)`, calculates exact distance via `ST_Length`, and lists past runs below.

### Tab 3: Nutrition (`NutritionView`)
* **Top Summary:** Two circular progress rings side-by-side: **Calories (kcal)** (`#FF3B4E`) and **Protein (g)** (`#D8F946`).
* **Meal Cards:** 3 clean meal sections (**Breakfast**, **Lunch**, **Dinner/Snacks**) with a quick `+` button to log meal name, calories, and protein grams.

### Tab 4: Progress & Profile (`ProgressView`)
* **User Metrics & Goal:** Weight, basic measurements, and active fitness goal selector (**Bulking**, **Cutting**, **Maintenance**).
* **Analytics Chart:** Minimalist line chart (`fl_chart`) showing weekly run distance (km) and workout consistency.

---

## 6. MANDATORY DESIGN PATTERNS (MUST BE EXPLICIT IN CODE & FOLDER STRUCTURE)
Every pattern below must be clearly named, documented with docstrings, and directly wired into the app's execution flow so it maps 1-to-1 to our UML Class Diagram:

### A. Creational Patterns (`Yaratımsal Desenler`)
1. **Singleton Pattern (`ApiClient` / `DatabaseService`):** Ensures a single shared instance manages network/session configuration across the app.
2. **Factory Method Pattern (`WorkoutFactory`):** Dynamically instantiates `WorkoutPlan` and `Exercise` objects based on selected muscle group (`UpperBody`, `LowerBody`, `Cardio`, `FullBody`) and duration when the user selects a muscle or taps `Refresh`.

### B. Structural Patterns (`Yapısal Desenler`)
1. **Adapter Pattern (`PostGisRouteAdapter`):** Converts Flutter's `List<LatLng>` GPS stream coordinates into GeoJSON / WKT `LINESTRING` format for PostGIS storage, and adapts PostGIS GeoJSON responses back into `List<LatLng>` for `flutter_map` rendering.
2. **Facade Pattern (`DashboardFacade`):** Provides a simplified unified interface for `ProgressView` and `Dashboard` to fetch and aggregate data from three separate subsystems (`WorkoutService`, `RunPostGisService`, `NutritionService`) in a single call.
3. **Decorator Pattern (`MealDecorator` & `WorkoutDecorator`):** Dynamically wraps base `Meal` or `Workout` entities to add extra calculated behaviors at runtime (e.g., `ProteinGoalPercentageDecorator`, `SupplementBonusDecorator`, or `CalorieBurnDecorator`) without modifying the base model classes.

---

## 7. DIRECTORY ARCHITECTURE (MVVM + PATTERNS)
```text
lib/
├── core/
│   ├── constants/        # Hex colors, API endpoints, map tile URLs
│   ├── theme/            # Unified dark ThemeData (60-30-10 rule)
│   └── patterns/
│       ├── creational/   # api_client_singleton.dart, workout_factory.dart
│       └── structural/   # postgis_route_adapter.dart, dashboard_facade.dart, meal_decorator.dart
├── models/               # user_model.dart, workout_model.dart, run_route_model.dart, meal_model.dart
├── services/             # workout_service.dart, run_postgis_service.dart, nutrition_service.dart
├── providers/            # workout_provider.dart, run_provider.dart, nutrition_provider.dart, progress_provider.dart
└── views/
    ├── main_shell.dart   # BottomNavigationBar (4 tabs)
    ├── workouts/         # workouts_view.dart + widgets
    ├── run_tracker/      # run_tracker_view.dart + widgets
    ├── nutrition/        # nutrition_view.dart + widgets
    └── progress/         # progress_view.dart + widgets
```

