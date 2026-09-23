import os
import pandas as pd
import joblib
from sklearn.preprocessing import OneHotEncoder
from sklearn.neighbors import NearestNeighbors

MODEL_DIR = os.path.dirname(os.path.abspath(__file__))

def train_and_save_model():
    file_name = os.path.join(MODEL_DIR, 'Nutrition_Disease_Dataset_12000_RealWorld_Enriched.xlsx')
    print(f"Loading dataset from {file_name}...")
    df = pd.read_excel(file_name)

    input_features = ['Disease_Name', 'gender', 'category', 'age_group', 'disease_stage']
    target_features = [
        'eat_fruits', 'eat_protiens', 'Eat_grains', 
        'light_fruits', 'light_vegitable', 'Light_other_foods', 
        'avoid_fruits', 'avoid_vegetable', 'avoid_other_foods'
    ]

    # Drop missing values across selected columns
    df_clean = df[input_features + target_features].dropna().reset_index(drop=True)

    print("Encoding patient features...")
    # OneHotEncoder transforms categorical inputs into sparse/compact numerical vectors
    encoder = OneHotEncoder(handle_unknown='ignore', sparse_output=True)
    X_encoded = encoder.fit_transform(df_clean[input_features])

    print("Fitting Nearest Neighbors Recommender (Zero RAM bottleneck)...")
    # Metric='cosine' matches the most clinically relevant diet profile
    model = NearestNeighbors(n_neighbors=1, metric='cosine', algorithm='brute')
    model.fit(X_encoded)

    print("Saving model artifacts...")
    artifacts = {
        'model': model,
        'encoder': encoder,
        'input_features': input_features,
        'target_features': target_features,
        'lookup_data': df_clean[target_features].copy()
    }

    output_path = os.path.join(MODEL_DIR, 'diet_recommender.pkl')
    joblib.dump(artifacts, output_path, compress=3)
    print(f"\nTraining completed successfully! Saved as '{output_path}'.")

if __name__ == '__main__':
    train_and_save_model()