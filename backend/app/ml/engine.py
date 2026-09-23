import numpy as np
import pandas as pd
from sklearn.metrics.pairwise import cosine_similarity
from typing import List, Dict, Any, Tuple, Optional
from sqlalchemy.orm import Session
from app.models.models import Food, Disease, DiseaseFoodCompatibility
import os
import joblib

# Load scikit-learn models
BASE_DIR = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MODEL_PATH = os.path.join(BASE_DIR, "..", "dataset", "diet_model.pkl")
VECTORIZER_PATH = os.path.join(BASE_DIR, "..", "dataset", "diet_vectorizer.pkl")

# Clinical diet recommender model (diet_recommender.pkl)
CLINICAL_MODEL_PATH = os.path.join(BASE_DIR, "..", "model", "diet_recommender.pkl")
if not os.path.exists(CLINICAL_MODEL_PATH):
    CLINICAL_MODEL_PATH = os.path.join(BASE_DIR, "..", "dataset", "diet_recommender.pkl")

try:
    diet_model = joblib.load(MODEL_PATH)
    diet_vectorizer = joblib.load(VECTORIZER_PATH)
except Exception as e:
    print(f"WARNING: Failed to load NearestNeighbors model/vectorizer: {e}")
    diet_model = None
    diet_vectorizer = None

try:
    clinical_artifacts = joblib.load(CLINICAL_MODEL_PATH)
    clinical_model = clinical_artifacts.get('model')
    clinical_encoder = clinical_artifacts.get('encoder')
    clinical_input_features = clinical_artifacts.get('input_features', [])
    clinical_target_features = clinical_artifacts.get('target_features', [])
    clinical_lookup_data = clinical_artifacts.get('lookup_data')
except Exception as e:
    print(f"WARNING: Failed to load clinical diet recommender model: {e}")
    clinical_model = None
    clinical_encoder = None
    clinical_input_features = None
    clinical_target_features = None
    clinical_lookup_data = None


def _parse_food_string(raw: Any) -> List[str]:
    """Parse comma-separated food strings into clean lists of food names."""
    if not raw or pd.isna(raw):
        return []
    items = [item.strip() for item in str(raw).split(",") if item.strip()]
    cleaned = []
    for it in items:
        lower = it.lower()
        if lower in ["none", "none routinely", "n/a", "no restriction", "not specified"]:
            continue
        cleaned.append(it)
    return cleaned


def age_to_category(age: Any) -> str:
    """Map age to clinical category/age_group."""
    if age is None:
        return "Adult"
    try:
        age_int = int(age)
    except (ValueError, TypeError):
        return "Adult"
    if age_int < 13:
        return "Child"
    elif age_int < 20:
        return "Teen"
    elif age_int >= 60:
        return "Senior"
    return "Adult"


def get_clinical_diseases_list() -> List[str]:
    """Get list of all 120 clinical diseases supported in the ML model."""
    if clinical_encoder is not None and len(clinical_encoder.categories_) > 0:
        return sorted([str(d) for d in clinical_encoder.categories_[0]])
    return []


def match_clinical_disease(query_disease: str) -> Optional[str]:
    """Fuzzy / substring / alias match user input disease to model's exact disease name."""
    if not query_disease or clinical_encoder is None or len(clinical_encoder.categories_) == 0:
        return None
    diseases = [str(d) for d in clinical_encoder.categories_[0]]
    q = str(query_disease).strip().lower()

    # 1. Exact case-insensitive match
    for d in diseases:
        if d.lower() == q:
            return d

    # 2. Keyword / alias mapping
    alias_map = {
        "diabetes type 2": "Diabetes Type 2",
        "type 2 diabetes": "Diabetes Type 2",
        "diabetes type 1": "Diabetes Type 1",
        "type 1 diabetes": "Diabetes Type 1",
        "diabetes": "Diabetes Type 2",
        "sugar": "Diabetes Type 2",
        "hypertension": "Hypertension",
        "bp": "Hypertension",
        "high blood pressure": "Hypertension",
        "kidney": "Chronic Kidney Disease Stage 1-2",
        "cholesterol": "Hypercholesterolemia",
        "asthma": "Asthma",
        "gerd": "GERD",
        "acid reflux": "GERD",
        "obesity": "Obesity Class 1",
        "thyroid": "Hypothyroidism",
        "gout": "Gout",
        "anemia": "Iron Deficiency Anemia"
    }
    for alias, target in alias_map.items():
        if alias == q or alias in q:
            for d in diseases:
                if d.lower() == target.lower():
                    return d

    # 3. Substring match
    for d in diseases:
        if q in d.lower() or d.lower() in q:
            return d

    return None


