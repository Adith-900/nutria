from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List, Optional
from datetime import date, timedelta
import random
from app.db.database import get_db
from app.models.models import User, MealPlan
from app.schemas.schemas import MealPlanResponse, MealPlanCreate
from app.api import deps
from app.ml import engine

router = APIRouter()

@router.get("", response_model=List[MealPlanResponse])
def list_meal_plans(
    db: Session = Depends(get_db),
    current_user: User = Depends(deps.get_current_active_user)
):
    """Retrieve saved meal plans for the current user."""
    plans = db.query(MealPlan).filter(
        MealPlan.user_id == current_user.id,
        MealPlan.is_saved == True
    ).order_by(MealPlan.created_at.desc()).all()
    return plans

@router.get("/{plan_id}", response_model=MealPlanResponse)
def get_meal_plan(
    plan_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(deps.get_current_active_user)
):
    """Retrieve a specific saved meal plan by ID for the current user."""
    plan = db.query(MealPlan).filter(
        MealPlan.id == plan_id,
        MealPlan.user_id == current_user.id,
        MealPlan.is_saved == True
    ).first()
    if not plan:
        raise HTTPException(status_code=404, detail="Meal plan not found")
    return plan

@router.post("", response_model=MealPlanResponse)
def save_meal_plan(
    plan_in: MealPlanCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(deps.get_current_active_user)
):
    """Save a generated meal plan schedule."""
    new_plan = MealPlan(
        user_id=current_user.id,
        name=plan_in.name,
        type=plan_in.type.upper(),
        start_date=plan_in.start_date,
        end_date=plan_in.end_date,
        plan_data=plan_in.plan_data,
        is_saved=True
    )
    db.add(new_plan)
    db.commit()
    db.refresh(new_plan)
    return new_plan

@router.post("/generate", response_model=MealPlanResponse)
def generate_meal_plan(
    type: str = "DAILY", # DAILY, WEEKLY, MONTHLY
    db: Session = Depends(get_db),
    current_user: User = Depends(deps.get_current_active_user)
):
    """
    Generate a daily, weekly (7-day), or monthly (30-day rotating) diet plan schedule.
    Uses target calculation and calls the ML scoring engine recursively with minor random variations
    to prevent repetitive daily structures.
    """
    type = type.upper()
    if type not in ["DAILY", "WEEKLY", "MONTHLY"]:
        raise HTTPException(status_code=400, detail="Invalid plan type. Must be DAILY, WEEKLY, or MONTHLY.")

    if not current_user.height or not current_user.weight:
        raise HTTPException(status_code=400, detail="Complete your profile metrics first to generate plans.")

    # 1. User targets
    targets = engine.calculate_user_targets(
        age=current_user.age,
        gender=current_user.gender,
        height=float(current_user.height),
        weight=float(current_user.weight),
        activity_level=current_user.activity_level,
        dietary_preference=current_user.dietary_preference,
        disease_conditions=current_user.disease_conditions,
        goal="MAINTENANCE"
    )

    days_to_generate = 1
    if type == "WEEKLY":
        days_to_generate = 7
    elif type == "MONTHLY":
        days_to_generate = 30

    plan_schedule = {}

    for d in range(1, days_to_generate + 1):
        # Call recommending engine. To prevent repetitions, we can modify target macro split ratio slightly,
        # or mock a tiny noise adjustment. The easiest way is to let recommendations do its calculations, 
        # but randomly re-order foods that are close in score when picking, or apply a slight noise offset
        # to the daily calories to fetch different foods.
        # Let's adjust daily calories target slightly for each day (+/- 80 calories) to inject food variety.
        day_targets = targets.copy()
        if days_to_generate > 1:
            day_targets["daily_calories"] += random.randint(-80, 80)

        day_rec = engine.recommend_meals(
            db=db,
            user_targets=day_targets,
            disease_conditions=current_user.disease_conditions or [],
            dietary_preference=current_user.dietary_preference or "NONE"
        )
        plan_schedule[f"Day {d}"] = day_rec["meal_plan"]

    start_d = date.today()
    end_d = start_d + timedelta(days=days_to_generate - 1)

    # Compile the MealPlan structure
    meal_plan_model = MealPlan(
        user_id=current_user.id,
        name=f"Personalized {type.capitalize()} Plan ({start_d.strftime('%b %d')})",
        type=type,
        start_date=start_d,
        end_date=end_d,
        plan_data=plan_schedule,
        is_saved=False
    )

    # We do NOT save it to DB automatically. We return it so the user can review and explicitly save it.
    # To return it as a response, we need an ID. Since this is an unsaved mock, we can commit it to the DB
    # or just save it but mark is_saved=False. Let's save it to database with is_saved=False. The user can
    # later toggle `is_saved` to true, or clean up unsaved plans. This is optimal as it gives the user history.
    db.add(meal_plan_model)
    db.commit()
    db.refresh(meal_plan_model)
    return meal_plan_model
