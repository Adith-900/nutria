from fastapi import APIRouter, Depends, HTTPException, status, Query
from fastapi.responses import StreamingResponse
from sqlalchemy.orm import Session
import io
import csv
from typing import Optional
from app.db.database import get_db
from app.models.models import User, MealPlan, UserMetric
from app.api import deps
from app.ml import engine
from app.services.pdf_generator import generate_nutrition_pdf

router = APIRouter()

@router.get("/pdf")
def get_pdf_report(
    plan_id: Optional[int] = Query(None, description="ID of specific meal plan to report"),
    db: Session = Depends(get_db),
    current_user: User = Depends(deps.get_current_active_user)
):
    """
    Generate and stream a personalized PDF Health and Nutrition Report.
    If plan_id is not provided, it generates one based on the user's most recent meal plan.
    """
    # Find meal plan
    if plan_id:
        meal_plan = db.query(MealPlan).filter(
            MealPlan.id == plan_id,
            MealPlan.user_id == current_user.id
        ).first()
        if not meal_plan:
            raise HTTPException(status_code=404, detail="Meal plan not found")
    else:
        # Fallback to latest
        meal_plan = db.query(MealPlan).filter(
            MealPlan.user_id == current_user.id
        ).order_by(MealPlan.created_at.desc()).first()

    # If no meal plan exists at all, run a quick daily calculation and generate recommendations
    if not meal_plan:
        if not current_user.weight or not current_user.height:
            raise HTTPException(
                status_code=400, 
                detail="No meal plans found. Please configure height and weight to compile a report."
            )
        # Generate dummy recommendation list for report compilation
        targets = engine.calculate_user_targets(
            age=current_user.age,
            gender=current_user.gender,
            height=float(current_user.height),
            weight=float(current_user.weight),
            activity_level=current_user.activity_level,
            dietary_preference=current_user.dietary_preference,
            disease_conditions=current_user.disease_conditions
        )
        recommendations = engine.recommend_meals(
            db=db,
            user_targets=targets,
            disease_conditions=current_user.disease_conditions or [],
            dietary_preference=current_user.dietary_preference or "NONE"
        )
    else:
        targets = engine.calculate_user_targets(
            age=current_user.age,
            gender=current_user.gender,
            height=float(current_user.height),
            weight=float(current_user.weight),
            activity_level=current_user.activity_level,
            dietary_preference=current_user.dietary_preference,
            disease_conditions=current_user.disease_conditions
        )
        # Reconstruct recommendations dictionary from the stored meal plan JSON
        # The stored plan_data contains day structures (like "Day 1": {breakfast: [...]})
        # If DAILY: we fetch Day 1. If WEEKLY/MONTHLY: we take Day 1 as sample or compile
        first_day_key = list(meal_plan.plan_data.keys())[0] if meal_plan.plan_data else "Day 1"
        single_day_meal_plan = meal_plan.plan_data.get(first_day_key, {})

        # Run scoring to fetch avoid / recommended categories for display
        results = engine.recommend_meals(
            db=db,
            user_targets=targets,
            disease_conditions=current_user.disease_conditions or [],
            dietary_preference=current_user.dietary_preference or "NONE"
        )
        recommendations = {
            "recommended_foods": results["recommended_foods"],
            "foods_to_avoid": results["foods_to_avoid"],
            "meal_plan": single_day_meal_plan
        }

    # Map database user attributes to report dictionary
    user_dict = {
        "id": current_user.id,
        "full_name": current_user.full_name,
        "email": current_user.email,
        "gender": current_user.gender,
        "date_of_birth": current_user.date_of_birth,
        "height": float(current_user.height) if current_user.height else None,
        "weight": float(current_user.weight) if current_user.weight else None,
        "dietary_preference": current_user.dietary_preference,
        "activity_level": current_user.activity_level,
        "disease_conditions": current_user.disease_conditions
    }

    # Generate PDF buffer
    pdf_buffer = generate_nutrition_pdf(
        user_data=user_dict,
        targets=targets,
        recommendations=recommendations
    )

    filename = f"NutriDiet_Report_{current_user.full_name.replace(' ', '_')}.pdf"
    return StreamingResponse(
        pdf_buffer,
        media_type="application/pdf",
        headers={"Content-Disposition": f"attachment; filename={filename}"}
    )

@router.get("/csv")
def get_csv_export(
    db: Session = Depends(get_db),
    current_user: User = Depends(deps.get_current_active_user)
):
    """Export historical tracked metrics as a downloadable CSV table."""
    metrics = db.query(UserMetric).filter(
        UserMetric.user_id == current_user.id
    ).order_by(UserMetric.date.asc()).all()

    output = io.StringIO()
    writer = csv.writer(output)
    
    # Header
    writer.writerow(["Date", "Weight (kg)", "BMI", "Water Intake (L)", "Calorie Intake (kcal)", "Protein Intake (g)"])
    
    # Rows
    for m in metrics:
        writer.writerow([
            m.date.strftime("%Y-%m-%d"),
            float(m.weight) if m.weight else "",
            float(m.bmi) if m.bmi else "",
            float(m.water_intake),
            float(m.calorie_intake),
            float(m.protein_intake)
        ])
    
    output.seek(0)
    filename = f"NutriDiet_Telemetry_{current_user.full_name.replace(' ', '_')}.csv"
    
    return StreamingResponse(
        io.BytesIO(output.getvalue().encode("utf-8")),
        media_type="text/csv",
        headers={"Content-Disposition": f"attachment; filename={filename}"}
    )
