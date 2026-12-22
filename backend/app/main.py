from datetime import date
from typing import List, Optional
from fastapi import Depends, FastAPI, HTTPException, Query, status
from fastapi.middleware.cors import CORSMiddleware
from .food_service import fetch_and_cache_from_openfoodfacts, fetch_by_barcode
from .admin_routes import router as admin_router
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy.orm import Session

from .auth import create_access_token, get_current_user, hash_password, verify_password
from .database import get_db
from .models import Food, MealLog, User, WeightLog
from .nutrition import calculate_targets
from .schemas import (
    FoodCreate,
    FoodOut,
    MealLogCreate,
    PasswordChange,
    ProfileUpdate,
    TokenResponse,
    UserOut,
    UserRegister,
)

app = FastAPI(title="CaloriTrack API", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
app.include_router(admin_router)



@app.get("/", tags=["Sistem"])
def health_check():
    return {"status": "ok", "service": "CaloriTrack API"}


# --- KİMLİK DOĞRULAMA (AUTH) ---

@app.post("/auth/register", response_model=TokenResponse, status_code=201, tags=["Auth"])
def register(payload: UserRegister, db: Session = Depends(get_db)):
    existing = db.query(User).filter(User.email == payload.email.lower()).first()
    if existing:
        raise HTTPException(status_code=400, detail="Bu e-posta adresi zaten kayıtlı")

    user = User(
        full_name=payload.full_name.strip(),
        email=payload.email.lower(),
        password_hash=hash_password(payload.password),
        role="user",
    )
    db.add(user)
    db.commit()
    db.refresh(user)

    token = create_access_token(user.id, user.role)
    return {"access_token": token, "token_type": "bearer", "user": user}


@app.post("/auth/login", response_model=TokenResponse, tags=["Auth"])
def login(
    form_data: OAuth2PasswordRequestForm = Depends(),
    db: Session = Depends(get_db),
):
    # OAuth2 standardı gereği e-posta adresi 'username' alanında gelir
    user = db.query(User).filter(User.email == form_data.username.lower()).first()
    if not user or not verify_password(form_data.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="E-posta veya şifre hatalı",
        )

    token = create_access_token(user.id, user.role)
    return {"access_token": token, "token_type": "bearer", "user": user}


@app.get("/auth/me", response_model=UserOut, tags=["Auth"])
def get_me(current_user: User = Depends(get_current_user)):
    return current_user


@app.put("/auth/change-password", tags=["Auth"])
def change_my_password(
    payload: PasswordChange,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if not verify_password(payload.current_password, current_user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Mevcut şifreniz hatalı",
        )
    if payload.current_password == payload.new_password:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Yeni şifre mevcut şifreden farklı olmalıdır",
        )

    current_user.password_hash = hash_password(payload.new_password)
    db.commit()
    return {"updated": True, "message": "Şifreniz başarıyla güncellendi"}


# --- PROFİL VE GÜNLÜK ÖZET ---

@app.put("/users/me/profile", tags=["Kullanıcı"])
def update_my_profile(
    payload: ProfileUpdate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    targets = calculate_targets(
        gender=payload.gender,
        age=payload.age,
        height_cm=payload.height_cm,
        weight_kg=payload.weight_kg,
        activity_level=payload.activity_level,
        goal_type=payload.goal_type,
    )

    current_user.gender = payload.gender
    current_user.age = payload.age
    current_user.height_cm = payload.height_cm
    current_user.weight_kg = payload.weight_kg
    current_user.activity_level = payload.activity_level
    current_user.goal_type = payload.goal_type

    current_user.bmi = targets["bmi"]
    current_user.bmr = targets["bmr"]
    current_user.tdee = targets["tdee"]
    current_user.target_calories = targets["target_calories"]
    current_user.target_protein = targets["target_protein"]
    current_user.target_carbs = targets["target_carbs"]
    current_user.target_fat = targets["target_fat"]

    db.add(WeightLog(user_id=current_user.id, weight_kg=payload.weight_kg))
    db.commit()
    db.refresh(current_user)

    return {
        "user_id": current_user.id,
        "full_name": current_user.full_name,
        **targets,
    }


@app.get("/users/me/dashboard", tags=["Kullanıcı"])
def get_my_dashboard(
    log_date: Optional[date] = Query(default=None),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    target_date = log_date or date.today()
    logs = (
        db.query(MealLog)
        .filter(MealLog.user_id == current_user.id, MealLog.log_date == target_date)
        .order_by(MealLog.created_at.asc())
        .all()
    )

    meals = {
        "Kahvaltı": [],
        "Öğle Yemeği": [],
        "Akşam Yemeği": [],
        "Ara Öğün": [],
    }

    total_calories = 0.0
    total_protein = 0.0
    total_carbs = 0.0
    total_fat = 0.0

    for log in logs:
        total_calories += log.calories
        total_protein += log.protein
        total_carbs += log.carbs
        total_fat += log.fat

        meals.setdefault(log.meal_type, []).append({
            "log_id": log.id,
            "food_id": log.food_id,
            "name": log.food_name_snapshot,
            "image_url": log.image_url_snapshot or "",
            "grams": log.consumed_grams,
            "calories": log.calories,
            "protein": log.protein,
            "carbs": log.carbs,
            "fat": log.fat,
        })

    return {
        "date": str(target_date),
        "user_bmi": current_user.bmi,
        "targets": {
            "calories": current_user.target_calories,
            "protein": current_user.target_protein,
            "carbs": current_user.target_carbs,
            "fat": current_user.target_fat,
        },
        "totals": {
            "calories": round(total_calories, 1),
            "protein": round(total_protein, 1),
            "carbs": round(total_carbs, 1),
            "fat": round(total_fat, 1),
            "remaining_calories": round(max(0.0, current_user.target_calories - total_calories), 1),
        },
        "meals": meals,
    }


# --- BESİNLER VE ÖĞÜNLER ---

@app.get("/foods", response_model=List[FoodOut], tags=["Besinler"])
def search_foods(
    q: Optional[str] = Query(default=None),
    include_external: bool = Query(default=True),
    db: Session = Depends(get_db),
):
    query = db.query(Food)
    if q:
        clean_q = q.strip()
        local_results = (
            query.filter(Food.name.ilike(f"%{clean_q}%"))
            .order_by(Food.is_verified.desc(), Food.name.asc())
            .limit(50)
            .all()
        )

        # Yerel sonuç 5'ten azsa dış API'den çek, önbelleğe al ve birleştir
        if include_external and len(clean_q) >= 2 and len(local_results) < 5:
            external_results = fetch_and_cache_from_openfoodfacts(clean_q, db)
            seen_ids = {item.id for item in local_results}
            for item in external_results:
                if item.id not in seen_ids:
                    local_results.append(item)
                    seen_ids.add(item.id)

        return local_results

    return query.order_by(Food.is_verified.desc(), Food.name.asc()).limit(50).all()


@app.get("/foods/barcode/{barcode}", response_model=FoodOut, tags=["Besinler"])
def get_food_by_barcode(barcode: str, db: Session = Depends(get_db)):
    food = fetch_by_barcode(barcode, db)
    if not food:
        raise HTTPException(status_code=404, detail="Bu barkoda ait besin bulunamadı")
    return food



@app.post("/meals", status_code=201, tags=["Öğünler"])
def add_meal_log(
    payload: MealLogCreate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    food = db.query(Food).filter(Food.id == payload.food_id).first()
    if not food:
        raise HTTPException(status_code=404, detail="Besin bulunamadı")

    ratio = payload.consumed_grams / food.serving_grams
    log = MealLog(
        user_id=current_user.id,
        food_id=food.id,
        food_name_snapshot=food.name,
        image_url_snapshot=food.image_url,
        log_date=payload.log_date or date.today(),
        meal_type=payload.meal_type,
        consumed_grams=payload.consumed_grams,
        calories=round(food.calories * ratio, 2),
        protein=round(food.protein * ratio, 2),
        carbs=round(food.carbs * ratio, 2),
        fat=round(food.fat * ratio, 2),
    )
    db.add(log)
    db.commit()
    db.refresh(log)

    return {
        "log_id": log.id,
        "meal_type": log.meal_type,
        "name": log.food_name_snapshot,
        "grams": log.consumed_grams,
        "calories": log.calories,
        "protein": log.protein,
        "carbs": log.carbs,
        "fat": log.fat,
    }


@app.delete("/meals/{log_id}", tags=["Öğünler"])
def delete_meal_log(
    log_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    log = (
        db.query(MealLog)
        .filter(MealLog.id == log_id, MealLog.user_id == current_user.id)
        .first()
    )
    if not log:
        raise HTTPException(status_code=404, detail="Öğün kaydı bulunamadı")
    db.delete(log)
    db.commit()
    return {"deleted": True, "log_id": log_id}
