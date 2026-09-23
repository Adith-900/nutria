# NutriDiet - Project Review Guide (Last-Minute Preparation Cheat Sheet)

Welcome! This guide is designed to help you ace your project review tomorrow. It provides a comprehensive, easy-to-read mapping of all components, files, schemas, endpoints, and screens in **NutriDiet** (AI-Powered Nutrition & Disease Diet Platform).

---

## 🚀 1. Overview & Tech Stack

NutriDiet is an AI-powered personalized diet management application. It dynamically calculates daily health targets (calories, protein, water) based on user demographics and activity levels, then generates tailored meal schedules and recommends foods (while filtering out restricted foods) based on pre-existing medical conditions (like Diabetes or Hypertension) using a Machine Learning recommendation model.

```
                  ┌──────────────────────────────┐
                  │          NGINX PROXY         │
                  └──────────────┬───────────────┘
                                 │
                  ┌──────────────┴───────────────┐
                  ▼                              ▼
     ┌────────────────────────┐      ┌────────────────────────┐
     │  FLUTTER FRONTEND APP  │      │    FASTAPI BACKEND     │
     │   (Web, Mobile, etc.)  │      │       (Python 3)       │
     └────────────────────────┘      └───────────┬────────────┘
                                                 │
                                 ┌───────────────┼───────────────┐
                                 ▼               ▼               ▼
                      ┌─────────────────────┐ ┌─────┐ ┌────────────────────┐
                      │   SCIKIT-LEARN ML   │ │ PDF │ │  DATABASE LAYER    │
                      │  (KNN + TF-IDF PKL) │ │ GEN │ │  (PostgreSQL/SQL)  │
                      └─────────────────────┘ └─────┘ └────────────────────┘
```

* **Frontend**: **Flutter (Dart)** (utilizing Provider for state management, responsive designs, and clean interfaces).
* **Backend**: **FastAPI (Python)** (highly efficient, automatic docs page via OpenAPI at `/docs`).
* **Database**: **SQLAlchemy ORM** + **PostgreSQL** (production) and **SQLite** (local development / testing).
* **AI/ML Engine**: **Scikit-Learn** (NearestNeighbors model, TF-IDF vectorization, Cosine Similarity on macros).
* **Infrastructure**: **Nginx** (reverse proxying frontend on `/` and backend API on `/api`).
* **Report Generation**: **ReportLab** (compiles clinical-grade PDF reports for users).

---

## 🗄️ 2. Database Schema

The database consists of 8 primary tables. Defined in:
* **SQL Schema**: [schema.sql](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/database/schema.sql)
* **ORM Models**: [models.py](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/backend/app/models/models.py)

| Table Name | Description | Key Attributes / Fields |
| :--- | :--- | :--- |
| **`users`** | Registered user accounts & biometric details | `id`, `full_name`, `email`, `password_hash`, `gender`, `age`, `height`, `weight`, `bmi`, `activity_level`, `dietary_preference`, `disease_conditions` (stored as JSON array), `is_admin`, `is_active` |
| **`diseases`** | Directory of medical conditions | `id`, `name`, `description`, `causes`, `symptoms`, `recommended_foods`, `moderation_foods`, `avoid_foods` (stored as JSON arrays), `nutritional_guidelines` |
| **`foods`** | Ingredient and food item directory with macros | `id`, `name`, `category` (fruits, vegetables, grains, meat, etc.), `calories`, `protein`, `carbohydrates`, `fat`, `fiber`, `sugar`, `sodium`, `potassium`, `vitamins` (JSONB), `serving_size` |
| **`disease_food_compatibility`** | Joint scoring mapping table linking foods & diseases | `id`, `disease_id` (FK), `food_id` (FK), `compatibility_type` (e.g. `RECOMMENDED`, `MODERATION`, `AVOID`), `notes` |
| **`meal_plans`** | Saved meal plan recommendations for users | `id`, `user_id` (FK), `name`, `type` (`DAILY`, `WEEKLY`, `MONTHLY`), `start_date`, `end_date`, `plan_data` (stores the detailed meal slots JSON schedule), `is_saved` |
| **`user_metrics`** | Logs historical user biometrics for progress charts | `id`, `user_id` (FK), `date`, `weight`, `bmi`, `water_intake`, `calorie_intake`, `protein_intake` |
| **`notifications`** | System alerts & health tips history | `id`, `user_id` (FK), `title`, `message`, `type` (water reminder, system tip), `is_read`, `scheduled_time` |
| **`activity_logs`** | Audit trail of user and admin actions | `id`, `user_id` (FK), `action`, `details`, `ip_address`, `created_at` |

