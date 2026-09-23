from pydantic import BaseModel, EmailStr, Field
from typing import List, Optional, Dict, Any
from datetime import date, datetime
from decimal import Decimal

# Token Schemas
class Token(BaseModel):
    access_token: str
    token_type: str

class TokenData(BaseModel):
    email: Optional[str] = None

# User Schemas
class UserBase(BaseModel):
    email: EmailStr
    full_name: str
    phone_number: Optional[str] = None
    gender: Optional[str] = None
    date_of_birth: Optional[date] = None
    age: Optional[int] = None
    height: Optional[float] = None
    weight: Optional[float] = None
    activity_level: Optional[str] = None
    dietary_preference: Optional[str] = None
    disease_conditions: Optional[List[str]] = None
    profile_picture: Optional[str] = None

class UserCreate(UserBase):
    password: str

class UserUpdate(BaseModel):
    full_name: Optional[str] = None
    phone_number: Optional[str] = None
    gender: Optional[str] = None
    date_of_birth: Optional[date] = None
    height: Optional[float] = None
    weight: Optional[float] = None
    activity_level: Optional[str] = None
    dietary_preference: Optional[str] = None
    disease_conditions: Optional[List[str]] = None
    profile_picture: Optional[str] = None
    password: Optional[str] = None

class UserResponse(UserBase):
    id: int
    bmi: Optional[float] = None
    is_active: bool
    is_admin: bool
    created_at: datetime

    class Config:
        from_attributes = True

# Disease Schemas
class DiseaseBase(BaseModel):
    name: str
    description: str
    causes: Optional[str] = None
    symptoms: Optional[str] = None
    risk_factors: Optional[str] = None
    prevention: Optional[str] = None
    recommended_foods: Optional[List[str]] = []
    moderation_foods: Optional[List[str]] = []
    avoid_foods: Optional[List[str]] = []
    nutritional_guidelines: Optional[str] = None
    references_info: Optional[str] = None
    image_url: Optional[str] = None

class DiseaseCreate(DiseaseBase):
    pass

class DiseaseResponse(DiseaseBase):
    id: int

    class Config:
        from_attributes = True

# Food Schemas
class FoodBase(BaseModel):
    name: str
    category: str
    calories: float
    protein: float
    carbohydrates: float
    fat: float
    fiber: Optional[float] = 0.0
    sugar: Optional[float] = 0.0
    sodium: Optional[float] = 0.0
    potassium: Optional[float] = 0.0
    calcium: Optional[float] = 0.0
    iron: Optional[float] = 0.0
    vitamins: Optional[Dict[str, Any]] = {}
    minerals: Optional[Dict[str, Any]] = {}
    serving_size: str
    image_url: Optional[str] = None

class FoodCreate(FoodBase):
    pass

class FoodResponse(FoodBase):
    id: int

    class Config:
        from_attributes = True

# Disease Food Compatibility Schemas
class CompatibilityBase(BaseModel):
    disease_id: int
    food_id: int
    compatibility_type: str
    notes: Optional[str] = None

class CompatibilityResponse(CompatibilityBase):
    id: int
    food: Optional[FoodResponse] = None
    disease: Optional[DiseaseResponse] = None

    class Config:
        from_attributes = True

# User Metrics Schemas
class UserMetricBase(BaseModel):
    weight: Optional[float] = None
    bmi: Optional[float] = None
    water_intake: Optional[float] = 0.0
    calorie_intake: Optional[float] = 0.0
    protein_intake: Optional[float] = 0.0

class UserMetricCreate(UserMetricBase):
    date: Optional[date] = None

class UserMetricResponse(UserMetricBase):
    id: int
    user_id: int
    date: date
    created_at: datetime

    class Config:
        from_attributes = True

# Meal Plan Schemas
class MealPlanCreate(BaseModel):
    name: str
    type: str  # DAILY, WEEKLY, MONTHLY
    start_date: date
    end_date: date
    plan_data: Dict[str, Any] # stores meal selections

