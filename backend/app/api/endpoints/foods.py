from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List, Optional
from decimal import Decimal
from app.db.database import get_db
from app.models.models import Food
from app.schemas.schemas import FoodResponse, FoodCreate
from app.api import deps

router = APIRouter()

@router.get("", response_model=List[FoodResponse])
def list_foods(
    search: Optional[str] = None,
    category: Optional[str] = None,
    db: Session = Depends(get_db)
):
    """List foods from database, filtered by category or search queries."""
    query = db.query(Food)
    if search:
        query = query.filter(Food.name.ilike(f"%{search}%"))
    if category:
        query = query.filter(Food.category.ilike(category))
    return query.all()

@router.get("/{id}", response_model=FoodResponse)
def get_food(
    id: int,
    db: Session = Depends(get_db)
):
    """Retrieve nutritional breakdown for a specific food item."""
    food = db.query(Food).filter(Food.id == id).first()
    if not food:
        raise HTTPException(status_code=404, detail="Food item not found")
    return food

# Admin CRUD endpoints
@router.post("", response_model=FoodResponse, status_code=status.HTTP_201_CREATED)
def create_food(
    food_in: FoodCreate,
    db: Session = Depends(get_db),
    admin_user = Depends(deps.get_current_admin_user)
):
    """Add a new food item to the database (Admin only)."""
    existing = db.query(Food).filter(Food.name.ilike(food_in.name)).first()
    if existing:
        raise HTTPException(status_code=400, detail="Food item with this name already exists")
        
    db_food = Food(
        name=food_in.name,
        category=food_in.category.upper(),
        calories=Decimal(str(food_in.calories)),
        protein=Decimal(str(food_in.protein)),
        carbohydrates=Decimal(str(food_in.carbohydrates)),
        fat=Decimal(str(food_in.fat)),
        fiber=Decimal(str(food_in.fiber)),
        sugar=Decimal(str(food_in.sugar)),
        sodium=Decimal(str(food_in.sodium)),
        potassium=Decimal(str(food_in.potassium)),
        calcium=Decimal(str(food_in.calcium)),
        iron=Decimal(str(food_in.iron)),
        vitamins=food_in.vitamins,
        minerals=food_in.minerals,
        serving_size=food_in.serving_size,
        image_url=food_in.image_url
    )
    db.add(db_food)
    db.commit()
    db.refresh(db_food)
    return db_food

@router.put("/{id}", response_model=FoodResponse)
def update_food(
    id: int,
    food_in: FoodCreate,
    db: Session = Depends(get_db),
    admin_user = Depends(deps.get_current_admin_user)
):
    """Update a food item's nutritional parameters (Admin only)."""
    food = db.query(Food).filter(Food.id == id).first()
    if not food:
        raise HTTPException(status_code=404, detail="Food item not found")

    for field, value in food_in.model_dump().items():
        if field in ["calories", "protein", "carbohydrates", "fat", "fiber", "sugar", "sodium", "potassium", "calcium", "iron"]:
            setattr(food, field, Decimal(str(value)))
        else:
            setattr(food, field, value)

    db.commit()
    db.refresh(food)
    return food

@router.delete("/{id}")
def delete_food(
    id: int,
    db: Session = Depends(get_db),
    admin_user = Depends(deps.get_current_admin_user)
):
    """Remove a food item from the database (Admin only)."""
    food = db.query(Food).filter(Food.id == id).first()
    if not food:
        raise HTTPException(status_code=404, detail="Food item not found")
        
    db.delete(food)
    db.commit()
    return {"message": "Food item deleted successfully"}