---

## ⚙️ 3. Backend Architecture (FastAPI API)

The backend directory structure is modular:
* **Root File**: [main.py](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/backend/app/main.py) - Boots the FastAPI app, registers CORS middleware, and mounts routers.

### A. API Endpoints Map
All routes are grouped inside [backend/app/api/endpoints/](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/backend/app/api/endpoints):

#### 1. Authentication Router: [auth.py](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/backend/app/api/endpoints/auth.py)
* Route Prefix: `/api/v1/auth`
* **`POST /register`**: Creates new user profile, pre-calculates age/BMI, generates JWT token.
* **`POST /login`**: Validates credentials, issues JWT authorization token.
* **`POST /refresh-token`**: Extends access token life.
* **`POST /reset-password`**: Mocks password updates for ease of offline operations.

#### 2. Users Dashboard Tracker: [users.py](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/backend/app/api/endpoints/users.py)
* Route Prefix: `/api/v1/users`
* **`GET /profile`**: Retrieves details of the logged-in user.
* **`PUT /update-profile`**: Updates biometrics, recalculates age/BMI.
* **`GET /metrics`**: Pulls historical log telemetry charts data.
* **`POST /metrics`**: Logs daily increments (cups of water, intake meals) or adds new weight entries.

#### 3. Disease Directory: [diseases.py](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/backend/app/api/endpoints/diseases.py)
* Route Prefix: `/api/v1/diseases`
* **`GET /`**: Lists all diseases (supports search filters).
* **`GET /{id}`**: Fetches details for a single disease profile.
* **`POST /`**, **`PUT /{id}`**, **`DELETE /{id}`** (Admin Only): Allows managing disease list templates.

#### 4. Food Database Explorer: [foods.py](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/backend/app/api/endpoints/foods.py)
* Route Prefix: `/api/v1/foods`
* **`GET /`**: Lists foods (supports text searches and category filters).
* **`GET /{id}`**: Detailed macro/micro profile for a specific food.
* **`POST /`**, **`PUT /{id}`**, **`DELETE /{id}`** (Admin Only): Allows CRUD operations on food item directory.

#### 5. AI Recommendations Manager: [recommendations.py](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/backend/app/api/endpoints/recommendations.py)
* Route Prefix: `/api/v1/recommendations`
* **`POST /generate`**: (Auth users) Generates a personalized single-day nutrition target & meal plan. If request body is empty, it fallback-reads user profile database parameters.
* **`POST /guest-generate`**: (Guest users) Generates recommendations based purely on variables sent in request payload.

#### 6. Custom Meal Planner: [meal_plans.py](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/backend/app/api/endpoints/meal_plans.py)
* Route Prefix: `/api/v1/meal-plans`
* **`GET /`**: Pulls saved history logs of diet plans.
* **`POST /`**: Commits a generated schedule layout as saved.
* **`POST /generate`**: Formulates a multi-day schedule (`DAILY`, `WEEKLY`, or `MONTHLY`). Recursively requests meal generation with calorie variances (+/- 80 kcal) to prevent repetitiveness.

#### 7. Health & Progress Reports Generator: [reports.py](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/backend/app/api/endpoints/reports.py)
* Route Prefix: `/api/v1/reports`
* **`GET /pdf`**: Stream-downloads a beautiful clinical-grade PDF summary of user metrics and latest meal plans (delegates compilation to ReportLab).
* **`GET /csv`**: Downloads historical weight, calorie, and hydration logs in standard CSV table format.

#### 8. Administrator Controls Panel: [admin.py](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/backend/app/api/endpoints/admin.py)
* Route Prefix: `/api/v1/admin`
* **`GET /users`**: Lists all active/suspended platform user profiles.
* **`PUT /users/{id}/suspend`**: Suspends/unsuspends accounts.
* **`DELETE /users/{id}`**: Erases users permanently.
* **`GET /analytics`**: Telescopes telemetry parameters (disease keywords counters, popular foods, user volumes).
* **`POST /model/retrain`**: Triggers ML model retraining.
* **`POST /dataset/upload`**: Parses uploaded CSV datasets containing new food entries.

---

### B. Machine Learning Engine
Located in: [engine.py](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/backend/app/ml/engine.py)