def get_clinical_diet_recommendation(
    disease: str,
    gender: str = "Any",
    category: str = "Adult",
    age_group: str = "Adult",
    disease_stage: str = "Early"
) -> Optional[Dict[str, Any]]:
    """Query NearestNeighbors clinical recommender model (diet_recommender.pkl)."""
    if clinical_model is None or clinical_encoder is None or clinical_lookup_data is None:
        return None

    matched_disease = match_clinical_disease(disease)
    if not matched_disease:
        matched_disease = disease  # Fallback to query string

    # Normalize demographic inputs
    g = gender.strip().capitalize() if gender else "Any"
    if g not in ["Male", "Female"]:
        g = "Any"
    cat = category.strip().capitalize() if category else "Adult"
    grp = age_group.strip().capitalize() if age_group else "Adult"
    stage = disease_stage.strip().capitalize() if disease_stage else "Early"

    query_df = pd.DataFrame([{
        'Disease_Name': matched_disease,
        'gender': g,
        'category': cat,
        'age_group': grp,
        'disease_stage': stage
    }])

    try:
        query_vector = clinical_encoder.transform(query_df)
        _, indices = clinical_model.kneighbors(query_vector)
        match_index = indices[0][0]
        rec = clinical_lookup_data.iloc[match_index]

        return {
            "disease": matched_disease,
            "matched_profile": {
                "gender": g,
                "category": cat,
                "age_group": grp,
                "disease_stage": stage
            },
            "eat_fruits": _parse_food_string(rec.get('eat_fruits', '')),
            "eat_proteins": _parse_food_string(rec.get('eat_protiens', '')),
            "eat_grains": _parse_food_string(rec.get('Eat_grains', '')),
            "light_fruits": _parse_food_string(rec.get('light_fruits', '')),
            "light_vegetables": _parse_food_string(rec.get('light_vegitable', '')),
            "light_other_foods": _parse_food_string(rec.get('Light_other_foods', '')),
            "avoid_fruits": _parse_food_string(rec.get('avoid_fruits', '')),
            "avoid_vegetables": _parse_food_string(rec.get('avoid_vegetable', '')),
            "avoid_other_foods": _parse_food_string(rec.get('avoid_other_foods', ''))
        }
    except Exception as e:
        print(f"Error querying clinical recommender: {e}")
        return None


def calculate_bmi(weight: float, height: float) -> Tuple[float, str]:
    """Calculate BMI and return its category."""
    if not weight or not height:
        return 0.0, "Unknown"
    # height is in cm, weight in kg
    height_m = height / 100.0
    bmi = float(weight / (height_m ** 2))
    
    if bmi < 18.5:
        category = "Underweight"
    elif bmi < 25.0:
        category = "Normal"
    elif bmi < 30.0:
        category = "Overweight"
    else:
        category = "Obese"
        
    return round(bmi, 2), category

