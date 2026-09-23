import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
import datetime
from decimal import Decimal
import io

from app.main import app
from app.db.database import Base, get_db
from app.models.models import User, Food, Disease, DiseaseFoodCompatibility, MealPlan
from app.core import security
from app.ml import engine
from app.services.pdf_generator import generate_nutrition_pdf

# Setup isolated in-memory SQLite DB for tests
SQLALCHEMY_DATABASE_URL = "sqlite:///./test.db"
engine_test = create_engine(SQLALCHEMY_DATABASE_URL, connect_args={"check_same_thread": False})
TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine_test)

@pytest.fixture(scope="module")
def db_session():
    Base.metadata.create_all(bind=engine_test)
    db = TestingSessionLocal()
    try:
        # Seed basic food data for ML recommendations
        if db.query(Food).count() == 0:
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
                name="Oatmeal", category="GRAINS", calories=Decimal("150"), 
                protein=Decimal("6.0"), carbohydrates=Decimal("27.0"), fat=Decimal("3.0"),
                serving_size="1/2 cup"
            )
            f4 = Food(
                name="Soda", category="BEVERAGES", calories=Decimal("150"), 
                protein=Decimal("0.0"), carbohydrates=Decimal("39.0"), fat=Decimal("0.0"),
                serving_size="1 can", sugar=Decimal("39.0")
            )
            db.add_all([f1, f2, f3, f4])
            
            # Seed Disease
            d1 = Disease(
                name="Diabetes", description="Sugar issues", 
                recommended_foods=["Spinach", "Salmon", "Oatmeal"], 
                avoid_foods=["Soda"],
                nutritional_guidelines="Avoid simple sugars."
            )
            db.add(d1)
            db.commit()
            
            # Seed compatibility links
            db_d = db.query(Disease).first()
            db_f_soda = db.query(Food).filter(Food.name == "Soda").first()
            db_f_spin = db.query(Food).filter(Food.name == "Spinach").first()
            
            c1 = DiseaseFoodCompatibility(disease_id=db_d.id, food_id=db_f_soda.id, compatibility_type="AVOID")
            c2 = DiseaseFoodCompatibility(disease_id=db_d.id, food_id=db_f_spin.id, compatibility_type="RECOMMENDED")
            db.add_all([c1, c2])
            db.commit()

        yield db
    finally:
        db.close()
        Base.metadata.drop_all(bind=engine_test)

@pytest.fixture(scope="module")
def client(db_session):
    def override_get_db():
        try:
            yield db_session
        finally:
            pass
    app.dependency_overrides[get_db] = override_get_db
    with TestClient(app) as c:
        yield c
    app.dependency_overrides.clear()


# ==========================================
# TEST CASES
# ==========================================

def test_calculate_bmi():
    # Test normal
    bmi, cat = engine.calculate_bmi(weight=70, height=175)
    assert bmi == 22.86
    assert cat == "Normal"

    # Test obese
    bmi, cat = engine.calculate_bmi(weight=100, height=170)
    assert cat == "Obese"

def test_calculate_user_targets():
    # Test Mifflin-St Jeor formulas
    targets = engine.calculate_user_targets(
        age=30, gender="MALE", height=175.0, weight=70.0,
        activity_level="MODERATELY_ACTIVE", dietary_preference="KETO",
        disease_conditions=["Diabetes"]
    )
    assert targets["bmi"] == 22.86
    assert targets["daily_calories"] > 0
    assert targets["daily_protein"] > 0
    assert targets["daily_water"] > 0
    assert targets["macro_split"]["fat"] == 0.70 # keto matches

def test_recommendation_filtering(db_session):
    # Test food selections filter out avoid options
    targets = engine.calculate_user_targets(
        age=30, gender="MALE", height=175.0, weight=70.0,
        activity_level="MODERATELY_ACTIVE", dietary_preference="NONE",
        disease_conditions=["Diabetes"]
    )
    results = engine.recommend_meals(
        db=db_session, user_targets=targets,
        disease_conditions=["Diabetes"], dietary_preference="NONE"
    )
    # Soda should be filtered out from recommended foods
    for f in results["recommended_foods"]:
        assert f["name"] != "Soda"
        
    # Soda should be listed in avoid foods
    avoid_names = [f["name"] for f in results["foods_to_avoid"]]
    assert "Soda" in avoid_names

def test_register_and_login_api(client):
    # Test registering a new user
    reg_payload = {
        "email": "tester@example.com",
        "password": "testpassword",
        "full_name": "Test User",
        "phone_number": "1234567890",
        "gender": "FEMALE",
        "date_of_birth": "1996-06-14",
        "height": 165.0,
        "weight": 60.0,
        "activity_level": "LIGHTLY_ACTIVE",
        "dietary_preference": "VEGETARIAN",
        "disease_conditions": []
    }
    response = client.post("/api/auth/register", json=reg_payload)
    assert response.statusCode == 200 if hasattr(response, 'statusCode') else response.status_code == 200
    data = response.json()
    assert "access_token" in data
    assert data["token_type"] == "bearer"

    # Test login
    login_payload = {
        "email": "tester@example.com",
        "password": "testpassword"
    }
    response_login = client.post("/api/auth/login", json=login_payload)
    assert response_login.status_code == 200
    token_data = response_login.json()
    assert "access_token" in token_data

def test_pdf_compilation(db_session):
    # Test reportlab builds correctly
    user_dict = {
        "id": 1,
        "full_name": "Test User",
        "email": "tester@example.com",
        "gender": "MALE",
        "date_of_birth": "1990-01-01",
        "height": 175.0,
        "weight": 70.0,
        "dietary_preference": "NONE",
        "activity_level": "SEDENTARY",
        "disease_conditions": ["Diabetes"]
    }
    targets = engine.calculate_user_targets(
        age=30, gender="MALE", height=175.0, weight=70.0,
        activity_level="SEDENTARY", dietary_preference="NONE",
        disease_conditions=["Diabetes"]
    )
    recommendations = {
        "recommended_foods": [{"name": "Spinach", "serving_size": "1 cup"}],
        "foods_to_avoid": [{"name": "Soda", "serving_size": "1 can"}],
        "meal_plan": {
            "breakfast": [{"name": "Oatmeal", "serving_size": "1/2 cup"}],
            "lunch": [{"name": "Salmon", "serving_size": "100g"}]
        }
    }
    pdf_buffer = generate_nutrition_pdf(user_dict, targets, recommendations)
    assert isinstance(pdf_buffer, io.BytesIO)
    assert len(pdf_buffer.getvalue()) > 0
