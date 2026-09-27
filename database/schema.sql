-- Database Schema for NutriDiet

-- Clean up existing tables
DROP TABLE IF EXISTS activity_logs CASCADE;
DROP TABLE IF EXISTS notifications CASCADE;
DROP TABLE IF EXISTS user_metrics CASCADE;
DROP TABLE IF EXISTS meal_plans CASCADE;
DROP TABLE IF EXISTS disease_food_compatibility CASCADE;
DROP TABLE IF EXISTS foods CASCADE;
DROP TABLE IF EXISTS diseases CASCADE;
DROP TABLE IF EXISTS users CASCADE;

-- Create Users Table
CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone_number VARCHAR(15),
    password_hash VARCHAR(255) NOT NULL,
    gender VARCHAR(10),
    date_of_birth DATE,
    age INT,
    height NUMERIC(5, 2), -- in cm
    weight NUMERIC(5, 2), -- in kg
    bmi NUMERIC(4, 2),
    activity_level VARCHAR(20), -- SEDENTARY, LIGHTLY_ACTIVE, MODERATELY_ACTIVE, VERY_ACTIVE, SUPER_ACTIVE
    dietary_preference VARCHAR(30), -- VEGETARIAN, VEGAN, KETO, LOW_CARB, HIGH_PROTEIN, MEDITERRANEAN, GLUTEN_FREE, NONE
    disease_conditions JSON, -- array of disease names/ids stored as JSON
    profile_picture VARCHAR(255),
    is_active BOOLEAN DEFAULT TRUE,
    is_admin BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create Diseases Table
CREATE TABLE diseases (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) UNIQUE NOT NULL,
    description TEXT NOT NULL,
    causes TEXT,
    symptoms TEXT,
    risk_factors TEXT,
    prevention TEXT,
    recommended_foods JSON,
    moderation_foods JSON,
    avoid_foods JSON,
    nutritional_guidelines TEXT,
    references_info TEXT,
    image_url VARCHAR(255)
);

-- Create Foods Table
CREATE TABLE foods (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) UNIQUE NOT NULL,
    category VARCHAR(50) NOT NULL, -- FRUITS, VEGETABLES, GRAINS, DAIRY, MEAT, SEAFOOD, NUTS, SEEDS, BEVERAGES
    calories NUMERIC(6, 2) NOT NULL, -- per serving
    protein NUMERIC(5, 2) NOT NULL, -- in grams
    carbohydrates NUMERIC(5, 2) NOT NULL, -- in grams
    fat NUMERIC(5, 2) NOT NULL, -- in grams
    fiber NUMERIC(5, 2) DEFAULT 0.0, -- in grams
    sugar NUMERIC(5, 2) DEFAULT 0.0, -- in grams
    sodium NUMERIC(6, 2) DEFAULT 0.0, -- in mg
    potassium NUMERIC(6, 2) DEFAULT 0.0, -- in mg
    calcium NUMERIC(6, 2) DEFAULT 0.0, -- in mg
    iron NUMERIC(5, 2) DEFAULT 0.0, -- in mg
    vitamins JSONB DEFAULT '{}'::jsonb, -- e.g., {"A": 100, "C": 50}
    minerals JSONB DEFAULT '{}'::jsonb,
    serving_size VARCHAR(50) NOT NULL, -- e.g., "100g", "1 medium", "1 cup"
    image_url VARCHAR(255)
);

-- Create Disease-Food Compatibility Table (Join table for custom scores/rules)
CREATE TABLE disease_food_compatibility (
    id SERIAL PRIMARY KEY,
    disease_id INT REFERENCES diseases(id) ON DELETE CASCADE,
    food_id INT REFERENCES foods(id) ON DELETE CASCADE,
    compatibility_type VARCHAR(20) NOT NULL, -- RECOMMENDED, MODERATION, AVOID
    notes TEXT,
    UNIQUE(disease_id, food_id)
);

-- Create Meal Plans Table
CREATE TABLE meal_plans (
    id SERIAL PRIMARY KEY,
    user_id INT REFERENCES users(id) ON DELETE CASCADE,
    name VARCHAR(100) NOT NULL,
    type VARCHAR(20) NOT NULL, -- DAILY, WEEKLY, MONTHLY
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    plan_data JSONB NOT NULL, -- contains daily meals structure
    is_saved BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create User Metrics Table (for tracking over time)
CREATE TABLE user_metrics (
    id SERIAL PRIMARY KEY,
    user_id INT REFERENCES users(id) ON DELETE CASCADE,
    date DATE NOT NULL DEFAULT CURRENT_DATE,
    weight NUMERIC(5, 2),
    bmi NUMERIC(4, 2),
    water_intake NUMERIC(4, 2) DEFAULT 0.0, -- in liters
    calorie_intake NUMERIC(6, 2) DEFAULT 0.0, -- in kcal
    protein_intake NUMERIC(5, 2) DEFAULT 0.0, -- in grams
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, date)
);