def calculate_user_targets(
    age: int, 
    gender: str, 
    height: float, 
    weight: float, 
    activity_level: str,
    dietary_preference: str,
    disease_conditions: List[str],
    goal: str = "MAINTENANCE"
) -> Dict[str, Any]:
    """
    Calculate BMR, TDEE, Calorie, Protein, and Water targets.
    Formula: Mifflin-St Jeor Equation
    """
    # Fallbacks for safety
    age = age or 30
    gender = (gender or "MALE").upper()
    height = height or 170.0
    weight = weight or 70.0
    activity_level = (activity_level or "MODERATELY_ACTIVE").upper()
    dietary_preference = (dietary_preference or "NONE").upper()
    disease_conditions = disease_conditions or []
    goal = (goal or "MAINTENANCE").upper()

    # BMR calculation
    if gender == "MALE":
        bmr = 10.0 * weight + 6.25 * height - 5.0 * age + 5.0
    else:
        bmr = 10.0 * weight + 6.25 * height - 5.0 * age - 161.0

    # Activity factor
    activity_factors = {
        "SEDENTARY": 1.2,
        "LIGHTLY_ACTIVE": 1.375,
        "MODERATELY_ACTIVE": 1.55,
        "VERY_ACTIVE": 1.725,
        "SUPER_ACTIVE": 1.9
    }
    factor = activity_factors.get(activity_level, 1.2)
    tdee = bmr * factor

    # Adjust calorie target based on BMI & diseases
    bmi, bmi_category = calculate_bmi(weight, height)
    calorie_adjustment = 1.0
    if bmi_category == "Obese":
        calorie_adjustment = 0.8  # Caloric deficit for weight loss
    elif bmi_category == "Underweight":
        calorie_adjustment = 1.15 # Caloric surplus for muscle/weight gain
    
    # Goal-based calorie adjustment
    if goal == "WEIGHT_LOSS":
        calorie_adjustment = min(calorie_adjustment, 0.85)
    elif goal == "WEIGHT_GAIN":
        calorie_adjustment = max(calorie_adjustment, 1.15)
    elif goal == "DISEASE_MANAGEMENT":
        pass  # Use existing disease-based adjustments
    # MAINTENANCE = 1.0 (no change)

    # Obesity specific restriction
    if "Obesity" in disease_conditions:
        calorie_adjustment = min(calorie_adjustment, 0.8)

    daily_calories = round(tdee * calorie_adjustment, 0)

    # Protein target (grams per kg of body weight)
    protein_multiplier = 1.2
    if activity_level in ["VERY_ACTIVE", "SUPER_ACTIVE"]:
        protein_multiplier = 1.8
    elif activity_level == "MODERATELY_ACTIVE":
        protein_multiplier = 1.5
        
    if dietary_preference == "HIGH_PROTEIN":
        protein_multiplier = max(protein_multiplier, 1.8)
        
    if "Kidney Disease" in disease_conditions:
        protein_multiplier = 0.8 # Restricted protein for renal health
        
    daily_protein = round(weight * protein_multiplier, 1)

    # Water intake recommendation (Liters)
    # 33ml per kg + extra for activity
    base_water = weight * 0.033
    activity_water_bonus = 0.0
    if activity_level in ["MODERATELY_ACTIVE", "VERY_ACTIVE", "SUPER_ACTIVE"]:
        activity_water_bonus = 0.75
    daily_water = round(base_water + activity_water_bonus, 2)
    
    # Adjust for Kidney/Heart conditions if necessary (fluid restriction)
    if "Kidney Disease" in disease_conditions or "Heart Disease" in disease_conditions:
        daily_water = min(daily_water, 2.0) # Cap fluid intake

    # Target macronutrient splits (ratio of calories from Carb, Protein, Fat)
    macro_splits = {
        "NONE": [0.50, 0.20, 0.30],
        "VEGETARIAN": [0.55, 0.18, 0.27],
        "VEGAN": [0.60, 0.15, 0.25],
        "KETO": [0.05, 0.25, 0.70],
        "LOW_CARB": [0.15, 0.35, 0.50],
        "HIGH_PROTEIN": [0.35, 0.40, 0.25],
        "MEDITERRANEAN": [0.45, 0.20, 0.35],
        "GLUTEN_FREE": [0.50, 0.20, 0.30]
    }
    carb_ratio, prot_ratio, fat_ratio = macro_splits.get(dietary_preference, [0.50, 0.20, 0.30])

    return {
        "age": age,
        "bmi": bmi,
        "bmi_category": bmi_category,
        "daily_calories": daily_calories,
        "daily_protein": daily_protein,
        "daily_water": daily_water,
        "gender": gender,
        "macro_split": {
            "carbohydrates": carb_ratio,
            "protein": prot_ratio,
            "fat": fat_ratio
        }
    }

def filter_foods_by_preference(foods_df: pd.DataFrame, preference: str) -> pd.DataFrame:
    """Filter out foods that violate dietary preferences."""
    if foods_df.empty:
        return foods_df
        
    pref = preference.upper()
    if pref == "VEGAN":
        # Exclude meat, seafood, dairy, eggs (found in CATEGORY or by keyword)
        exclude_categories = ["MEAT", "SEAFOOD", "DAIRY"]
        df_filtered = foods_df[~foods_df['category'].isin(exclude_categories)]
        df_filtered = df_filtered[~df_filtered['name'].str.lower().str.contains('egg|cheese|milk|yogurt', na=False)]
        return df_filtered
    elif pref == "VEGETARIAN":
        # Exclude meat and seafood
        exclude_categories = ["MEAT", "SEAFOOD"]
        return foods_df[~foods_df['category'].isin(exclude_categories)]
    elif pref == "KETO":
        # Keto requires very low carb ratio
        # Let's filter out high carbohydrate foods like Grains, high-sugar fruits/beverages
        exclude_categories = ["BEVERAGES"] # exclude sodas/juices, water is fine
        df_filtered = foods_df[~foods_df['category'].isin(exclude_categories)]
        # Filter where carb per serving is high (> 15g) unless high fiber
        df_filtered = df_filtered[(df_filtered['carbohydrates'] - df_filtered['fiber']) <= 12]
        return df_filtered
    elif pref == "GLUTEN_FREE":
        # Avoid wheat, white bread, white rice
        df_filtered = foods_df[~foods_df['name'].str.lower().str.contains('wheat|white bread|flour|bread', na=False)]
        return df_filtered
    
    return foods_df