This file contains the core AI logic of the application:
1. **Biometric Calculators (`calculate_bmi`)**:
   * Evaluates BMI value: $\text{BMI} = \text{weight (kg)} / (\text{height (m)})^2$.
   * Maps category: *Underweight* (<18.5), *Normal* (<25.0), *Overweight* (<30.0), and *Obese* (>=30.0).
2. **Caloric Target Calculator (`calculate_user_targets`)**:
   * Uses the **Mifflin-St Jeor Equation** to compute BMR (Basal Metabolic Rate):
     $$\text{BMR (Male)} = 10 \times \text{weight} + 6.25 \times \text{height} - 5 \times \text{age} + 5$$
     $$\text{BMR (Female)} = 10 \times \text{weight} + 6.25 \times \text{height} - 5 \times \text{age} - 161$$
   * Multiplies BMR by activity factor to get TDEE (Total Daily Energy Expenditure):
     * *Sedentary*: 1.2, *Lightly Active*: 1.375, *Moderately Active*: 1.55, *Very Active*: 1.725, *Super Active*: 1.9.
   * Adjusts target calories based on goals (Deficit for Weight Loss, Surplus for Weight Gain) and conditions (Obesity caps calorie adjustment).
   * Restricts protein multiplier for Kidney Disease patients (0.8g/kg vs normal 1.2–1.8g/kg).
   * Restricts fluid targets for Kidney/Heart Disease to prevent fluid overload (capped at 2.0L).
3. **Dietary Preferences Filter (`filter_foods_by_preference`)**:
   * Drops non-compatible items from potential selection pool (e.g. Meat/Seafood for vegetarians; Meat/Seafood/Dairy/Eggs for vegans; high carbohydrates for Keto).
4. **Scoring Recommendations Logic (`recommend_meals`)**:
   * **Disease Restrictions**: Explicitly scans food ingredients against disease guidelines (e.g. filters sugar > 12g for Diabetes, sodium > 180mg for Hypertension, potassium > 300mg for Kidney Disease).
   * **NearestNeighbors Similarity Matching**: Formulates user profile vector from gender and disease tags. Uses a pre-trained TF-IDF vectorizer + NearestNeighbors model (`NearestNeighbors(metric="cosine")`) to fetch closest match foods.
   * **Nutritional Alignment**: Calculates the cosine similarity of the macronutrient split (Ratio of Carb/Protein/Fat calories) of each food against the user's targeted macro distribution.
   * **Plate Compilation**: Divides daily calories into breakfast (25%), morning snack (10%), lunch (35%), evening snack (10%), and dinner (20%), selecting foods matching these targets.
5. **Admin Retraining Script (`retrain_model_in_db`)**:
   * Dynamically rebuilds description strings for foods using their categories and recommended disease compatibility mappings.
   * Re-fits a new `TfidfVectorizer` and `NearestNeighbors` instance, and writes updated pickle serialized models (`diet_model.pkl` and `diet_vectorizer.pkl`) back to the [dataset/](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/dataset) directory.

---

### C. Services & Helpers
* **PDF Report Compilation**: [pdf_generator.py](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/backend/app/services/pdf_generator.py)
  * Uses `reportlab.platypus` to layout document flowables.
  * Formats headers, profile summary grid, BMI analytics comparisons, nutritional split tables, allowed/avoided directories, and health recommendations.

---

## 📱 4. Frontend Architecture (Flutter App)

The frontend is built as a responsive Flutter app.
* **Entry Point**: [main.dart](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/main.dart) - Installs state Providers and maps URL endpoints/routes.
* **Network layer Client**: [api_service.dart](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/services/api_service.dart) - Manages standard http calls and attaches JWT credentials from local memory storage (`SharedPreferences`).

### A. State Management (Providers)
Providers decouple logic and notify changes to listening UI screen widgets:

