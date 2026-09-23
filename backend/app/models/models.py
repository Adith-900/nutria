from sqlalchemy import Column, Integer, String, Boolean, Numeric, Date, DateTime, JSON, Text, ForeignKey, ARRAY
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
from app.db.database import Base

class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    full_name = Column(String(100), nullable=False)
    email = Column(String(100), unique=True, index=True, nullable=False)
    phone_number = Column(String(15), nullable=True)
    password_hash = Column(String(255), nullable=False)
    gender = Column(String(10), nullable=True)
    date_of_birth = Column(Date, nullable=True)
    age = Column(Integer, nullable=True)
    height = Column(Numeric(5, 2), nullable=True)
    weight = Column(Numeric(5, 2), nullable=True)
    bmi = Column(Numeric(4, 2), nullable=True)
    activity_level = Column(String(20), nullable=True)
    dietary_preference = Column(String(30), nullable=True)
    disease_conditions = Column(JSON, nullable=True) # Stored as JSON list/array for cross-DB compatibility
    profile_picture = Column(String(255), nullable=True)
    is_active = Column(Boolean, default=True)
    is_admin = Column(Boolean, default=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    # Relationships
    metrics = relationship("UserMetric", back_populates="user", cascade="all, delete-orphan")
    meal_plans = relationship("MealPlan", back_populates="user", cascade="all, delete-orphan")
    notifications = relationship("Notification", back_populates="user", cascade="all, delete-orphan")
    activity_logs = relationship("ActivityLog", back_populates="user", cascade="all, delete-orphan")


class Disease(Base):
    __tablename__ = "diseases"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(100), unique=True, index=True, nullable=False)
    description = Column(Text, nullable=False)
    causes = Column(Text, nullable=True)
    symptoms = Column(Text, nullable=True)
    risk_factors = Column(Text, nullable=True)
    prevention = Column(Text, nullable=True)
    recommended_foods = Column(JSON, nullable=True) # Stored as JSON array
    moderation_foods = Column(JSON, nullable=True)
    avoid_foods = Column(JSON, nullable=True)
    nutritional_guidelines = Column(Text, nullable=True)
    references_info = Column(Text, nullable=True)
    image_url = Column(String(255), nullable=True)

    # Relationships
    compatibilities = relationship("DiseaseFoodCompatibility", back_populates="disease", cascade="all, delete-orphan")


class Food(Base):
    __tablename__ = "foods"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(100), unique=True, index=True, nullable=False)
    category = Column(String(50), index=True, nullable=False)
    calories = Column(Numeric(6, 2), nullable=False)
    protein = Column(Numeric(5, 2), nullable=False)
    carbohydrates = Column(Numeric(5, 2), nullable=False)
    fat = Column(Numeric(5, 2), nullable=False)
    fiber = Column(Numeric(5, 2), default=0.0)
    sugar = Column(Numeric(5, 2), default=0.0)
    sodium = Column(Numeric(6, 2), default=0.0)
    potassium = Column(Numeric(6, 2), default=0.0)
    calcium = Column(Numeric(6, 2), default=0.0)
    iron = Column(Numeric(5, 2), default=0.0)
    vitamins = Column(JSON, default={})
    minerals = Column(JSON, default={})
    serving_size = Column(String(50), nullable=False)
    image_url = Column(String(255), nullable=True)

    # Relationships
    compatibilities = relationship("DiseaseFoodCompatibility", back_populates="food", cascade="all, delete-orphan")


class DiseaseFoodCompatibility(Base):
    __tablename__ = "disease_food_compatibility"

    id = Column(Integer, primary_key=True, index=True)
    disease_id = Column(Integer, ForeignKey("diseases.id", ondelete="CASCADE"), nullable=False)
    food_id = Column(Integer, ForeignKey("foods.id", ondelete="CASCADE"), nullable=False)
    compatibility_type = Column(String(20), nullable=False) # RECOMMENDED, MODERATION, AVOID
    notes = Column(Text, nullable=True)

    # Relationships
    disease = relationship("Disease", back_populates="compatibilities")
    food = relationship("Food", back_populates="compatibilities")


class MealPlan(Base):
    __tablename__ = "meal_plans"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    name = Column(String(100), nullable=False)
    type = Column(String(20), nullable=False) # DAILY, WEEKLY, MONTHLY
    start_date = Column(Date, nullable=False)
    end_date = Column(Date, nullable=False)
    plan_data = Column(JSON, nullable=False) # Stores JSON recipe schedule
    is_saved = Column(Boolean, default=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    # Relationships
    user = relationship("User", back_populates="meal_plans")


class UserMetric(Base):
    __tablename__ = "user_metrics"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    date = Column(Date, nullable=False, server_default=func.current_date())
    weight = Column(Numeric(5, 2), nullable=True)
    bmi = Column(Numeric(4, 2), nullable=True)
    water_intake = Column(Numeric(4, 2), default=0.0) # in liters
    calorie_intake = Column(Numeric(6, 2), default=0.0) # in kcal
    protein_intake = Column(Numeric(5, 2), default=0.0) # in grams
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    # Relationships
    user = relationship("User", back_populates="metrics")


class Notification(Base):
    __tablename__ = "notifications"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    title = Column(String(150), nullable=False)
    message = Column(Text, nullable=False)
    type = Column(String(30), nullable=False) # REMINDER_WATER, REMINDER_MEAL, HEALTH_TIP, SYSTEM
    is_read = Column(Boolean, default=False)
    scheduled_time = Column(DateTime(timezone=True), nullable=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    # Relationships
    user = relationship("User", back_populates="notifications")


class ActivityLog(Base):
    __tablename__ = "activity_logs"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="SET NULL"), nullable=True)
    action = Column(String(100), nullable=False)
    details = Column(Text, nullable=True)
    ip_address = Column(String(45), nullable=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())

    # Relationships
    user = relationship("User", back_populates="activity_logs")
