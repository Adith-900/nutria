from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import List, Dict, Any
from app.db.database import get_db
from app.models.models import User
from app.schemas.schemas import (
    RecommendationRequest,
    GuestRecommendationRequest,
    AIDietPlanResponse,
    ClinicalRecommendationRequest,
    ClinicalDietResponse,
    ClinicalDietBreakdown,
)
from app.api import deps
from app.ml import engine

router = APIRouter()

@router.get("/clinical-diseases", response_model=Dict[str, Any])
def get_supported_clinical_diseases():
    """
    Returns the complete list of clinical disease conditions supported
    by the 12,000-sample NearestNeighbors clinical recommendation model.
    """
    diseases = engine.get_clinical_diseases_list()
    return {
        "count": len(diseases),
        "diseases": diseases
    }


@router.post("/clinical-diet", response_model=ClinicalDietResponse)
def get_clinical_diet(
    request_data: ClinicalRecommendationRequest,
):
    """
    Direct query to the 12,000-dataset NearestNeighbors clinical diet recommender.
    Takes disease condition and patient demographics, returning categorized food recommendations:
    eat (fruits, proteins, grains), light (fruits, veg, other), avoid (fruits, veg, other).
    """
    age_group = request_data.age_group or engine.age_to_category(request_data.age)
    category = request_data.category or age_group
    gender = request_data.gender or "Any"
    stage = request_data.disease_stage or "Early"

    rec = engine.get_clinical_diet_recommendation(
        disease=request_data.disease,
        gender=gender,
        category=category,
        age_group=age_group,
        disease_stage=stage
    )
    if not rec:
        raise HTTPException(
            status_code=404,
            detail=f"Could not generate clinical recommendation for disease '{request_data.disease}'."
        )

    return {
        "success": True,
        "data": rec,
        "message": f"Clinical dietary recommendation generated for {rec['disease']}."
    }


@router.post("/generate", response_model=AIDietPlanResponse)
def generate_recommendations(
    request_data: RecommendationRequest = None,
    db: Session = Depends(get_db),
    current_user: User = Depends(deps.get_current_active_user)
):
    """
    Invoke the Scikit-learn recommendation engine (authenticated users).
    Calculates target calories, protein, and builds a customized single-day diet schedule.
    """
    # Use request data if provided, otherwise default to active user profile fields
    age = request_data.age if (request_data and request_data.age) else current_user.age
    gender = request_data.gender if (request_data and request_data.gender) else current_user.gender
    height = request_data.height if (request_data and request_data.height) else float(current_user.height or 0)
    weight = request_data.weight if (request_data and request_data.weight) else float(current_user.weight or 0)
    activity_level = request_data.activity_level if (request_data and request_data.activity_level) else current_user.activity_level
    dietary_preference = request_data.dietary_preference if (request_data and request_data.dietary_preference) else current_user.dietary_preference
    disease_conditions = request_data.disease_conditions if (request_data and request_data.disease_conditions) else current_user.disease_conditions
    goal = request_data.goal if (request_data and hasattr(request_data, 'goal') and request_data.goal) else "MAINTENANCE"

    # Clean array fields if they are None
    if isinstance(disease_conditions, str):
        disease_conditions = [disease_conditions]
    elif disease_conditions is None:
        disease_conditions = []

    if not height or not weight:
        raise HTTPException(
            status_code=400,
            detail="Height and Weight are required to calculate targets and generate diet plans."
        )

    # 1. Run Mifflin-St Jeor math
    targets = engine.calculate_user_targets(
        age=age,
        gender=gender,
        height=height,
        weight=weight,
        activity_level=activity_level,
        dietary_preference=dietary_preference,
        disease_conditions=disease_conditions,
        goal=goal
    )

    # 2. Run similarity scoring and meal planner selects
    results = engine.recommend_meals(
        db=db,
        user_targets=targets,
        disease_conditions=disease_conditions,
        dietary_preference=dietary_preference
    )

    # 3. Generate nutrition tips
    tips = engine.generate_nutrition_tips(
        disease_conditions=disease_conditions,
        goal=goal,
        dietary_preference=dietary_preference,
        bmi_category=targets["bmi_category"]
    )

    return {
        "daily_calories": targets["daily_calories"],
        "daily_protein": targets["daily_protein"],
        "daily_water": targets["daily_water"],
        "bmi": targets["bmi"],
        "bmi_category": targets["bmi_category"],
        "recommended_foods": results["recommended_foods"],
        "foods_to_avoid": results["foods_to_avoid"],
        "meal_plan": results["meal_plan"],
        "nutrition_tips": tips,
        "clinical_diet": results.get("clinical_diet")
    }


@router.post("/guest-generate", response_model=AIDietPlanResponse)
def generate_guest_recommendations(
    request_data: GuestRecommendationRequest,
    db: Session = Depends(get_db),
):
    """
    Generate AI diet plan for guest users (no authentication required).
    All user information must be provided in the request body.
    """
    age = request_data.age
    gender = request_data.gender
    height = request_data.height
    weight = request_data.weight
    activity_level = request_data.activity_level
    dietary_preference = request_data.dietary_preference or "NONE"
    disease_conditions = request_data.disease_conditions or []
    goal = request_data.goal or "MAINTENANCE"

    if not height or not weight:
        raise HTTPException(
            status_code=400,
            detail="Height and Weight are required to generate diet plans."
        )

    if not age or age < 1:
        raise HTTPException(
            status_code=400,
            detail="A valid age is required."
        )

    # 1. Run Mifflin-St Jeor math
    targets = engine.calculate_user_targets(
        age=age,
        gender=gender,
        height=height,
        weight=weight,
        activity_level=activity_level,
        dietary_preference=dietary_preference,
        disease_conditions=disease_conditions,
        goal=goal
    )

    # 2. Run similarity scoring and meal planner selects
    results = engine.recommend_meals(
        db=db,
        user_targets=targets,
        disease_conditions=disease_conditions,
        dietary_preference=dietary_preference
    )

    # 3. Generate nutrition tips
    tips = engine.generate_nutrition_tips(
        disease_conditions=disease_conditions,
        goal=goal,
        dietary_preference=dietary_preference,
        bmi_category=targets["bmi_category"]
    )

    return {
        "daily_calories": targets["daily_calories"],
        "daily_protein": targets["daily_protein"],
        "daily_water": targets["daily_water"],
        "bmi": targets["bmi"],
        "bmi_category": targets["bmi_category"],
        "recommended_foods": results["recommended_foods"],
        "foods_to_avoid": results["foods_to_avoid"],
        "meal_plan": results["meal_plan"],
        "nutrition_tips": tips,
        "clinical_diet": results.get("clinical_diet")
    }

