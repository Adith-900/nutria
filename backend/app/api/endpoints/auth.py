from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from datetime import timedelta
from pydantic import BaseModel, EmailStr
from app.db.database import get_db
from app.models.models import User
from app.schemas.schemas import UserCreate, UserResponse, Token
from app.core import security
from app.api import deps

router = APIRouter()

class LoginRequest(BaseModel):
    email: EmailStr
    password: str

class ResetRequest(BaseModel):
    email: EmailStr
    new_password: str

@router.post("/register", response_model=Token)
def register(user_in: UserCreate, db: Session = Depends(get_db)):
    """Register a new user and return an access token."""
    user = db.query(User).filter(User.email == user_in.email).first()
    if user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="The user with this email already exists in the system",
        )
    
    # Calculate age from Date of birth if provided
    age = None
    if user_in.date_of_birth:
        from datetime import date
        today = date.today()
        dob = user_in.date_of_birth
        age = today.year - dob.year - ((today.month, today.day) < (dob.month, dob.day))

    # Calculate BMI
    bmi = None
    if user_in.weight and user_in.height:
        height_m = user_in.height / 100.0
        bmi = round(user_in.weight / (height_m ** 2), 2)

    db_user = User(
        email=user_in.email,
        full_name=user_in.full_name,
        phone_number=user_in.phone_number,
        password_hash=security.get_password_hash(user_in.password),
        gender=user_in.gender,
        date_of_birth=user_in.date_of_birth,
        age=age,
        height=user_in.height,
        weight=user_in.weight,
        bmi=bmi,
        activity_level=user_in.activity_level,
        dietary_preference=user_in.dietary_preference,
        disease_conditions=user_in.disease_conditions,
        profile_picture=user_in.profile_picture
    )
    
    db.add(db_user)
    db.commit()
    db.refresh(db_user)
    
    access_token = security.create_access_token(subject=db_user.email)
    return {"access_token": access_token, "token_type": "bearer"}

@router.post("/login", response_model=Token)
def login(login_data: LoginRequest, db: Session = Depends(get_db)):
    """Log in user and return access token."""
    user = db.query(User).filter(User.email == login_data.email).first()
    if not user or not security.verify_password(login_data.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Incorrect email or password"
        )
    elif not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Inactive user account"
        )
    
    access_token = security.create_access_token(subject=user.email)
    return {"access_token": access_token, "token_type": "bearer"}

@router.post("/refresh-token", response_model=Token)
def refresh_token(current_user: User = Depends(deps.get_current_active_user)):
    """Refresh access token for active users."""
    access_token = security.create_access_token(subject=current_user.email)
    return {"access_token": access_token, "token_type": "bearer"}

@router.post("/reset-password")
def reset_password(reset_data: ResetRequest, db: Session = Depends(get_db)):
    """Reset password (mock verification for local/offline run)."""
    user = db.query(User).filter(User.email == reset_data.email).first()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No user found with this email"
        )
    
    user.password_hash = security.get_password_hash(reset_data.new_password)
    db.commit()
    return {"message": "Password updated successfully"}
