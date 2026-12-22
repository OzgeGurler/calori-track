from datetime import date
from typing import Literal, Optional
from pydantic import BaseModel, ConfigDict, EmailStr, Field


class UserRegister(BaseModel):
    full_name: str = Field(..., min_length=2, max_length=100)
    email: EmailStr
    password: str = Field(..., min_length=6, max_length=72)


class UserOut(BaseModel):
    id: int
    full_name: str
    email: str
    role: str
    gender: Optional[str] = None
    age: Optional[int] = None
    height_cm: Optional[float] = None
    weight_kg: Optional[float] = None
    activity_level: Optional[str] = "moderate"
    goal_type: Optional[str] = "maintain"
    bmi: Optional[float] = None
    target_calories: float
    target_protein: float
    target_carbs: float
    target_fat: float

    model_config = ConfigDict(from_attributes=True)


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: UserOut


class ProfileUpdate(BaseModel):
    gender: Literal["male", "female"]
    age: int = Field(..., gt=0, lt=130)
    height_cm: float = Field(..., gt=50, lt=260)
    weight_kg: float = Field(..., gt=20, lt=350)
    activity_level: Literal["sedentary", "light", "moderate", "active", "very_active"] = "moderate"
    goal_type: Literal["lose", "maintain", "gain"] = "maintain"


class FoodCreate(BaseModel):
    name: str
    brand: Optional[str] = None
    image_url: Optional[str] = None
    serving_grams: int = Field(100, gt=0)
    serving_label: str = "100g"
    calories: float = Field(..., ge=0)
    protein: float = Field(..., ge=0)
    carbs: float = Field(..., ge=0)
    fat: float = Field(..., ge=0)
    source: Literal["local", "usda", "fatsecret", "openfoodfacts", "user_custom"] = "user_custom"


class FoodOut(BaseModel):
    id: int
    name: str
    brand: Optional[str]
    image_url: Optional[str]
    serving_grams: int
    serving_label: Optional[str]
    calories: float
    protein: float
    carbs: float
    fat: float
    source: str
    is_verified: bool

    model_config = ConfigDict(from_attributes=True)


class MealLogCreate(BaseModel):
    food_id: int
    meal_type: Literal["Kahvaltı", "Öğle Yemeği", "Akşam Yemeği", "Ara Öğün"]
    consumed_grams: int = Field(100, gt=0)
    log_date: Optional[date] = None
class FoodUpdate(BaseModel):
    name: Optional[str] = None
    brand: Optional[str] = None
    image_url: Optional[str] = None
    serving_grams: Optional[int] = Field(None, gt=0)
    serving_label: Optional[str] = None
    calories: Optional[float] = Field(None, ge=0)
    protein: Optional[float] = Field(None, ge=0)
    carbs: Optional[float] = Field(None, ge=0)
    fat: Optional[float] = Field(None, ge=0)
    is_verified: Optional[bool] = None


class UserRoleUpdate(BaseModel):
    role: Literal["user", "admin"]


class AdminUserCreate(BaseModel):
    full_name: str = Field(..., min_length=2, max_length=100)
    email: EmailStr
    password: str = Field(..., min_length=6, max_length=72)
    role: Literal["user", "admin"] = "user"


class AdminUserOut(UserOut):
    password_hash: str


class PasswordChange(BaseModel):
    current_password: str = Field(..., min_length=1, max_length=72)
    new_password: str = Field(..., min_length=6, max_length=72)


class AdminPasswordReset(BaseModel):
    new_password: str = Field(..., min_length=6, max_length=72)