| Provider Class | Code Location | Key Properties | Main Functions |
| :--- | :--- | :--- | :--- |
| **`AuthProvider`** | [`auth_provider.dart`](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/providers/auth_provider.dart) | `userProfile` (Map), `isAuthenticated` (bool), `isAdmin` (bool), `isLoading` | `login()`, `register()`, `fetchProfile()`, `updateProfile()`, `logout()`, `checkToken()` (reads local storage tokens on boot) |
| **`DietProvider`** | [`diet_provider.dart`](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/providers/diet_provider.dart) | `diseases` (List), `foods` (List), `metricLogs` (List), `todayWaterIntake` (double), `todayCalorieIntake`, `todayProteinIntake` | `fetchDiseases()`, `fetchFoods()`, `logTelemetry()` (records cups/meals data), `generatePlanSchedule()` (creates multi-day plans), `saveMealPlan()` |
| **`AIDietProvider`** | [`ai_diet_provider.dart`](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/providers/ai_diet_provider.dart) | `generatedPlan` (Map), `planHistory` (List) | `generateAuthPlan()` (authenticated profile inputs), `generateGuestPlan()` (pure manual inputs), `saveCurrentPlan()` |
| **`AdminProvider`** | [`admin_provider.dart`](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/providers/admin_provider.dart) | `users` (List), `analytics` (Map) | `fetchUsers()`, `toggleUserSuspension()`, `deleteUser()`, `fetchAnalytics()`, `retrainModel()`, `uploadFoodDataset()` (uploads CSV raw bytes) |

---

### B. Screens Directory (Views)
All screens are inside [frontend/lib/screens/](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/screens):

#### 1. Home & Central Navigation Hub: [`dashboard_screen.dart`](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/screens/dashboard_screen.dart)
* **What it does**: Houses the master controller and builds the screen layout dynamically.
  * **On Mobile**: Renders a fixed `BottomNavigationBar`.
  * **On Web/Desktop**: Renders a sidebar `NavigationRail` for wide resolutions.
* **HomeScreenBody Widgets**:
  * Displays today's hydration circle progress and calorie trackers.
  * Provides shortcut action buttons (+ cup of water, + active calories tracker log).
  * Renders a `MetricChart` showing historical trends for body weight and caloric intake.
  * Lists active diet warnings and general health recommendations.

#### 2. Biometric Calculator Wizard: [`ai_diet_planner_screen.dart`](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/screens/ai_diet_planner_screen.dart)
* **What it does**: Step-by-step biometric input form (Age, Height, Weight, Gender, Goal, Conditions, Preferences).
* **Core Functions**:
  * Pre-fills fields if the user is logged in.
  * Triggers backend recommendation engines (`/generate` or `/guest-generate`).
  * Renders target metrics cards (Calories, Protein, Water, BMI indicator).
  * Displays Breakfast, Lunch, and Dinner recommendations.
  * Shows "Foods to Avoid" (with warnings) and custom health tips.
  * Provides a button to save the current plan (toggles registration modal for guests).

#### 3. Long Term Diet Planner: [`meal_planner_screen.dart`](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/screens/meal_planner_screen.dart)
* **What it does**: Multi-day scheduling wizard for registered users.
* **Core Functions**:
  * Allows choosing plan durations (Daily, 7-Day Weekly, or 30-Day Monthly rotating).
  * Renders horizontal day selection chips (e.g. Day 1, Day 2, Day 3) to view rotating daily menus.
  * Connects to `/reports/pdf` to export generated schedules as PDFs.
  * Allows saving generated templates into account profiles.

#### 4. Medical Guidelines Index: [`disease_screens.dart`](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/screens/disease_screens.dart)
* **What it does**: Directory mapping disease templates.
* **Core Functions**:
  * Displays a search input list to query diseases from the database.
  * Details causes, symptoms, and prevention strategies.
  * Separates foods into **Recommended**, **Moderation**, and **Avoid** sections.
  * Includes a "Favorite" action toggle.

#### 5. Nutritional Database Explorer: [`food_screens.dart`](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/screens/food_screens.dart)
* **What it does**: Ingredient dictionary search.
* **Core Functions**:
  * Allows searching food items or filtering by category chips (Fruits, Vegetables, etc.).
  * Renders a responsive grid list.
  * Displays circular percent graphics of core macros (Carbohydrates, Protein, Fat) along with micro-nutrition tables (Sodium, Calcium, etc.).

#### 6. Profile Configuration Page: [`profile_screen.dart`](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/screens/profile_screen.dart)
* **What it does**: Form to edit personal info, credentials, and settings.
* **Core Functions**:
  * Updates profile details via backend API `/update-profile`.
  * Shows "Guest Mode" widgets prompting registration if unauthenticated.
  * Handles standard "Logout" action.

#### 7. Admin Dashboard Screen: [`admin_dashboard.dart`](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/screens/admin_dashboard.dart)
* **What it does**: Dashboard showing telemetry and administrative actions.
* **Core Tabs**:
  * **Analytics**: Charts showing active users, recommendation accuracy, and most searched diseases.
  * **Users Tab**: Table of registered users, with action buttons to suspend/unsuspend or delete accounts.
  * **Upload Dataset Tab**: Multi-line textbox to paste CSV format datasets containing raw food macros, and submit them directly to the database.
  * **ML Models Tab**: Status card showing ML model configurations, with a button to trigger model retraining.