-- Create Notifications Table
CREATE TABLE notifications (
    id SERIAL PRIMARY KEY,
    user_id INT REFERENCES users(id) ON DELETE CASCADE,
    title VARCHAR(150) NOT NULL,
    message TEXT NOT NULL,
    type VARCHAR(30) NOT NULL, -- REMINDER_WATER, REMINDER_MEAL, HEALTH_TIP, SYSTEM
    is_read BOOLEAN DEFAULT FALSE,
    scheduled_time TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create Activity Logs Table
CREATE TABLE activity_logs (
    id SERIAL PRIMARY KEY,
    user_id INT REFERENCES users(id) ON DELETE SET NULL,
    action VARCHAR(100) NOT NULL,
    details TEXT,
    ip_address VARCHAR(45),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create Indexes for performance
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_foods_name ON foods(name);
CREATE INDEX idx_foods_category ON foods(category);
CREATE INDEX idx_diseases_name ON diseases(name);
CREATE INDEX idx_meal_plans_user ON meal_plans(user_id);
CREATE INDEX idx_user_metrics_user_date ON user_metrics(user_id, date);
CREATE INDEX idx_compat_disease_food ON disease_food_compatibility(disease_id, food_id);

-- ==========================================
-- SEED DATA
-- ==========================================

-- Seed admin user (password hash is bcrypt for 'admin123')
INSERT INTO users (full_name, email, password_hash, gender, is_admin)
VALUES ('System Admin', 'admin@nutridiet.com', '$2b$12$0xhTLgL5qMqRI0y7n0i1cOz/ZZ3HhA06fH4PaTAp7/0JoOn7rcbCu', 'MALE', TRUE);

-- Seed Diseases
INSERT INTO diseases (name, description, causes, symptoms, risk_factors, prevention, recommended_foods, moderation_foods, avoid_foods, nutritional_guidelines, references_info)
VALUES 
(
  'Diabetes', 
  'A chronic condition that affects how the body processes blood sugar (glucose).', 
  'Insulin resistance or inadequate insulin production.', 
  'Increased thirst, frequent urination, fatigue, blurry vision.', 
  'Obesity, sedentary lifestyle, family history, age.', 
  'Healthy diet, regular physical activity, maintaining normal weight.', 
  ARRAY['Broccoli', 'Spinach', 'Salmon', 'Oatmeal', 'Almonds', 'Chia Seeds', 'Blueberries', 'Green Tea'],
  ARRAY['Brown Rice', 'Whole Wheat Bread', 'Apple', 'Banana', 'Orange', 'Greek Yogurt'],
  ARRAY['White Rice', 'White Bread', 'Soda', 'Orange Juice', 'Cheddar Cheese', 'Whole Milk'],
  'Focus on low glycemic index foods, high fiber, moderate protein, and low simple sugars. Limit carbohydrates per meal and monitor portion sizes.',
  'American Diabetes Association (ADA) Guidelines 2026'
),
(
  'Hypertension', 
  'Also known as high blood pressure, a condition in which the force of the blood against the artery walls is too high.', 
  'High sodium intake, obesity, stress, genetics, lack of exercise.', 
  'Often silent, but severe cases cause headaches, shortness of breath, nosebleeds.', 
  'High salt diet, physical inactivity, alcohol, smoking.', 
  'Reduce sodium, eat potassium-rich foods, exercise, manage stress.', 
  ARRAY['Spinach', 'Banana', 'Avocado', 'Oatmeal', 'Blueberries', 'Salmon', 'Almonds', 'Broccoli'],
  ARRAY['Greek Yogurt', 'Whole Wheat Bread', 'Orange Juice', 'Cottage Cheese'],
  ARRAY['Cheddar Cheese', 'Soda', 'Lean Beef', 'Pork Loin', 'Salted Nuts'],
  'DASH Diet: High in potassium, calcium, and magnesium. Keep sodium intake under 1500mg per day. Limit saturated fats and processed meats.',
  'American Heart Association (AHA) Hypertension Guidelines'
),
(
  'Obesity', 
  'A complex disease involving an excessive amount of body fat.', 
  'Energy imbalance (eating more calories than burning), genetics, lack of sleep, sedentary lifestyle.', 
  'High BMI, excess body fat, breathlessness, fatigue.', 
  'Unhealthy diet, liquid calories, physical inactivity, certain medications.', 
  'Regular exercise, portion control, nutrient-dense low-calorie foods.', 
  ARRAY['Broccoli', 'Spinach', 'Salmon', 'Chicken Breast', 'Turkey Breast', 'Blueberries', 'Strawberries', 'Green Tea', 'Water'],
  ARRAY['Oatmeal', 'Brown Rice', 'Whole Wheat Bread', 'Greek Yogurt', 'Avocado', 'Almonds'],
  ARRAY['Soda', 'Cheddar Cheese', 'White Rice', 'White Bread', 'Whole Milk', 'Pork Loin'],
  'Maintain a caloric deficit. Focus on high-volume, low-calorie density foods like leafy greens. Ensure adequate protein intake to preserve lean mass.',
  'World Health Organization (WHO) Obesity Guidelines'
),
(
  'Kidney Disease', 
  'Gradual loss of kidney function, hindering the filtration of waste from the blood.', 
  'Diabetes, hypertension, glomerulonephritis.', 
  'Fatigue, swelling in ankles/hands, changes in urination, nausea.', 
  'Diabetes, high blood pressure, cardiovascular disease, smoking, obesity.', 
  'Control blood sugar, manage blood pressure, avoid excessive protein and salt.', 
  ARRAY['Apple', 'Blueberries', 'Strawberries', 'Cauliflower', 'Egg Whites', 'Cabbage', 'Water'],
  ARRAY['Chicken Breast', 'Turkey Breast', 'White Rice', 'White Bread', 'Green Tea'],
  ARRAY['Avocado', 'Spinach', 'Banana', 'Salmon', 'Almonds', 'Chia Seeds', 'Cheddar Cheese', 'Whole Milk', 'Greek Yogurt', 'Brown Rice', 'Oatmeal', 'Whole Wheat Bread', 'Orange Juice', 'Tomato', 'Potassium-rich foods'],
  'Limit sodium, potassium, and phosphorus. Maintain controlled, moderate protein intake. Restrict fluid intake if advised in advanced stages.',
  'National Kidney Foundation (NKF) KDOQI Guidelines'
),
(
  'Heart Disease', 
  'A range of conditions that affect the heart, including coronary artery disease.', 
  'Plaque buildup in the arteries (atherosclerosis), high cholesterol, high blood pressure.', 
  'Chest pain, shortness of breath, pain in the neck/jaw/back, numbness in limbs.', 
  'Smoking, high cholesterol, hypertension, diabetes, physical inactivity.', 
  'Heart-healthy diet (low saturated fat, high fiber), regular exercise, quit smoking.', 
  ARRAY['Salmon', 'Tuna', 'Oatmeal', 'Chia Seeds', 'Flaxseeds', 'Almonds', 'Walnuts', 'Blueberries', 'Spinach', 'Broccoli', 'Green Tea'],
  ARRAY['Avocado', 'Greek Yogurt', 'Brown Rice', 'Whole Wheat Bread', 'Chicken Breast', 'Turkey Breast'],
  ARRAY['Cheddar Cheese', 'Whole Milk', 'Soda', 'Pork Loin', 'White Bread', 'White Rice', 'Butter'],
  'Focus on omega-3 fatty acids, soluble fiber, and antioxidants. Strictly limit saturated fats to <7% of daily calories, and eliminate trans fats. Restrict sodium.',
  'AHA/ACC Dietary Guidelines for Cardiovascular Health'
),
(
  'Fatty Liver', 
  'An accumulation of fat in liver cells, often linked to metabolic syndrome.', 
  'Obesity, high blood sugar, insulin resistance, high levels of fats (triglycerides) in the blood.', 
  'Often asymptomatic; may cause fatigue or pain in the upper right abdomen.', 
  'High cholesterol, metabolic syndrome, type 2 diabetes, hypothyroidism.', 
  'Weight loss, avoiding alcohol and added sugars, consuming healthy fats.', 
  ARRAY['Broccoli', 'Spinach', 'Salmon', 'Oatmeal', 'Greek Yogurt', 'Green Tea', 'Avocado', 'Walnuts', 'Tuna'],
  ARRAY['Chicken Breast', 'Turkey Breast', 'Brown Rice', 'Whole Wheat Bread', 'Almonds', 'Blueberries'],
  ARRAY['Soda', 'White Bread', 'White Rice', 'Cheddar Cheese', 'Whole Milk', 'Pork Loin', 'Sugar'],
  'Emphasize the Mediterranean diet. High in monounsaturated fatty acids, complex fiber, and rich in liver-protective antioxidants. Avoid high fructose corn syrup and processed carbs.',
  'American Association for the Study of Liver Diseases (AASLD)'
),
(
  'PCOS', 
  'Polycystic Ovary Syndrome, a hormonal disorder common among women of reproductive age.', 
  'Insulin resistance, low-grade inflammation, heredity, excess androgen.', 
  'Irregular periods, excess facial/body hair, severe acne, weight gain, thinning hair.', 
  'Obesity, family history.', 
  'Early diagnosis, active weight management, healthy low-glycemic index diets.', 
  ARRAY['Spinach', 'Broccoli', 'Salmon', 'Oatmeal', 'Almonds', 'Walnuts', 'Chia Seeds', 'Blueberries', 'Green Tea', 'Cinnamon'],
  ARRAY['Greek Yogurt', 'Brown Rice', 'Whole Wheat Bread', 'Chicken Breast', 'Turkey Breast', 'Avocado'],
  ARRAY['Soda', 'White Bread', 'White Rice', 'Cheddar Cheese', 'Whole Milk', 'Sugar'],
  'Insulin-sensitizing diet: Focus on low glycemic index complex carbs, high fiber, anti-inflammatory fats, and lean proteins. Eat consistent meals to stabilize blood sugar.',
  'International PCOS Guidelines 2023/2026'
),
(
  'Thyroid Disorders', 
  'Conditions affecting the thyroid gland, primarily hypothyroidism (underactive thyroid) or hyperthyroidism (overactive thyroid).', 
  'Autoimmune disease (Hashimoto''s, Graves''), iodine deficiency, inflammation.', 
  'Fatigue, weight gain/loss, temperature sensitivity, muscle weakness.', 
  'Family history, gender (more common in women), autoimmune conditions.', 
  'Adequate iodine intake, stress management, regular health screenings.', 
  ARRAY['Salmon', 'Tuna', 'Shrimp', 'Almonds', 'Walnuts', 'Greek Yogurt', 'Eggs', 'Spinach', 'Blueberries'],
  ARRAY['Chicken Breast', 'Turkey Breast', 'Oatmeal', 'Brown Rice', 'Cottage Cheese'],
  ARRAY['Soy Products', 'Gluten-heavy foods (if autoimmune)', 'Raw Cruciferous Vegetables (in excess)', 'Soda'],
  'For Hypothyroidism: Ensure adequate Selenium, Zinc, and Iodine (from seafood). Limit raw goitrogenic foods (like raw broccoli/cabbage) - cook them instead.',
  'American Thyroid Association (ATA)'
),
(
  'Anemia', 
  'A condition in which you lack enough healthy red blood cells to carry adequate oxygen to your body''s tissues.', 
  'Iron deficiency, vitamin B12 deficiency, folate deficiency, chronic disease.', 
  'Fatigue, weakness, pale skin, cold hands and feet, dizziness.', 
  'Diet low in iron and vitamins, intestinal disorders, menstruation, pregnancy.', 
  'Eat a diet rich in iron, folate, vitamin B12, and vitamin C (which enhances iron absorption).', 
  ARRAY['Spinach', 'Lean Beef', 'Tuna', 'Salmon', 'Pumpkin Seeds', 'Orange Juice', 'Orange', 'Strawberries', 'Chicken Breast'],
  ARRAY['Oatmeal', 'Brown Rice', 'Whole Wheat Bread', 'Almonds'],
  ARRAY['Black Tea', 'Green Tea', 'Black Coffee', 'Cheddar Cheese', 'Whole Milk'],
  'Focus on heme-iron sources (meat, poultry, fish) and non-heme iron sources combined with Vitamin C. Avoid drinking tea or coffee with meals as tannins/caffeine block iron absorption.',
  'WHO Guidelines on Nutritional Anemia'
),
(
  'Arthritis', 
  'Inflammation of one or more joints, causing pain and stiffness that can worsen with age.', 
  'Wear and tear of joint cartilage (Osteoarthritis), autoimmune response (Rheumatoid Arthritis).', 
  'Pain, stiffness, swelling, redness, decreased range of motion.', 
  'Family history, age, previous joint injury, obesity.', 
  'Maintain healthy weight, protect joints, eat anti-inflammatory foods, exercise.', 
  ARRAY['Salmon', 'Tuna', 'Chia Seeds', 'Flaxseeds', 'Walnuts', 'Blueberries', 'Spinach', 'Broccoli', 'Green Tea', 'Avocado'],
  ARRAY['Chicken Breast', 'Turkey Breast', 'Oatmeal', 'Brown Rice', 'Greek Yogurt', 'Orange'],
  ARRAY['Pork Loin', 'Cheddar Cheese', 'Whole Milk', 'Soda', 'White Bread', 'White Rice', 'Refined Sugar'],
  'Strict anti-inflammatory diet: Rich in omega-3 fatty acids, antioxidants, polyphenols. Limit nightshades if sensitive. Avoid sugar, refined grains, and saturated/trans fats.',
  'Arthritis Foundation Diet Guide'
);

-- Seed Foods
INSERT INTO foods (name, category, calories, protein, carbohydrates, fat, fiber, sugar, sodium, potassium, calcium, iron, vitamins, minerals, serving_size)
VALUES
-- FRUITS
('Apple', 'FRUITS', 52.00, 0.30, 14.00, 0.20, 2.40, 10.40, 1.00, 107.00, 6.00, 0.10, '{"C": 8, "A": 1}', '{"Phosphorus": 11, "Magnesium": 5}', '1 medium'),
('Banana', 'FRUITS', 89.00, 1.10, 23.00, 0.30, 2.60, 12.20, 1.00, 358.00, 5.00, 0.30, '{"C": 15, "B6": 20}', '{"Magnesium": 27, "Manganese": 13}', '1 medium'),
('Orange', 'FRUITS', 47.00, 0.90, 12.00, 0.10, 2.40, 9.40, 0.00, 181.00, 40.00, 0.10, '{"C": 88, "A": 4}', '{"Calcium": 40, "Magnesium": 10}', '1 medium'),
('Blueberries', 'FRUITS', 57.00, 0.70, 14.00, 0.30, 2.40, 10.00, 1.00, 77.00, 6.00, 0.30, '{"C": 16, "K": 24}', '{"Manganese": 20, "Iron": 0.3}', '1 cup (150g)'),
('Strawberries', 'FRUITS', 32.00, 0.70, 7.70, 0.30, 2.00, 4.90, 1.00, 153.00, 16.00, 0.40, '{"C": 97, "Folate": 6}', '{"Manganese": 19, "Magnesium": 13}', '1 cup (150g)'),
('Avocado', 'FRUITS', 160.00, 2.00, 8.50, 14.70, 6.70, 0.70, 7.00, 485.00, 12.00, 0.60, '{"K": 26, "C": 17, "E": 10}', '{"Magnesium": 29, "Copper": 9}', '1 medium'),

-- VEGETABLES
('Broccoli', 'VEGETABLES', 34.00, 2.80, 7.00, 0.40, 2.60, 1.70, 33.00, 316.00, 47.00, 0.70, '{"C": 135, "K": 116, "A": 11}', '{"Phosphorus": 66, "Magnesium": 21}', '1 cup (90g)'),
('Spinach', 'VEGETABLES', 23.00, 2.90, 3.60, 0.40, 2.20, 0.40, 79.00, 558.00, 99.00, 2.70, '{"A": 188, "C": 46, "K": 604}', '{"Iron": 15, "Magnesium": 79}', '1 cup (30g)'),
('Carrots', 'VEGETABLES', 41.00, 0.90, 10.00, 0.20, 2.80, 4.70, 69.00, 320.00, 33.00, 0.30, '{"A": 334, "C": 10, "K": 13}', '{"Calcium": 33, "Magnesium": 12}', '1 cup (120g)'),
('Cauliflower', 'VEGETABLES', 25.00, 1.90, 5.00, 0.30, 2.00, 1.90, 30.00, 299.00, 22.00, 0.40, '{"C": 77, "K": 20}', '{"Folate": 14, "Magnesium": 15}', '1 cup (100g)'),
('Tomato', 'VEGETABLES', 18.00, 0.90, 3.90, 0.20, 1.20, 2.60, 5.00, 237.00, 10.00, 0.30, '{"C": 21, "A": 17}', '{"Potassium": 237, "Manganese": 6}', '1 medium'),

-- GRAINS
('Oatmeal', 'GRAINS', 150.00, 6.00, 27.00, 3.00, 4.00, 1.00, 2.00, 150.00, 20.00, 1.80, '{"B1": 15, "Folate": 6}', '{"Phosphorus": 15, "Magnesium": 14}', '1/2 cup dry (40g)'),
('Brown Rice', 'GRAINS', 216.00, 5.00, 44.00, 1.80, 3.50, 0.70, 10.00, 84.00, 10.00, 0.80, '{"B3": 15, "B6": 15}', '{"Manganese": 88, "Magnesium": 21}', '1 cup cooked (195g)'),
('White Rice', 'GRAINS', 205.00, 4.20, 44.50, 0.40, 0.60, 0.10, 5.00, 55.00, 16.00, 1.90, '{"Folate": 23, "B1": 15}', '{"Selenium": 17, "Iron": 11}', '1 cup cooked (158g)'),
('Whole Wheat Bread', 'GRAINS', 75.00, 3.60, 12.00, 0.90, 1.90, 1.40, 130.00, 75.00, 30.00, 0.70, '{"B3": 6, "Folate": 4}', '{"Selenium": 16, "Manganese": 38}', '1 slice (28g)'),
('White Bread', 'GRAINS', 79.00, 2.70, 15.00, 1.00, 0.60, 1.50, 180.00, 35.00, 40.00, 0.90, '{"Folate": 10, "B1": 8}', '{"Sodium": 180, "Iron": 5}', '1 slice (28g)'),

-- DAIRY
('Greek Yogurt', 'DAIRY', 130.00, 15.00, 6.00, 4.00, 0.00, 4.00, 65.00, 240.00, 200.00, 0.10, '{"B12": 20, "B2": 15}', '{"Calcium": 20, "Phosphorus": 20}', '1 container (150g)'),
('Whole Milk', 'DAIRY', 149.00, 7.70, 11.70, 7.90, 0.00, 12.00, 105.00, 322.00, 276.00, 0.10, '{"D": 24, "A": 8, "B12": 18}', '{"Calcium": 28, "Phosphorus": 22}', '1 cup (240ml)'),
('Skim Milk', 'DAIRY', 83.00, 8.30, 12.00, 0.20, 0.00, 12.00, 103.00, 382.00, 299.00, 0.10, '{"D": 25, "A": 10, "B12": 22}', '{"Calcium": 30, "Phosphorus": 24}', '1 cup (240ml)'),
('Cheddar Cheese', 'DAIRY', 113.00, 7.00, 0.40, 9.30, 0.00, 0.10, 180.00, 28.00, 200.00, 0.10, '{"A": 6, "B12": 6}', '{"Calcium": 20, "Sodium": 180}', '1 slice (28g)'),
('Cottage Cheese', 'DAIRY', 163.00, 28.00, 6.00, 2.30, 0.00, 6.00, 800.00, 194.00, 138.00, 0.10, '{"B12": 24, "B2": 20}', '{"Phosphorus": 30, "Sodium": 800}', '1 cup (220g)'),

-- MEAT
('Chicken Breast', 'MEAT', 165.00, 31.00, 0.00, 3.60, 0.00, 0.00, 74.00, 256.00, 15.00, 1.00, '{"B6": 30, "B3": 50}', '{"Selenium": 40, "Phosphorus": 23}', '100g'),
('Turkey Breast', 'MEAT', 135.00, 30.00, 0.00, 1.00, 0.00, 0.00, 68.00, 290.00, 12.00, 1.10, '{"B6": 28, "B3": 45}', '{"Selenium": 44, "Phosphorus": 22}', '100g'),
('Lean Beef', 'MEAT', 250.00, 26.00, 0.00, 15.00, 0.00, 0.00, 72.00, 318.00, 18.00, 2.60, '{"B12": 100, "B6": 20}', '{"Zinc": 40, "Iron": 15}', '100g'),
('Pork Loin', 'MEAT', 242.00, 27.00, 0.00, 14.00, 0.00, 0.00, 62.00, 360.00, 8.00, 0.90, '{"B1": 60, "B3": 35}', '{"Selenium": 45, "Zinc": 18}', '100g'),
('Eggs', 'MEAT', 78.00, 6.00, 0.60, 5.00, 0.00, 0.60, 62.00, 63.00, 25.00, 0.60, '{"D": 10, "B12": 15, "A": 6}', '{"Selenium": 22, "Phosphorus": 10}', '1 large'),
('Egg Whites', 'MEAT', 17.00, 3.60, 0.20, 0.10, 0.00, 0.20, 55.00, 54.00, 2.00, 0.03, '{"B2": 9}', '{"Selenium": 9, "Potassium": 54}', '1 large egg white'),

-- SEAFOOD
('Salmon', 'SEAFOOD', 208.00, 20.00, 0.00, 13.00, 0.00, 0.00, 59.00, 363.00, 9.00, 0.30, '{"D": 100, "B12": 120, "B6": 40}', '{"Selenium": 55, "Omega3": 2000}', '100g'),
('Tuna', 'SEAFOOD', 130.00, 28.00, 0.00, 1.00, 0.00, 0.00, 50.00, 250.00, 10.00, 1.30, '{"B12": 90, "B3": 60, "D": 10}', '{"Selenium": 80, "Phosphorus": 25}', '100g'),
('Shrimp', 'SEAFOOD', 99.00, 24.00, 0.20, 0.30, 0.00, 0.00, 111.00, 259.00, 70.00, 0.50, '{"B12": 30, "B3": 15}', '{"Selenium": 54, "Zinc": 12}', '100g'),

-- NUTS & SEEDS
('Almonds', 'NUTS', 164.00, 6.00, 6.00, 14.00, 3.50, 1.20, 1.00, 208.00, 76.00, 1.00, '{"E": 37, "B2": 17}', '{"Magnesium": 20, "Manganese": 32}', '1 oz (28g)'),
('Chia Seeds', 'NUTS', 138.00, 4.70, 12.00, 8.70, 9.80, 0.30, 5.00, 115.00, 179.00, 2.20, '{"B1": 15, "B3": 12}', '{"Calcium": 18, "Iron": 12, "Magnesium": 23}', '1 oz (28g)'),
('Flaxseeds', 'NUTS', 150.00, 5.20, 8.10, 12.00, 7.60, 0.40, 8.00, 228.00, 71.00, 1.60, '{"B1": 31, "B6": 7}', '{"Magnesium": 27, "Copper": 38}', '1 oz (28g)'),
('Walnuts', 'NUTS', 185.00, 4.30, 3.90, 18.50, 1.90, 0.70, 1.00, 125.00, 28.00, 0.80, '{"B6": 8, "Folate": 7}', '{"Copper": 50, "Manganese": 48}', '1 oz (28g)'),
('Pumpkin Seeds', 'NUTS', 151.00, 7.00, 5.00, 13.00, 1.70, 0.30, 5.00, 220.00, 12.00, 2.30, '{"K": 10}', '{"Iron": 13, "Magnesium": 37, "Zinc": 20}', '1 oz (28g)'),

-- BEVERAGES
('Water', 'BEVERAGES', 0.00, 0.00, 0.00, 0.00, 0.00, 0.00, 5.00, 0.00, 5.00, 0.00, '{}', '{}', '1 glass (250ml)'),
('Green Tea', 'BEVERAGES', 2.00, 0.00, 0.20, 0.00, 0.00, 0.00, 3.00, 25.00, 0.00, 0.02, '{"C": 2}', '{"Fluoride": 10}', '1 cup (240ml)'),
('Black Coffee', 'BEVERAGES', 2.00, 0.30, 0.00, 0.00, 0.00, 0.00, 5.00, 116.00, 5.00, 0.01, '{"B2": 11, "B5": 6}', '{"Magnesium": 2}', '1 cup (240ml)'),
('Soda', 'BEVERAGES', 150.00, 0.00, 39.00, 0.00, 0.00, 39.00, 30.00, 0.00, 0.00, 0.00, '{}', '{"Sodium": 30}', '1 can (355ml)'),
('Orange Juice', 'BEVERAGES', 111.00, 1.70, 26.00, 0.20, 0.50, 21.00, 2.00, 496.00, 27.00, 0.50, '{"C": 137, "A": 4, "Folate": 19}', '{"Potassium": 14}', '1 cup (240ml)');

-- Seed Compatibility (Populate disease_food_compatibility)
-- A loop or explicit inserts can be used. We map the specific rules described.
-- Let's populate the relationships mapping RECOMMENDED, MODERATION, AVOID explicitly.

-- Diabetes Mappings (Disease ID = 1)
-- Recommended: Broccoli, Spinach, Salmon, Oatmeal, Almonds, Chia Seeds, Blueberries, Green Tea
INSERT INTO disease_food_compatibility (disease_id, food_id, compatibility_type) VALUES
(1, (SELECT id FROM foods WHERE name='Broccoli'), 'RECOMMENDED'),
(1, (SELECT id FROM foods WHERE name='Spinach'), 'RECOMMENDED'),
(1, (SELECT id FROM foods WHERE name='Salmon'), 'RECOMMENDED'),
(1, (SELECT id FROM foods WHERE name='Oatmeal'), 'RECOMMENDED'),
(1, (SELECT id FROM foods WHERE name='Almonds'), 'RECOMMENDED'),
(1, (SELECT id FROM foods WHERE name='Chia Seeds'), 'RECOMMENDED'),
(1, (SELECT id FROM foods WHERE name='Blueberries'), 'RECOMMENDED'),
(1, (SELECT id FROM foods WHERE name='Green Tea'), 'RECOMMENDED'),
-- Moderation: Brown Rice, Whole Wheat Bread, Apple, Banana, Orange, Greek Yogurt
(1, (SELECT id FROM foods WHERE name='Brown Rice'), 'MODERATION'),
(1, (SELECT id FROM foods WHERE name='Whole Wheat Bread'), 'MODERATION'),
(1, (SELECT id FROM foods WHERE name='Apple'), 'MODERATION'),
(1, (SELECT id FROM foods WHERE name='Banana'), 'MODERATION'),
(1, (SELECT id FROM foods WHERE name='Orange'), 'MODERATION'),
(1, (SELECT id FROM foods WHERE name='Greek Yogurt'), 'MODERATION'),
-- Avoid: White Rice, White Bread, Soda, Orange Juice, Cheddar Cheese, Whole Milk
(1, (SELECT id FROM foods WHERE name='White Rice'), 'AVOID'),
(1, (SELECT id FROM foods WHERE name='White Bread'), 'AVOID'),
(1, (SELECT id FROM foods WHERE name='Soda'), 'AVOID'),
(1, (SELECT id FROM foods WHERE name='Orange Juice'), 'AVOID'),
(1, (SELECT id FROM foods WHERE name='Cheddar Cheese'), 'AVOID'),
(1, (SELECT id FROM foods WHERE name='Whole Milk'), 'AVOID');

-- Hypertension Mappings (Disease ID = 2)
-- Recommended: Spinach, Banana, Avocado, Oatmeal, Blueberries, Salmon, Almonds, Broccoli
INSERT INTO disease_food_compatibility (disease_id, food_id, compatibility_type) VALUES
(2, (SELECT id FROM foods WHERE name='Spinach'), 'RECOMMENDED'),
(2, (SELECT id FROM foods WHERE name='Banana'), 'RECOMMENDED'),
(2, (SELECT id FROM foods WHERE name='Avocado'), 'RECOMMENDED'),
(2, (SELECT id FROM foods WHERE name='Oatmeal'), 'RECOMMENDED'),
(2, (SELECT id FROM foods WHERE name='Blueberries'), 'RECOMMENDED'),
(2, (SELECT id FROM foods WHERE name='Salmon'), 'RECOMMENDED'),
(2, (SELECT id FROM foods WHERE name='Almonds'), 'RECOMMENDED'),
(2, (SELECT id FROM foods WHERE name='Broccoli'), 'RECOMMENDED'),
-- Moderation: Greek Yogurt, Whole Wheat Bread, Orange Juice, Cottage Cheese
(2, (SELECT id FROM foods WHERE name='Greek Yogurt'), 'MODERATION'),
(2, (SELECT id FROM foods WHERE name='Whole Wheat Bread'), 'MODERATION'),
(2, (SELECT id FROM foods WHERE name='Orange Juice'), 'MODERATION'),
(2, (SELECT id FROM foods WHERE name='Cottage Cheese'), 'MODERATION'),
-- Avoid: Cheddar Cheese, Soda, Lean Beef, Pork Loin
(2, (SELECT id FROM foods WHERE name='Cheddar Cheese'), 'AVOID'),
(2, (SELECT id FROM foods WHERE name='Soda'), 'AVOID'),
(2, (SELECT id FROM foods WHERE name='Lean Beef'), 'AVOID'),
(2, (SELECT id FROM foods WHERE name='Pork Loin'), 'AVOID');

-- Kidney Disease Mappings (Disease ID = 4)
-- Recommended: Apple, Blueberries, Strawberries, Cauliflower, Egg Whites, Water
INSERT INTO disease_food_compatibility (disease_id, food_id, compatibility_type) VALUES
(4, (SELECT id FROM foods WHERE name='Apple'), 'RECOMMENDED'),
(4, (SELECT id FROM foods WHERE name='Blueberries'), 'RECOMMENDED'),
(4, (SELECT id FROM foods WHERE name='Strawberries'), 'RECOMMENDED'),
(4, (SELECT id FROM foods WHERE name='Cauliflower'), 'RECOMMENDED'),
(4, (SELECT id FROM foods WHERE name='Egg Whites'), 'RECOMMENDED'),
(4, (SELECT id FROM foods WHERE name='Water'), 'RECOMMENDED'),
-- Moderation: Chicken Breast, Turkey Breast, White Rice, White Bread, Green Tea
(4, (SELECT id FROM foods WHERE name='Chicken Breast'), 'MODERATION'),
(4, (SELECT id FROM foods WHERE name='Turkey Breast'), 'MODERATION'),
(4, (SELECT id FROM foods WHERE name='White Rice'), 'MODERATION'),
(4, (SELECT id FROM foods WHERE name='White Bread'), 'MODERATION'),
(4, (SELECT id FROM foods WHERE name='Green Tea'), 'MODERATION'),
-- Avoid: Avocado, Spinach, Banana, Salmon, Almonds, Chia Seeds, Cheddar Cheese, Whole Milk, Greek Yogurt, Brown Rice, Oatmeal, Whole Wheat Bread, Orange Juice, Tomato
(4, (SELECT id FROM foods WHERE name='Avocado'), 'AVOID'),
(4, (SELECT id FROM foods WHERE name='Spinach'), 'AVOID'),
(4, (SELECT id FROM foods WHERE name='Banana'), 'AVOID'),
(4, (SELECT id FROM foods WHERE name='Salmon'), 'AVOID'),
(4, (SELECT id FROM foods WHERE name='Almonds'), 'AVOID'),
(4, (SELECT id FROM foods WHERE name='Chia Seeds'), 'AVOID'),
(4, (SELECT id FROM foods WHERE name='Cheddar Cheese'), 'AVOID'),
(4, (SELECT id FROM foods WHERE name='Whole Milk'), 'AVOID'),
(4, (SELECT id FROM foods WHERE name='Greek Yogurt'), 'AVOID'),
(4, (SELECT id FROM foods WHERE name='Brown Rice'), 'AVOID'),
(4, (SELECT id FROM foods WHERE name='Oatmeal'), 'AVOID'),
(4, (SELECT id FROM foods WHERE name='Whole Wheat Bread'), 'AVOID'),
(4, (SELECT id FROM foods WHERE name='Orange Juice'), 'AVOID'),
(4, (SELECT id FROM foods WHERE name='Tomato'), 'AVOID');

-- Heart Disease Mappings (Disease ID = 5)
-- Recommended: Salmon, Tuna, Oatmeal, Chia Seeds, Flaxseeds, Almonds, Walnuts, Blueberries, Spinach, Broccoli, Green Tea
INSERT INTO disease_food_compatibility (disease_id, food_id, compatibility_type) VALUES
(5, (SELECT id FROM foods WHERE name='Salmon'), 'RECOMMENDED'),
(5, (SELECT id FROM foods WHERE name='Tuna'), 'RECOMMENDED'),
(5, (SELECT id FROM foods WHERE name='Oatmeal'), 'RECOMMENDED'),
(5, (SELECT id FROM foods WHERE name='Chia Seeds'), 'RECOMMENDED'),
(5, (SELECT id FROM foods WHERE name='Flaxseeds'), 'RECOMMENDED'),
(5, (SELECT id FROM foods WHERE name='Almonds'), 'RECOMMENDED'),
(5, (SELECT id FROM foods WHERE name='Walnuts'), 'RECOMMENDED'),
(5, (SELECT id FROM foods WHERE name='Blueberries'), 'RECOMMENDED'),
(5, (SELECT id FROM foods WHERE name='Spinach'), 'RECOMMENDED'),
(5, (SELECT id FROM foods WHERE name='Broccoli'), 'RECOMMENDED'),
(5, (SELECT id FROM foods WHERE name='Green Tea'), 'RECOMMENDED'),
-- Moderation: Avocado, Greek Yogurt, Brown Rice, Whole Wheat Bread, Chicken Breast, Turkey Breast
(5, (SELECT id FROM foods WHERE name='Avocado'), 'MODERATION'),
(5, (SELECT id FROM foods WHERE name='Greek Yogurt'), 'MODERATION'),
(5, (SELECT id FROM foods WHERE name='Brown Rice'), 'MODERATION'),
(5, (SELECT id FROM foods WHERE name='Whole Wheat Bread'), 'MODERATION'),
(5, (SELECT id FROM foods WHERE name='Chicken Breast'), 'MODERATION'),
(5, (SELECT id FROM foods WHERE name='Turkey Breast'), 'MODERATION'),
-- Avoid: Cheddar Cheese, Whole Milk, Soda, Pork Loin, White Bread, White Rice
(5, (SELECT id FROM foods WHERE name='Cheddar Cheese'), 'AVOID'),
(5, (SELECT id FROM foods WHERE name='Whole Milk'), 'AVOID'),
(5, (SELECT id FROM foods WHERE name='Soda'), 'AVOID'),
(5, (SELECT id FROM foods WHERE name='Pork Loin'), 'AVOID'),
(5, (SELECT id FROM foods WHERE name='White Bread'), 'AVOID'),
(5, (SELECT id FROM foods WHERE name='White Rice'), 'AVOID');
