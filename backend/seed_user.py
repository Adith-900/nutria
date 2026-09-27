"""
Seed script — creates a regular user and an admin user for local testing.

Run from the backend/ directory:
    d:\\NutriDiet\\backend\\venv\\Scripts\\python.exe seed_user.py
"""

import sys
import os

# Ensure the app package is importable
sys.path.insert(0, os.path.dirname(__file__))

import bcrypt
from datetime import date
from app.db.database import SessionLocal, Base, engine
from app.models.models import User

# Create all tables if they don't exist yet
Base.metadata.create_all(bind=engine)

def hash_password(plain: str) -> str:
    return bcrypt.hashpw(plain.encode("utf-8"), bcrypt.gensalt()).decode("utf-8")

SEED_USERS = [
    {
        "full_name": "Test User",
        "email": "user@nutridiet.com",
        "password": "password123",
        "gender": "Male",
        "date_of_birth": date(1995, 6, 15),
        "height": 175.0,
        "weight": 70.0,
        "bmi": 22.9,
        "activity_level": "MODERATELY_ACTIVE",
        "dietary_preference": "NONE",
        "disease_conditions": [],
        "is_admin": False,
    },
    {
        "full_name": "Admin User",
        "email": "admin@nutridiet.com",
        "password": "admin123",
        "gender": "Female",
        "date_of_birth": date(1990, 1, 1),
        "height": 165.0,
        "weight": 60.0,
        "bmi": 22.0,
        "activity_level": "MODERATELY_ACTIVE",
        "dietary_preference": "VEGETARIAN",
        "disease_conditions": [],
        "is_admin": True,
    },
]


def seed():
    db = SessionLocal()
    try:
        created = 0
        skipped = 0
        for u in SEED_USERS:
            existing = db.query(User).filter(User.email == u["email"]).first()
            if existing:
                print(f"  [SKIP]  {u['email']} already exists")
                skipped += 1
                continue

            user = User(
                full_name=u["full_name"],
                email=u["email"],
                password_hash=hash_password(u["password"]),
                gender=u["gender"],
                date_of_birth=u["date_of_birth"],
                height=u["height"],
                weight=u["weight"],
                bmi=u["bmi"],
                activity_level=u["activity_level"],
                dietary_preference=u["dietary_preference"],
                disease_conditions=u["disease_conditions"],
                is_admin=u["is_admin"],
                is_active=True,
            )
            db.add(user)
            db.commit()
            db.refresh(user)
            role = "ADMIN" if u["is_admin"] else "USER "
            print(f"  [OK]    [{role}] {u['email']}  (password: {u['password']})")
            created += 1

        print(f"\nDone — {created} created, {skipped} skipped.")
    finally:
        db.close()


if __name__ == "__main__":
    print("Seeding users...\n")
    seed()
