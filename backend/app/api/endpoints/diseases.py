from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List, Optional
from app.db.database import get_db
from app.models.models import Disease
from app.schemas.schemas import DiseaseResponse, DiseaseCreate
from app.api import deps

router = APIRouter()

@router.get("", response_model=List[DiseaseResponse])
def list_diseases(
    search: Optional[str] = None,
    db: Session = Depends(get_db)
):
    """List diseases with optional name search filter."""
    query = db.query(Disease)
    if search:
        query = query.filter(Disease.name.ilike(f"%{search}%"))
    return query.all()

@router.get("/{id}", response_model=DiseaseResponse)
def get_disease(
    id: int,
    db: Session = Depends(get_db)
):
    """Retrieve details for a single disease profile."""
    disease = db.query(Disease).filter(Disease.id == id).first()
    if not disease:
        raise HTTPException(status_code=404, detail="Disease not found")
    return disease

# Admin CRUD endpoints
@router.post("", response_model=DiseaseResponse, status_code=status.HTTP_201_CREATED)
def create_disease(
    disease_in: DiseaseCreate,
    db: Session = Depends(get_db),
    admin_user = Depends(deps.get_current_admin_user)
):
    """Create a new disease guideline template (Admin only)."""
    existing = db.query(Disease).filter(Disease.name.ilike(disease_in.name)).first()
    if existing:
        raise HTTPException(status_code=400, detail="Disease with this name already exists")
        
    db_disease = Disease(
        name=disease_in.name,
        description=disease_in.description,
        causes=disease_in.causes,
        symptoms=disease_in.symptoms,
        risk_factors=disease_in.risk_factors,
        prevention=disease_in.prevention,
        recommended_foods=disease_in.recommended_foods,
        moderation_foods=disease_in.moderation_foods,
        avoid_foods=disease_in.avoid_foods,
        nutritional_guidelines=disease_in.nutritional_guidelines,
        references_info=disease_in.references_info,
        image_url=disease_in.image_url
    )
    db.add(db_disease)
    db.commit()
    db.refresh(db_disease)
    return db_disease

@router.put("/{id}", response_model=DiseaseResponse)
def update_disease(
    id: int,
    disease_in: DiseaseCreate,
    db: Session = Depends(get_db),
    admin_user = Depends(deps.get_current_admin_user)
):
    """Update a disease guideline template (Admin only)."""
    disease = db.query(Disease).filter(Disease.id == id).first()
    if not disease:
        raise HTTPException(status_code=404, detail="Disease not found")

    for field, value in disease_in.model_dump().items():
        setattr(disease, field, value)

    db.commit()
    db.refresh(disease)
    return disease

@router.delete("/{id}")
def delete_disease(
    id: int,
    db: Session = Depends(get_db),
    admin_user = Depends(deps.get_current_admin_user)
):
    """Delete a disease guideline template (Admin only)."""
    disease = db.query(Disease).filter(Disease.id == id).first()
    if not disease:
        raise HTTPException(status_code=404, detail="Disease not found")
        
    db.delete(disease)
    db.commit()
    return {"message": "Disease deleted successfully"}
