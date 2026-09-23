import os
import json
import sqlite3
import pandas as pd

def parse_items(raw_series):
    """Aggregate unique comma-separated food items from a series."""
    items_set = set()
    for val in raw_series.dropna():
        for item in str(val).split(","):
            cleaned = item.strip()
            if cleaned and cleaned.lower() not in ["none", "none routinely", "n/a", "not specified"]:
                items_set.add(cleaned)
    return sorted(list(items_set))

def seed_clinical_diseases():
    base_dir = os.path.dirname(os.path.abspath(__file__))
    excel_path = os.path.join(base_dir, "..", "model", "Nutrition_Disease_Dataset_12000_RealWorld_Enriched.xlsx")
    db_path = os.path.join(base_dir, "nutridiet.db")

    if not os.path.exists(excel_path):
        print(f"Error: Dataset not found at {excel_path}")
        return

    print(f"Loading clinical dataset from {excel_path}...")
    df = pd.read_excel(excel_path)
    print(f"Loaded {len(df)} records. Extracting unique disease conditions...")

    conn = sqlite3.connect(db_path)
    cursor = conn.cursor()

    inserted_count = 0
    updated_count = 0

    grouped = df.groupby("Disease_Name")

    for disease_name, group in grouped:
        d_name = str(disease_name).strip()
        first_row = group.iloc[0]

        # Aggregate food lists
        rec_foods = parse_items(pd.concat([group["eat_fruits"], group["eat_protiens"], group["Eat_grains"]]))
        mod_foods = parse_items(pd.concat([group["light_fruits"], group["light_vegitable"], group["Light_other_foods"]]))
        avoid_foods = parse_items(pd.concat([group["avoid_fruits"], group["avoid_vegetable"], group["avoid_other_foods"]]))

        # Dietary guidelines
        diet_type = str(first_row.get("diet_type", "Balanced Clinical Diet"))
        sodium = first_row.get("sodium_limit_mg", "Standard")
        sugar = first_row.get("added_sugar_limit_g", "Minimal")
        fiber = first_row.get("fiber_target_g", "25-30")
        notes = str(first_row.get("notes", "")).strip()

        guidelines = (
            f"Dietary Protocol: {diet_type}. "
            f"Sodium Limit: {sodium} mg/day. "
            f"Added Sugar Limit: {sugar} g/day. "
            f"Target Fiber: {fiber} g/day. "
        )
        if notes and notes.lower() != "nan":
            guidelines += f"Clinical Notes: {notes}."

        description = f"Clinical nutritional profile and evidence-based dietary management for {d_name}."
        causes = f"Multifactorial metabolic, demographic, or physiological factors associated with {d_name}."
        symptoms = f"Clinical symptoms and dietary sensitivities characteristic of {d_name}."
        risk_factors = f"Genetic predisposition, dietary patterns, activity level, and lifestyle factors."
        prevention = f"Adherence to targeted nutrient protocols, glycemic/sodium control, and medical nutrition therapy."
        references = "Clinical Disease Nutrition Dataset 2026 (Enriched Real-World Multicentric Cohort)"

        rec_json = json.dumps(rec_foods)
        mod_json = json.dumps(mod_foods)
        avoid_json = json.dumps(avoid_foods)

        # Check if disease already exists
        cursor.execute("SELECT id FROM diseases WHERE LOWER(name) = LOWER(?)", (d_name,))
        row = cursor.fetchone()

        if row:
            # Update existing disease with enriched food lists and guidelines
            disease_id = row[0]
            cursor.execute("""
                UPDATE diseases 
                SET recommended_foods = ?,
                    moderation_foods = ?,
                    avoid_foods = ?,
                    nutritional_guidelines = ?,
                    references_info = ?
                WHERE id = ?
            """, (rec_json, mod_json, avoid_json, guidelines, references, disease_id))
            updated_count += 1
        else:
            # Insert new disease
            cursor.execute("""
                INSERT INTO diseases (
                    name, description, causes, symptoms, risk_factors, prevention,
                    recommended_foods, moderation_foods, avoid_foods,
                    nutritional_guidelines, references_info
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """, (
                d_name, description, causes, symptoms, risk_factors, prevention,
                rec_json, mod_json, avoid_json,
                guidelines, references
            ))
            inserted_count += 1

    conn.commit()
    conn.close()

    print(f"\nSeeding Complete!")
    print(f"• Newly Inserted Diseases: {inserted_count}")
    print(f"• Updated Existing Diseases: {updated_count}")
    print(f"• Total Processed Diseases: {inserted_count + updated_count}")

if __name__ == "__main__":
    seed_clinical_diseases()
