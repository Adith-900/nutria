from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List
from datetime import date
from decimal import Decimal
from app.db.database import get_db
from app.models.models import User, UserMetric
from app.schemas.schemas import UserResponse, UserUpdate, UserMetricResponse, UserMetricCreate
from app.api import deps
from app.ml.engine import calculate_bmi

router = APIRouter()

@router.get("/profile", response_model=UserResponse)
def get_profile(current_user: User = Depends(deps.get_current_active_user)):
    """Retrieve profile of logged in user."""
    return current_user

@router.put("/update-profile", response_model=UserResponse)
def update_profile(
    user_in: UserUpdate,
    db: Session = Depends(get_db),
    current_user: User = Depends(deps.get_current_active_user)
):
    """Update profile and recalculate BMI metrics."""
    # Update fields
    for field, value in user_in.model_dump(exclude_unset=True).items():
        if field == "password" and value:
            from app.core.security import get_password_hash
            current_user.password_hash = get_password_hash(value)
        elif field != "password":
            setattr(current_user, field, value)

    # Recalculate Age from DOB
    if user_in.date_of_birth:
        from datetime import date as dt
        today = dt.today()
        current_user.age = today.year - user_in.date_of_birth.year - (
            (today.month, today.day) < (user_in.date_of_birth.month, user_in.date_of_birth.day)
        )

    # Recalculate BMI
    if current_user.weight and current_user.height:
        bmi, _ = calculate_bmi(float(current_user.weight), float(current_user.height))
        current_user.bmi = Decimal(str(bmi))

    db.commit()
    db.refresh(current_user)
    return current_user

@router.get("/metrics", response_model=List[UserMetricResponse])
def get_metrics(
    db: Session = Depends(get_db),
    current_user: User = Depends(deps.get_current_active_user)
):
    """Retrieve historical logs (weight, water, calories) for charting."""
    metrics = db.query(UserMetric).filter(
        UserMetric.user_id == current_user.id
    ).order_by(UserMetric.date.asc()).all()
    return metrics

@router.post("/metrics", response_model=UserMetricResponse)
def log_metric(
    metric_in: UserMetricCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(deps.get_current_active_user)
):
    """Log or update daily metrics (water cups, active calorie input, weight logs)."""
    log_date = metric_in.date or date.today()
    
    # Check if a metric log already exists for today
    existing = db.query(UserMetric).filter(
        UserMetric.user_id == current_user.id,
        UserMetric.date == log_date
    ).first()

    # Get user's current weight/height if not supplied in request
    user_weight = metric_in.weight or float(current_user.weight or 0)
    user_height = float(current_user.height or 0)
    bmi_val = None
    if user_weight > 0 and user_height > 0:
        bmi_val, _ = calculate_bmi(user_weight, user_height)

    if existing:
        if metric_in.weight is not None:
            existing.weight = Decimal(str(metric_in.weight))
            if bmi_val:
                existing.bmi = Decimal(str(bmi_val))
                current_user.weight = Decimal(str(metric_in.weight))
                current_user.bmi = Decimal(str(bmi_val))
        if metric_in.water_intake is not None:
            # Accumulate water intake
            existing.water_intake = Decimal(str(float(existing.water_intake) + metric_in.water_intake))
        if metric_in.calorie_intake is not None:
            existing.calorie_intake = Decimal(str(float(existing.calorie_intake) + metric_in.calorie_intake))
        if metric_in.protein_intake is not None:
            existing.protein_intake = Decimal(str(float(existing.protein_intake) + metric_in.protein_intake))
        
        db.commit()
        db.refresh(existing)
        return existing
    else:
        new_metric = UserMetric(
            user_id=current_user.id,
            date=log_date,
            weight=Decimal(str(user_weight)) if user_weight else None,
            bmi=Decimal(str(bmi_val)) if bmi_val else None,
            water_intake=Decimal(str(metric_in.water_intake or 0.0)),
            calorie_intake=Decimal(str(metric_in.calorie_intake or 0.0)),
            protein_intake=Decimal(str(metric_in.protein_intake or 0.0))
        )
        db.add(new_metric)
        db.commit()
        db.refresh(new_metric)
        return new_metric