class MealPlanResponse(BaseModel):
    id: int
    user_id: int
    name: str
    type: str
    start_date: date
    end_date: date
    plan_data: Dict[str, Any]
    is_saved: bool
    created_at: datetime

    class Config:
        from_attributes = True

# Notification Schemas
class NotificationResponse(BaseModel):
    id: int
    user_id: int
    title: str
    message: str
    type: str
    is_read: bool
    scheduled_time: Optional[datetime] = None
    created_at: datetime

    class Config:
        from_attributes = True

# Activity Log Schemas
class ActivityLogResponse(BaseModel):
    id: int
    user_id: Optional[int] = None
    action: str
    details: Optional[str] = None
    ip_address: Optional[str] = None
    created_at: datetime

    class Config:
        from_attributes = True

# ML Recommendation Schemas
class RecommendationRequest(BaseModel):
    age: Optional[int] = None
    gender: Optional[str] = None
    height: Optional[float] = None
    weight: Optional[float] = None
    activity_level: Optional[str] = None
    dietary_preference: Optional[str] = None
    disease_conditions: Optional[List[str]] = None
    goal: Optional[str] = None  # WEIGHT_LOSS, WEIGHT_GAIN, MAINTENANCE, DISEASE_MANAGEMENT

class RecommendationMeal(BaseModel):
    breakfast: List[FoodResponse]
    morning_snack: List[FoodResponse]
    lunch: List[FoodResponse]
    evening_snack: List[FoodResponse]
    dinner: List[FoodResponse]

class RecommendationResponse(BaseModel):
    daily_calories: float
    daily_protein: float
    daily_water: float
    bmi: float
    bmi_category: str
    recommended_foods: List[FoodResponse]
    foods_to_avoid: List[FoodResponse]
    meal_plan: RecommendationMeal
    clinical_diet: Optional[Dict[str, Any]] = None

# Guest Recommendation Request (no auth required)
class GuestRecommendationRequest(BaseModel):
    age: int
    gender: str
    height: float  # cm
    weight: float  # kg
    activity_level: str
    disease_conditions: Optional[List[str]] = []
    dietary_preference: Optional[str] = "NONE"
    goal: Optional[str] = "MAINTENANCE"  # WEIGHT_LOSS, WEIGHT_GAIN, MAINTENANCE, DISEASE_MANAGEMENT

# Clinical ML Model Schemas
class ClinicalDietBreakdown(BaseModel):
    disease: str
    matched_profile: Dict[str, Any]
    eat_fruits: List[str] = []
    eat_proteins: List[str] = []
    eat_grains: List[str] = []
    light_fruits: List[str] = []
    light_vegetables: List[str] = []
    light_other_foods: List[str] = []
    avoid_fruits: List[str] = []
    avoid_vegetables: List[str] = []
    avoid_other_foods: List[str] = []

class ClinicalRecommendationRequest(BaseModel):
    disease: str
    gender: Optional[str] = "Any"
    category: Optional[str] = None
    age_group: Optional[str] = None
    age: Optional[int] = None
    disease_stage: Optional[str] = "Early"

class ClinicalDietResponse(BaseModel):
    success: bool
    data: Optional[ClinicalDietBreakdown] = None
    message: Optional[str] = None

# Nutrition Tip Schema
class NutritionTip(BaseModel):
    icon: str
    title: str
    description: str

# AI Diet Plan Response (enhanced with tips and clinical ML breakdown)
class AIDietPlanResponse(BaseModel):
    bmi: float
    bmi_category: str
    daily_calories: float
    daily_protein: float
    daily_water: float
    meal_plan: RecommendationMeal
    recommended_foods: List[FoodResponse]
    foods_to_avoid: List[FoodResponse]
    nutrition_tips: List[NutritionTip]
    clinical_diet: Optional[ClinicalDietBreakdown] = None

# Admin Dashboard Analytics Schema
class AnalyticsResponse(BaseModel):
    active_users: int
    most_searched_diseases: List[Dict[str, Any]]
    popular_foods: List[Dict[str, Any]]
    recommendation_accuracy: float
