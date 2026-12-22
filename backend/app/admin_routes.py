from datetime import date
from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy import func
from sqlalchemy.orm import Session

from .auth import get_current_admin, hash_password
from .database import get_db
from .models import Food, MealLog, User
from .schemas import (
    AdminPasswordReset,
    AdminUserCreate,
    AdminUserOut,
    FoodCreate,
    FoodOut,
    FoodUpdate,
    UserOut,
    UserRoleUpdate,
)

router = APIRouter(
    prefix="/admin",
    tags=["Admin"],
    dependencies=[Depends(get_current_admin)],
)


# 1. PANEL ÖZET İSTATİSTİKLERİ
@router.get("/stats")
def get_admin_stats(db: Session = Depends(get_db)):
    total_users = db.query(func.count(User.id)).scalar()
    total_foods = db.query(func.count(Food.id)).scalar()
    verified_foods = db.query(func.count(Food.id)).filter(Food.is_verified.is_(True)).scalar()
    pending_foods = db.query(func.count(Food.id)).filter(Food.is_verified.is_(False)).scalar()
    today_meal_logs = (
        db.query(func.count(MealLog.id))
        .filter(MealLog.log_date == date.today())
        .scalar()
    )

    return {
        "total_users": total_users,
        "total_foods": total_foods,
        "verified_foods": verified_foods,
        "pending_foods": pending_foods,
        "today_meal_logs": today_meal_logs,
    }


# 2. KULLANICILARI LİSTELE (Admin e-posta ve şifre hash bilgisini görür)
@router.get("/users", response_model=List[AdminUserOut])
def list_users(db: Session = Depends(get_db)):
    return db.query(User).order_by(User.id.asc()).all()


# 3. KULLANICI ROLÜ DEĞİŞTİR (user <-> admin)
@router.patch("/users/{user_id}/role", response_model=UserOut)
def update_user_role(
    user_id: int,
    payload: UserRoleUpdate,
    current_admin: User = Depends(get_current_admin),
    db: Session = Depends(get_db),
):
    if user_id == current_admin.id:
        raise HTTPException(status_code=400, detail="Kendi yönetici yetkinizi değiştiremezsiniz")

    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="Kullanıcı bulunamadı")

    user.role = payload.role
    db.commit()
    db.refresh(user)
    return user


# 4. BESİNLERİ FİLTRELE (Örn: ?verified=false ile onay bekleyenler)
@router.get("/foods", response_model=List[FoodOut])
def list_admin_foods(
    verified: Optional[bool] = Query(default=None),
    source: Optional[str] = Query(default=None),
    q: Optional[str] = Query(default=None),
    db: Session = Depends(get_db),
):
    query = db.query(Food)
    if verified is not None:
        query = query.filter(Food.is_verified.is_(verified))
    if source:
        query = query.filter(Food.source == source)
    if q:
        query = query.filter(Food.name.ilike(f"%{q.strip()}%"))

    return query.order_by(Food.is_verified.asc(), Food.created_at.desc()).limit(100).all()


# 5. BESİNİ DÜZENLE
@router.patch("/foods/{food_id}", response_model=FoodOut)
def update_food(
    food_id: int,
    payload: FoodUpdate,
    db: Session = Depends(get_db),
):
    food = db.query(Food).filter(Food.id == food_id).first()
    if not food:
        raise HTTPException(status_code=404, detail="Besin bulunamadı")

    updates = payload.model_dump(exclude_unset=True)
    for key, value in updates.items():
        setattr(food, key, value)

    db.commit()
    db.refresh(food)
    return food


# 6. TEK TIKLA BESİN ONAYLA
@router.patch("/foods/{food_id}/verify", response_model=FoodOut)
def verify_food(food_id: int, db: Session = Depends(get_db)):
    food = db.query(Food).filter(Food.id == food_id).first()
    if not food:
        raise HTTPException(status_code=404, detail="Besin bulunamadı")

    food.is_verified = True
    db.commit()
    db.refresh(food)
    return food


# 7. BESİN SİL
@router.delete("/foods/{food_id}")
def delete_food(food_id: int, db: Session = Depends(get_db)):
    food = db.query(Food).filter(Food.id == food_id).first()
    if not food:
        raise HTTPException(status_code=404, detail="Besin bulunamadı")

    db.delete(food)
    db.commit()
    return {"deleted": True, "food_id": food_id}


# 8. ADMİN YENİ KULLANICI EKLE
@router.post("/users", response_model=UserOut, status_code=201)
def create_user_by_admin(
    payload: AdminUserCreate,
    db: Session = Depends(get_db),
):
    existing = db.query(User).filter(User.email == payload.email.lower()).first()
    if existing:
        raise HTTPException(status_code=400, detail="Bu e-posta adresi zaten kayıtlı")

    user = User(
        full_name=payload.full_name.strip(),
        email=payload.email.lower(),
        password_hash=hash_password(payload.password),
        role=payload.role,
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    return user


# 9. ADMİN KULLANICI SİL
@router.delete("/users/{user_id}")
def delete_user_by_admin(
    user_id: int,
    current_admin: User = Depends(get_current_admin),
    db: Session = Depends(get_db),
):
    if user_id == current_admin.id:
        raise HTTPException(status_code=400, detail="Kendi yönetici hesabınızı silemezsiniz")

    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="Kullanıcı bulunamadı")

    db.delete(user)
    db.commit()
    return {"deleted": True, "user_id": user_id}


# 10. ADMİN YENİ BESİN EKLE (DOĞRUDAN ONAYLI)
@router.post("/foods", response_model=FoodOut, status_code=201)
def create_food_by_admin(
    payload: FoodCreate,
    current_admin: User = Depends(get_current_admin),
    db: Session = Depends(get_db),
):
    food = Food(
        name=payload.name.strip(),
        brand=payload.brand.strip() if payload.brand else None,
        image_url=payload.image_url.strip() if payload.image_url else None,
        serving_grams=payload.serving_grams,
        serving_label=payload.serving_label.strip() if payload.serving_label else "100g",
        calories=payload.calories,
        protein=payload.protein,
        carbs=payload.carbs,
        fat=payload.fat,
        source=payload.source if payload.source != "user_custom" else "local",
        is_verified=True,
        created_by_user_id=current_admin.id,
    )
    db.add(food)
    db.commit()
    db.refresh(food)
    return food


# 11. ADMİN KULLANICI ŞİFRESİNİ SIFIRLA / YENİ ŞİFRE ATA
@router.patch("/users/{user_id}/password")
def reset_user_password_by_admin(
    user_id: int,
    payload: AdminPasswordReset,
    db: Session = Depends(get_db),
):
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(status_code=404, detail="Kullanıcı bulunamadı")

    user.password_hash = hash_password(payload.new_password)
    db.commit()
    return {
        "updated": True,
        "user_id": user.id,
        "email": user.email,
        "message": "Kullanıcı şifresi güncellendi",
    }
