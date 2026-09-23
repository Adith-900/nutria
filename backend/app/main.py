from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.core.config import settings
from app.db.database import Base, engine
from app.api.endpoints import auth, users, diseases, foods, recommendations, meal_plans, reports, admin

# Auto-create tables (extremely useful for local runs & fallback SQLite configs)
Base.metadata.create_all(bind=engine)

app = FastAPI(
    title=settings.PROJECT_NAME,
    description="Backend API for NutriDiet - AI-Powered Nutrition & Disease Diet Platform",
    version="1.0.0",
    openapi_url=f"{settings.API_V1_STR}/openapi.json",
    docs_url="/docs"
)

# CORS configurations
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.BACKEND_CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Include API Routers
app.include_router(auth.router, prefix=f"{settings.API_V1_STR}/auth", tags=["Authentication"])
app.include_router(users.router, prefix=f"{settings.API_V1_STR}/users", tags=["Users"])
app.include_router(diseases.router, prefix=f"{settings.API_V1_STR}/diseases", tags=["Diseases"])
app.include_router(foods.router, prefix=f"{settings.API_V1_STR}/foods", tags=["Foods"])
app.include_router(recommendations.router, prefix=f"{settings.API_V1_STR}/recommendations", tags=["Recommendations"])
app.include_router(meal_plans.router, prefix=f"{settings.API_V1_STR}/meal-plans", tags=["Meal Plans"])
app.include_router(reports.router, prefix=f"{settings.API_V1_STR}/reports", tags=["PDF/CSV Reports"])
app.include_router(admin.router, prefix=f"{settings.API_V1_STR}/admin", tags=["Admin Control Panel"])

@app.get("/")
def read_root():
    return {
        "status": "online",
        "service": "NutriDiet API Gateway",
        "documentation": "/docs"
    }