#### 8. Portal & Authentication Gates: [`auth_screens.dart`](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/screens/auth_screens.dart)
* **What it does**: Login and registration forms.

#### 9. Splash App Boot Screen: [`splash_screen.dart`](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/screens/splash_screen.dart)
* **What it does**: Handles startup checks and redirects to dashboard (`HomeDashboard`).

---

### C. Reusable UI Components
Located in [frontend/lib/widgets/](file:///c:/Users/adith/Downloads/nutria-main%20%281%29/nutria-main/frontend/lib/widgets):
* **`responsive_layout.dart`**: Renders different layouts for mobile (below 768px width) and web/desktop.
* **`auth_modal.dart`**: Dialog popups prompting registration/login.
* **`nutrition_card.dart`**: Small cards displaying food macro ratios.
* **`metric_chart.dart`**: Custom paint canvases drawing historical telemetry line charts.

---

## ⚡ 5. Master Workflows (Quick Viva Study Guide)

Be prepared to answer how these major system workflows work step-by-step:

### Workflow A: Dynamic AI Diet Plan Generation
1. The user inputs their details (e.g. 28-year-old male, 180cm, 85kg, moderately active, Vegan preference, Diabetes condition) on the screen and clicks **Generate**.
2. The frontend sends this payload via `post('/recommendations/generate', body)`.
3. The backend API:
   * **Calculates Targets**: Calls `calculate_user_targets()` to compute BMR using Mifflin-St Jeor. For a moderately active user, it scales the BMR by $1.55$. It flags them as overweight/obese and adjusts calorie targets.
   * **Filters Dietary Preferences**: Drops animal products from the food pool because of the *Vegan* preference flag.
   * **Applies Disease Rules**: Filters out food items with sugar > 12g because of the *Diabetes* flag.
   * **Calculates ML Similarity**: Translates the user profile (gender + diseases) into a text query, fits it through the `TF-IDF vectorizer`, and uses the `NearestNeighbors` model to score and match food items.
   * **Calculates Nutritional Alignment**: Runs cosine similarity on the macro ratios of the remaining food pool against the user's targeted split.
   * **Assembles Meal Schedule**: Groups and ranks foods by score, allocating them into Breakfast, Lunch, Snack, and Dinner lists, then returns the result.
4. The frontend receives the JSON, updates the `AIDietProvider` state, and displays the personalized diet plan, recommended foods, foods to avoid, and health tips on the screen.

### Workflow B: Dataset Updates & Model Retraining
1. The administrator pastes a new CSV food dataset on the **Upload Dataset** tab and clicks **Upload**.
2. The frontend reads the CSV file contents as bytes and calls `uploadFoodDataset()`, posting the multipart file to `/admin/dataset/upload`.
3. The backend parses the CSV table columns (macros, category, names), check-validates structure parameters, and imports new foods or updates existing ones.
4. The administrator goes to the **ML Models** tab and clicks **Retrain**.
5. The backend:
   * Queries all foods and disease recommendations from the database.
   * Fits a new TF-IDF vectorizer and NearestNeighbors similarity matrix.
   * Dumps the updated models to `diet_model.pkl` and `diet_vectorizer.pkl`.
   * Refreshes the active memory model structures.
6. The admin tab displays the updated recommendation accuracy telemetry.

---

## 💡 Key Terms & Viva Cheat Sheet
* **Mifflin-St Jeor Equation**: The gold-standard clinical formula used by the app to calculate BMR based on gender, age, height, and weight.
* **TDEE (Total Daily Energy Expenditure)**: Calculated by multiplying BMR by an activity multiplier. It represents the total daily calories the user burns.
* **Nearest Neighbors & Cosine Similarity**: The ML approach used. Instead of hardcoding rules, it uses a text-based similarity matrix (TF-IDF vector representation of user profiles and food tags) to find matching foods.
* **JWT (JSON Web Token)**: Used for secure user sessions. The backend issues a token upon login/registration, which the frontend saves in local storage and includes in the header (`Authorization: Bearer <token>`) of subsequent API calls.
* **State Management (Provider)**: The Flutter state pattern used. Providers separate UI views from API fetching code, ensuring screens rebuild automatically when data changes.
* **ReportLab**: A Python library used on the backend to generate PDF documents dynamically from database content.