def recommend_meals(db: Session, user_targets: Dict[str, Any], disease_conditions: List[str], dietary_preference: str) -> Dict[str, Any]:
    """
    Main ML recommendation entry point.
    Calculates dynamic scores: score = nutritional_match + disease_compatibility + user_preference_match + calorie_alignment
    """
    # Load all foods from DB
    foods = db.query(Food).all()
    if not foods:
        return {
            "recommended_foods": [],
            "foods_to_avoid": [],
            "meal_plan": {
                "breakfast": [],
                "morning_snack": [],
                "lunch": [],
                "evening_snack": [],
                "dinner": []
            }
        }

    # Load disease database to check avoid lists & guidelines
    diseases = db.query(Disease).filter(Disease.name.in_(disease_conditions)).all()
    
    # Establish dynamic mappings
    disease_ids = [d.id for d in diseases]
    compatibilities = db.query(DiseaseFoodCompatibility).filter(
        DiseaseFoodCompatibility.disease_id.in_(disease_ids)
    ).all() if disease_ids else []
    
    compat_map = {} # (disease_name, food_name) -> compatibility_type
    for c in compatibilities:
        compat_map[(c.disease.name, c.food.name)] = c.compatibility_type

    # Convert foods to DataFrame for fast matrix math
    food_data = []
    for f in foods:
        food_data.append({
            "id": f.id,
            "name": f.name,
            "category": f.category.upper(),
            "calories": float(f.calories),
            "protein": float(f.protein),
            "carbohydrates": float(f.carbohydrates),
            "fat": float(f.fat),
            "fiber": float(f.fiber),
            "sugar": float(f.sugar),
            "sodium": float(f.sodium),
            "potassium": float(f.potassium),
            "calcium": float(f.calcium),
            "iron": float(f.iron),
            "serving_size": f.serving_size,
            "image_url": f.image_url,
            "vitamins": f.vitamins,
            "minerals": f.minerals
        })
    df_foods = pd.DataFrame(food_data)

    # 1. Filter out preferences
    df_eligible = filter_foods_by_preference(df_foods, dietary_preference)
    if df_eligible.empty:
        df_eligible = df_foods # Fallback to avoid empty plan

    # 2. Score mapping
    scores = pd.Series(0.0, index=df_eligible.index)

    # Retrieve clinical ML diet recommendations (from diet_recommender.pkl)
    user_age = user_targets.get("age", 30)
    user_gender = user_targets.get("gender", "Any")
    user_cat = age_to_category(user_age)

    clinical_rec = None
    clinical_avoid_keywords = set()
    clinical_eat_keywords = set()
    clinical_light_keywords = set()

    for cond in disease_conditions:
        rec = get_clinical_diet_recommendation(
            disease=cond,
            gender=user_gender,
            category=user_cat,
            age_group=user_cat,
            disease_stage="Early"
        )
        if rec:
            if clinical_rec is None:
                clinical_rec = rec
            for item in rec.get("avoid_fruits", []) + rec.get("avoid_vegetables", []) + rec.get("avoid_other_foods", []):
                cleaned_item = item.strip().lower()
                if cleaned_item:
                    clinical_avoid_keywords.add(cleaned_item)
            for item in rec.get("eat_fruits", []) + rec.get("eat_proteins", []) + rec.get("eat_grains", []):
                cleaned_item = item.strip().lower()
                if cleaned_item:
                    clinical_eat_keywords.add(cleaned_item)
            for item in rec.get("light_fruits", []) + rec.get("light_vegetables", []) + rec.get("light_other_foods", []):
                cleaned_item = item.strip().lower()
                if cleaned_item:
                    clinical_light_keywords.add(cleaned_item)

    # A. Disease Compatibility Scoring
    # Check if a food is in AVOID list. If yes, drop it or penalize heavily.
    avoid_food_ids = set()
    recommended_food_ids = set()
    
    for _, row in df_eligible.iterrows():
        food_name = row['name']
        food_id = row['id']
        
        # Check database compatibility table first
        is_avoided = False
        is_rec = False
        for dc in disease_conditions:
            status = compat_map.get((dc, food_name))
            if status == "AVOID":
                is_avoided = True
            elif status == "RECOMMENDED":
                is_rec = True
        
        # Hard check for disease rules if not explicit in DB
        if "Diabetes" in disease_conditions:
            if row['sugar'] > 12 or row['name'] == 'Soda' or row['name'] == 'Orange Juice':
                is_avoided = True
        if "Hypertension" in disease_conditions:
            if row['sodium'] > 180:
                is_avoided = True
        if "Kidney Disease" in disease_conditions:
            if row['potassium'] > 300 or row['sodium'] > 200:
                is_avoided = True
                
        # Check against clinical ML recommendations avoid items
        f_name_lower = food_name.lower()
        for avoid_kw in clinical_avoid_keywords:
            if avoid_kw and (avoid_kw == f_name_lower or avoid_kw in f_name_lower or f_name_lower in avoid_kw):
                is_avoided = True
                break

        if is_avoided:
            avoid_food_ids.add(food_id)
        if is_rec:
            recommended_food_ids.add(food_id)

    # Drop foods to avoid from active pool
    df_active = df_eligible[~df_eligible['id'].isin(avoid_food_ids)].copy()
    if df_active.empty:
        df_active = df_eligible.copy() # Avoid crashing

    # Reload scores series for filtered dataframe
    active_scores = pd.Series(0.0, index=df_active.index)

    # Recommended foods get +3.0 score bump
    for idx, row in df_active.iterrows():
        if row['id'] in recommended_food_ids:
            active_scores.loc[idx] += 3.0

    # Clinical ML Model eat & light boosts
    for idx, row in df_active.iterrows():
        f_name_lower = row['name'].lower()
        matched_eat = any(kw == f_name_lower or kw in f_name_lower or f_name_lower in kw for kw in clinical_eat_keywords if kw)
        if matched_eat:
            active_scores.loc[idx] += 3.5
        matched_light = any(kw == f_name_lower or kw in f_name_lower or f_name_lower in kw for kw in clinical_light_keywords if kw)
        if matched_light:
            active_scores.loc[idx] += 1.5

    # NearestNeighbors ML similarity scoring
    if diet_model is not None and diet_vectorizer is not None and foods:
        try:
            # Construct user profile text query
            query_words = [user_targets.get('gender', 'male').lower()]
            for cond in disease_conditions:
                query_words.append(cond.lower())
            query_str = " ".join(query_words)
            
            # TF-IDF Transform
            query_vec = diet_vectorizer.transform([query_str])
            
            # Predict nearest neighbors (up to n_samples_fit_ samples)
            n_samples = min(diet_model.n_samples_fit_, len(foods) * 10)
            distances, indices = diet_model.kneighbors(query_vec, n_neighbors=n_samples)
            distances = distances[0]
            indices = indices[0]
            
            # Compute similarity scores
            model_scores = {}
            for rank, idx_val in enumerate(indices):
                food_idx = idx_val % len(foods)
                distance = distances[rank]
                similarity = float(1.0 - distance) # Cosine similarity
                
                if food_idx not in model_scores or similarity > model_scores[food_idx]:
                    model_scores[food_idx] = similarity
                    
            # Add ML score bump to df_active rows
            for idx, row in df_active.iterrows():
                row_id = row['id']
                for list_idx, f in enumerate(foods):
                    if f.id == row_id:
                        if list_idx in model_scores:
                            active_scores.loc[idx] += model_scores[list_idx] * 3.0
                        break
        except Exception as e:
            print(f"Error executing ML model scoring: {e}")

    # B. Nutritional Match Scoring (Cosine Similarity)
    # Build user split [carbs, protein, fat] in calories ratio
    target_split = np.array([
        user_targets['macro_split']['carbohydrates'],
        user_targets['macro_split']['protein'],
        user_targets['macro_split']['fat']
    ]).reshape(1, -1)

    # Build foods macro splits in calories ratio
    food_macros = []
    for idx, row in df_active.iterrows():
        c_cals = row['carbohydrates'] * 4.0
        p_cals = row['protein'] * 4.0
        f_cals = row['fat'] * 9.0
        tot = c_cals + p_cals + f_cals
        if tot <= 0.0:
            food_macros.append([0.0, 0.0, 0.0])
        else:
            food_macros.append([c_cals / tot, p_cals / tot, f_cals / tot])
    
    if food_macros:
        food_macros_matrix = np.array(food_macros)
        # Calculate Cosine Similarity
        similarities = cosine_similarity(target_split, food_macros_matrix).flatten()
        # Scale similarity weight (up to +2.0)
        active_scores += similarities * 2.0

    # C. Calorie Alignment & Category Matching per Meal
    # We now group foods to select for meals:
    # Meal targets:
    daily_cals = user_targets['daily_calories']
    meal_targets = {
        "breakfast": daily_cals * 0.25,
        "morning_snack": daily_cals * 0.10,
        "lunch": daily_cals * 0.35,
        "evening_snack": daily_cals * 0.10,
        "dinner": daily_cals * 0.20
    }

    # Food Category mapping for meal suitability
    meal_categories = {
        "breakfast": ["GRAINS", "DAIRY", "FRUITS", "BEVERAGES"],
        "morning_snack": ["FRUITS", "NUTS", "SEEDS", "BEVERAGES"],
        "lunch": ["MEAT", "SEAFOOD", "VEGETABLES", "GRAINS", "DAIRY"],
        "evening_snack": ["FRUITS", "NUTS", "SEEDS", "BEVERAGES"],
        "dinner": ["MEAT", "SEAFOOD", "VEGETABLES", "GRAINS"]
    }

    meal_plan = {}
    
    # Store dynamic scores in active dataframe
    df_active['ml_score'] = active_scores

    for meal_name, target_cal in meal_targets.items():
        categories = meal_categories[meal_name]
        
        # Filter foods suited for this meal type
        df_meal_pool = df_active[df_active['category'].isin(categories)].copy()
        if df_meal_pool.empty:
            df_meal_pool = df_active.copy() # fallback

        # Calculate calorie alignment score: 1.0 - abs(food_cal - target) / target (cap min at -1.0)
        cal_aligns = []
        for idx, row in df_meal_pool.iterrows():
            c_diff = abs(row['calories'] - target_cal)
            align = 1.0 - (c_diff / target_cal if target_cal > 0 else 0)
            cal_aligns.append(max(align, -1.0))
        
        df_meal_pool['cal_alignment'] = cal_aligns
        # Total score for this specific meal
        df_meal_pool['total_meal_score'] = df_meal_pool['ml_score'] + df_meal_pool['cal_alignment']

        # Sort and select top items
        df_sorted = df_meal_pool.sort_values(by='total_meal_score', ascending=False)
        
        # Select items to represent a balanced plate (e.g. 1 core + 1 secondary/beverage)
        # For snack: 1 item. For lunch/dinner: 2-3 items. For breakfast: 2 items.
        meal_items = []
        picked_ids = set()
        
        if meal_name in ["breakfast", "lunch", "dinner"]:
            # Pick a main (MEAT/SEAFOOD/GRAINS) and a side (VEGETABLES/FRUITS/DAIRY)
            main_cats = ["MEAT", "SEAFOOD", "GRAINS"]
            side_cats = ["VEGETABLES", "FRUITS", "DAIRY", "BEVERAGES"]
            
            df_main = df_sorted[df_sorted['category'].isin(main_cats)]
            df_side = df_sorted[df_sorted['category'].isin(side_cats)]
            
            if not df_main.empty:
                main_item = df_main.iloc[0].to_dict()
                meal_items.append(main_item)
                picked_ids.add(main_item['id'])
            
            if not df_side.empty:
                # Pick a side not already added
                for _, side_row in df_side.iterrows():
                    if side_row['id'] not in picked_ids:
                        meal_items.append(side_row.to_dict())
                        break
        else:
            # Snack: just pick top 1-2 items
            if not df_sorted.empty:
                meal_items.append(df_sorted.iloc[0].to_dict())
                if len(df_sorted) > 1 and meal_name == "evening_snack":
                    meal_items.append(df_sorted.iloc[1].to_dict())

        # If we failed to pick anything, pick absolute top from pool
        if not meal_items and not df_sorted.empty:
            meal_items.append(df_sorted.iloc[0].to_dict())

        # Format foods back to schema model mapping fields
        meal_plan[meal_name] = [
            {
                "id": item["id"],
                "name": item["name"],
                "category": item["category"],
                "calories": float(item["calories"]),
                "protein": float(item["protein"]),
                "carbohydrates": float(item["carbohydrates"]),
                "fat": float(item["fat"]),
                "fiber": float(item["fiber"]),
                "sugar": float(item["sugar"]),
                "sodium": float(item["sodium"]),
                "potassium": float(item["potassium"]),
                "calcium": float(item["calcium"]),
                "iron": float(item["iron"]),
                "serving_size": item["serving_size"],
                "image_url": item["image_url"],
                "vitamins": item["vitamins"],
                "minerals": item["minerals"]
            }
            for item in meal_items
        ]

    # Overall recommended foods display (Top 5 ranked foods)
    df_all_sorted = df_active.sort_values(by='ml_score', ascending=False)
    recommended_foods = []
    for _, item in df_all_sorted.head(6).iterrows():
        recommended_foods.append({
            "id": int(item["id"]),
            "name": item["name"],
            "category": item["category"],
            "calories": float(item["calories"]),
            "protein": float(item["protein"]),
            "carbohydrates": float(item["carbohydrates"]),
            "fat": float(item["fat"]),
            "fiber": float(item["fiber"]),
            "sugar": float(item["sugar"]),
            "sodium": float(item["sodium"]),
            "potassium": float(item["potassium"]),
            "calcium": float(item["calcium"]),
            "iron": float(item["iron"]),
            "serving_size": item["serving_size"],
            "image_url": item["image_url"],
            "vitamins": item["vitamins"],
            "minerals": item["minerals"]
        })

    # Foods to avoid display (Top 5 avoided items)
    foods_to_avoid = []
    df_avoided = df_eligible[df_eligible['id'].isin(avoid_food_ids)]
    for _, item in df_avoided.head(6).iterrows():
        foods_to_avoid.append({
            "id": int(item["id"]),
            "name": item["name"],
            "category": item["category"],
            "calories": float(item["calories"]),
            "protein": float(item["protein"]),
            "carbohydrates": float(item["carbohydrates"]),
            "fat": float(item["fat"]),
            "fiber": float(item["fiber"]),
            "sugar": float(item["sugar"]),
            "sodium": float(item["sodium"]),
            "potassium": float(item["potassium"]),
            "calcium": float(item["calcium"]),
            "iron": float(item["iron"]),
            "serving_size": item["serving_size"],
            "image_url": item["image_url"],
            "vitamins": item["vitamins"],
            "minerals": item["minerals"]
        })

    return {
        "recommended_foods": recommended_foods,
        "foods_to_avoid": foods_to_avoid,
        "meal_plan": meal_plan,
        "clinical_diet": clinical_rec
    }


