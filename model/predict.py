import os
import pandas as pd
import joblib

# Load the lightweight artifact
MODEL_DIR = os.path.dirname(os.path.abspath(__file__))
artifacts = joblib.load(os.path.join(MODEL_DIR, 'diet_recommender.pkl'))
model = artifacts['model']
encoder = artifacts['encoder']
input_features = artifacts['input_features']
target_features = artifacts['target_features']
lookup_data = artifacts['lookup_data']

def get_diet_recommendation(disease, gender='Any', category='Adult', age_group='Adult', disease_stage='Early'):
    # Prepare query dataframe
    query_df = pd.DataFrame([{
        'Disease_Name': disease,
        'gender': gender,
        'category': category,
        'age_group': age_group,
        'disease_stage': disease_stage
    }])

    # Transform and query
    query_vector = encoder.transform(query_df)
    _, indices = model.kneighbors(query_vector)
    
    # Retrieve recommended food profiles
    match_index = indices[0][0]
    recommendation = lookup_data.iloc[match_index]

    print(f"\n=======================================================")
    print(f"DIETARY RECOMMENDATIONS: {disease}")
    print(f"Profile: {age_group} | {gender} | Stage: {disease_stage}")
    print(f"=======================================================")
    for col in target_features:
        print(f"• {col:<20}: {recommendation[col]}")

if __name__ == '__main__':
    # Test query
    get_diet_recommendation(
        disease='Diabetes Type 2',
        gender='Male',
        category='Teen',
        age_group='Teen',
        disease_stage='Early'
    )