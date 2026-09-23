import os
import pytest
import joblib
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from decimal import Decimal

from app.db.database import Base
from app.models.models import Food, Disease, DiseaseFoodCompatibility
from app.ml.engine import calculate_bmi, calculate_user_targets, recommend_meals, retrain_model_in_db

SQLALCHEMY_DATABASE_URL = "sqlite:///./test_ml.db"
engine_test = create_engine(SQLALCHEMY_DATABASE_URL, connect_args={"check_same_thread": False})
TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine_test)

@pytest.fixture(scope="module")
def db_session():
    Base.metadata.create_all(bind=engine_test)
    db = TestingSessionLocal()
    try:
        # Seed test foods
        f1 = Food(
            name="Spinach", category="VEGETABLES", calories=Decimal("23"), 
            protein=Decimal("2.9"), carbohydrates=Decimal("3.6"), fat=Decimal("0.4"),
            serving_size="1 cup"
        )
        f2 = Food(
            name="Salmon", category="SEAFOOD", calories=Decimal("208"), 
            protein=Decimal("20.0"), carbohydrates=Decimal("0.0"), fat=Decimal("13.0"),
            serving_size="100g"
        )
        f3 = Food(
            name="Soda", category="BEVERAGES", calories=Decimal("150"), 
            protein=Decimal("0.0"), carbohydrates=Decimal("39.0"), fat=Decimal("0.0"),
            serving_size="1 can", sugar=Decimal("39.0")
        )
        db.add_all([f1, f2, f3])
        
        # Seed Disease
        d1 = Disease(
            name="Diabetes", description="Sugar issues", 
            recommended_foods=["Spinach", "Salmon"], 
            avoid_foods=["Soda"],
            nutritional_guidelines="Avoid simple sugars."
        )
        db.add(d1)
        db.commit()
        
        # Seed compatibility
        c1 = DiseaseFoodCompatibility(disease_id=d1.id, food_id=f3.id, compatibility_type="AVOID")
        c2 = DiseaseFoodCompatibility(disease_id=d1.id, food_id=f1.id, compatibility_type="RECOMMENDED")
        db.add_all([c1, c2])
        db.commit()

        yield db
    finally:
        db.close()
        Base.metadata.drop_all(bind=engine_test)
        engine_test.dispose()
        if os.path.exists("test_ml.db"):
            os.remove("test_ml.db")

def test_ml_model_recommendations(db_session):
    # Calculate user targets
    targets = calculate_user_targets(
        age=30, gender="MALE", height=175.0, weight=70.0,
        activity_level="MODERATELY_ACTIVE", dietary_preference="NONE",
        disease_conditions=["Diabetes"]
    )
    
    # Run recommend_meals which uses NearestNeighbors model
    results = recommend_meals(
        db=db_session, user_targets=targets,
        disease_conditions=["Diabetes"], dietary_preference="NONE"
    )
    
    # Check that results are returned
    assert "recommended_foods" in results
    assert "foods_to_avoid" in results
    assert "meal_plan" in results
    
    # Check foods_to_avoid contains Soda
    avoid_names = [f["name"] for f in results["foods_to_avoid"]]
    assert "Soda" in avoid_names

def test_ml_retraining_pipeline(db_session):
    test_model_path = "test_diet_model.pkl"
    test_vect_path = "test_diet_vectorizer.pkl"
    
    # Clean previous test pickle files if present
    for path in [test_model_path, test_vect_path]:
        if os.path.exists(path):
            os.remove(path)
            
    success, message = retrain_model_in_db(db_session, test_model_path, test_vect_path)
    assert success is True
    assert "Retrained model" in message
    
    # Check files exist
    assert os.path.exists(test_model_path)
    assert os.path.exists(test_vect_path)
    
    # Verify we can load them
    model = joblib.load(test_model_path)
    vectorizer = joblib.load(test_vect_path)
    assert model is not None
    assert vectorizer is not None
    assert model.n_samples_fit_ == 3 # 3 seeded foods
    
    # Cleanup files
    for path in [test_model_path, test_vect_path]:
        if os.path.exists(path):
            os.remove(path)


def test_clinical_diseases_list():
    from app.ml.engine import get_clinical_diseases_list
    diseases = get_clinical_diseases_list()
    assert len(diseases) == 120
    assert "Diabetes Type 2" in diseases
    assert "Hypertension" in diseases


def test_clinical_disease_matching():
    from app.ml.engine import match_clinical_disease
    assert match_clinical_disease("diabetes") == "Diabetes Type 2"
    assert match_clinical_disease("hypertension") == "Hypertension"
    assert match_clinical_disease("Asthma") == "Asthma"


def test_clinical_diet_recommendation():
    from app.ml.engine import get_clinical_diet_recommendation
    rec = get_clinical_diet_recommendation(
        disease="Diabetes Type 2",
        gender="Male",
        category="Teen",
        age_group="Teen",
        disease_stage="Early"
    )
    assert rec is not None
    assert rec["disease"] == "Diabetes Type 2"
    assert rec["matched_profile"]["gender"] == "Male"
    assert len(rec["eat_fruits"]) > 0
    assert len(rec["avoid_fruits"]) > 0


def test_recommend_meals_with_clinical_diet(db_session):
    targets = calculate_user_targets(
        age=35, gender="MALE", height=170.0, weight=75.0,
        activity_level="MODERATELY_ACTIVE", dietary_preference="NONE",
        disease_conditions=["Diabetes Type 2"]
    )
    results = recommend_meals(
        db=db_session, user_targets=targets,
        disease_conditions=["Diabetes Type 2"], dietary_preference="NONE"
    )
    assert "clinical_diet" in results
    assert results["clinical_diet"] is not None
    assert results["clinical_diet"]["disease"] == "Diabetes Type 2"
    assert len(results["clinical_diet"]["eat_fruits"]) > 0


def test_clinical_diet_api_endpoints():
    from fastapi.testclient import TestClient
    from app.main import app
    client = TestClient(app)

    # 1. Test GET /api/recommendations/clinical-diseases
    r_list = client.get("/api/recommendations/clinical-diseases")
    assert r_list.status_code == 200
    data_list = r_list.json()
    assert data_list["count"] == 120
    assert "Diabetes Type 2" in data_list["diseases"]

    # 2. Test POST /api/recommendations/clinical-diet
    r_rec = client.post("/api/recommendations/clinical-diet", json={
        "disease": "Diabetes Type 2",
        "gender": "Male",
        "age": 16,
        "disease_stage": "Early"
    })
    assert r_rec.status_code == 200
    data_rec = r_rec.json()
    assert data_rec["success"] is True
    assert data_rec["data"]["disease"] == "Diabetes Type 2"
    assert len(data_rec["data"]["eat_fruits"]) > 0

    # 3. Test POST /api/recommendations/guest-generate includes clinical_diet
    r_guest = client.post("/api/recommendations/guest-generate", json={
        "age": 40,
        "gender": "Male",
        "height": 175.0,
        "weight": 80.0,
        "activity_level": "MODERATELY_ACTIVE",
        "disease_conditions": ["Hypertension"],
        "dietary_preference": "NONE",
        "goal": "MAINTENANCE"
    })
    assert r_guest.status_code == 200
    guest_data = r_guest.json()
    assert "clinical_diet" in guest_data
    assert guest_data["clinical_diet"] is not None
    assert guest_data["clinical_diet"]["disease"] == "Hypertension"