def generate_nutrition_tips(
    disease_conditions: List[str],
    goal: str,
    dietary_preference: str,
    bmi_category: str
) -> List[Dict[str, str]]:
    """
    Generate contextual AI nutrition tips based on user profile.
    Returns a list of tip dicts with icon, title, and description.
    """
    tips = []
    goal = (goal or "MAINTENANCE").upper()
    dietary_preference = (dietary_preference or "NONE").upper()

    # Universal hydration tip
    tips.append({
        "icon": "water_drop",
        "title": "Stay Hydrated",
        "description": "Drink at least 2.5L of water daily. Proper hydration supports metabolism, digestion, and nutrient absorption."
    })

    # Disease-specific tips
    if "Diabetes" in disease_conditions:
        tips.append({
            "icon": "no_food",
            "title": "Reduce Sugar Intake",
            "description": "Choose low glycemic index foods. Avoid refined sugars, white bread, and sweetened beverages to maintain stable blood glucose levels."
        })
        tips.append({
            "icon": "schedule",
            "title": "Eat at Regular Intervals",
            "description": "Spread your meals across the day with consistent timing to prevent blood sugar spikes and crashes."
        })

    if "Hypertension" in disease_conditions:
        tips.append({
            "icon": "salt",
            "title": "Limit Sodium Intake",
            "description": "Restrict daily sodium to under 1500mg. Avoid processed foods, canned soups, and salty snacks. Use herbs and spices for flavoring."
        })

    if "Kidney Disease" in disease_conditions:
        tips.append({
            "icon": "warning",
            "title": "Monitor Potassium & Phosphorus",
            "description": "Limit high-potassium foods like bananas and spinach. Avoid high-phosphorus dairy and processed foods to reduce kidney workload."
        })

    if "Heart Disease" in disease_conditions:
        tips.append({
            "icon": "favorite",
            "title": "Boost Omega-3 Fatty Acids",
            "description": "Include fatty fish like salmon and tuna 2-3 times per week. Omega-3s reduce arterial inflammation and lower triglycerides."
        })

    if "Thyroid Disorder" in disease_conditions or "Thyroid Disorders" in disease_conditions:
        tips.append({
            "icon": "restaurant",
            "title": "Ensure Adequate Selenium & Iodine",
            "description": "Seafood, eggs, and nuts are excellent sources. Cook cruciferous vegetables like broccoli rather than eating them raw."
        })

    if "PCOS" in disease_conditions:
        tips.append({
            "icon": "grain",
            "title": "Choose Low-GI Complex Carbs",
            "description": "Replace white rice and bread with oats, brown rice, and quinoa. Low-GI foods help manage insulin resistance in PCOS."
        })

    if "Anemia" in disease_conditions:
        tips.append({
            "icon": "iron",
            "title": "Consume More Iron-Rich Foods",
            "description": "Pair iron-rich foods like spinach and lean beef with Vitamin C sources (oranges, strawberries) to enhance absorption. Avoid tea or coffee with meals."
        })

    if "Obesity" in disease_conditions:
        tips.append({
            "icon": "fitness_center",
            "title": "Create a Sustainable Calorie Deficit",
            "description": "Focus on nutrient-dense, low-calorie foods. Fill half your plate with vegetables and choose lean proteins to stay full longer."
        })

    if "Fatty Liver" in disease_conditions:
        tips.append({
            "icon": "local_bar",
            "title": "Avoid Added Sugars & Alcohol",
            "description": "High fructose corn syrup and alcohol accelerate liver fat accumulation. Follow a Mediterranean-style diet for liver protection."
        })

    if "Arthritis" in disease_conditions:
        tips.append({
            "icon": "healing",
            "title": "Eat Anti-Inflammatory Foods",
            "description": "Prioritize omega-3 rich fish, berries, leafy greens, and nuts. Avoid refined sugars, fried foods, and excessive red meat."
        })

    # Goal-specific tips
    if goal == "WEIGHT_LOSS":
        tips.append({
            "icon": "trending_down",
            "title": "Increase Fiber Intake",
            "description": "High-fiber foods like oats, legumes, and vegetables increase satiety and help you naturally eat fewer calories."
        })

    if goal == "WEIGHT_GAIN":
        tips.append({
            "icon": "trending_up",
            "title": "Caloric Surplus with Quality",
            "description": "Add nutrient-dense calorie sources: avocados, nuts, olive oil, and whole grains. Eat 5-6 smaller meals throughout the day."
        })

    # BMI-specific tips
    if bmi_category == "Obese":
        tips.append({
            "icon": "monitor_weight",
            "title": "Control Portion Sizes",
            "description": "Use smaller plates and measure servings. Aim for gradual weight loss of 0.5-1kg per week for sustainable results."
        })
    elif bmi_category == "Underweight":
        tips.append({
            "icon": "restaurant_menu",
            "title": "Increase Meal Frequency",
            "description": "Eat 5-6 balanced meals daily with healthy calorie-dense foods. Include protein with every meal for muscle development."
        })

    # Dietary preference tips
    if dietary_preference == "VEGAN":
        tips.append({
            "icon": "eco",
            "title": "Monitor B12 & Protein",
            "description": "Plant-based diets may lack Vitamin B12 and complete proteins. Consider fortified foods and combine legumes with grains."
        })
    elif dietary_preference == "VEGETARIAN":
        tips.append({
            "icon": "eco",
            "title": "Diversify Protein Sources",
            "description": "Combine dairy, legumes, nuts, and seeds throughout the day to meet all essential amino acid requirements."
        })

    return tips


def retrain_model_in_db(db: Session, model_path: str, vectorizer_path: str) -> Tuple[bool, str]:
    """
    Retrain the recommendation model on current database foods & diseases (Admin only).
    """
    try:
        from sklearn.feature_extraction.text import TfidfVectorizer
        from sklearn.neighbors import NearestNeighbors
        
        foods = db.query(Food).all()
        if not foods:
            return False, "No foods in database to retrain on."
            
        # Get recommended diseases for each food
        from app.models.models import DiseaseFoodCompatibility
        compatibilities = db.query(DiseaseFoodCompatibility).filter(
            DiseaseFoodCompatibility.compatibility_type == "RECOMMENDED"
        ).all()
        
        # Map food ID to recommended disease names
        food_diseases = {}
        for c in compatibilities:
            disease_name = c.disease.name.lower()
            fid = c.food_id
            if fid not in food_diseases:
                food_diseases[fid] = []
            food_diseases[fid].append(disease_name)
            
        # Common diseases vocab mapping to mirror the pre-trained vocabulary structure
        disease_vocab_map = {
            "diabetes": "diabetes mellitus type endocrine disease all category gender",
            "hypertension": "cardiovascular hypertension disease all category gender",
            "kidney disease": "chronic kidney disease all category gender",
            "fatty liver": "non alcoholic fatty liver disease all category gender",
            "anemia": "iron deficiency anemia blood disease all category gender",
            "arthritis": "rheumatoid arthritis musculoskeletal disease all category gender",
            "breast cancer": "breast cancer category disease female gender",
            "psoriasis": "psoriasis skin disease all category gender",
            "gerd": "gastroesophageal gastrointestinal reflux disease all category gender",
            "asthma": "asthma respiratory disease all category gender"
        }
        
        # Construct query strings for training
        descriptions = []
        for food in foods:
            diseases_list = food_diseases.get(food.id, [])
            terms = [food.category.lower()]
            for d in diseases_list:
                mapped_terms = disease_vocab_map.get(d, d)
                terms.append(mapped_terms)
                
            if not diseases_list:
                # Add default features if no specific recommended disease
                terms.append("all category gender")
                
            descriptions.append(" ".join(terms))
            
        # Fit vectorizer & NearestNeighbors model
        vectorizer = TfidfVectorizer()
        X = vectorizer.fit_transform(descriptions)
        
        model = NearestNeighbors(metric="cosine", algorithm="brute")
        model.fit(X)
        
        # Save models to file
        joblib.dump(model, model_path)
        joblib.dump(vectorizer, vectorizer_path)
        
        # Reload models in memory
        global diet_model, diet_vectorizer
        diet_model = model
        diet_vectorizer = vectorizer
        
        return True, f"Retrained model with {len(foods)} foods."
    except Exception as e:
        return False, f"Retraining failed: {str(e)}"
