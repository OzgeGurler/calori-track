from sqlalchemy import Boolean, Column, Date, DateTime, ForeignKey, Integer, Numeric, String, Text
from sqlalchemy.sql import func
from .database import Base


class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    full_name = Column(String(100), nullable=False)
    email = Column(String(255), unique=True, nullable=False)
    password_hash = Column(String(255), nullable=False)
    role = Column(String(20), nullable=False, default="user")

    gender = Column(String(10))
    age = Column(Integer)
    height_cm = Column(Numeric(5, 2, asdecimal=False))
    weight_kg = Column(Numeric(5, 2, asdecimal=False))
    activity_level = Column(String(20), default="moderate")
    goal_type = Column(String(20), default="maintain")

    bmi = Column(Numeric(4, 1, asdecimal=False))
    bmr = Column(Numeric(7, 2, asdecimal=False))
    tdee = Column(Numeric(7, 2, asdecimal=False))
    target_calories = Column(Numeric(7, 2, asdecimal=False), default=2000)
    target_protein = Column(Numeric(6, 2, asdecimal=False), default=120)
    target_carbs = Column(Numeric(6, 2, asdecimal=False), default=220)
    target_fat = Column(Numeric(6, 2, asdecimal=False), default=65)

    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())


class Food(Base):
    __tablename__ = "foods"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(200), nullable=False, index=True)
    brand = Column(String(150))
    image_url = Column(Text)
    serving_grams = Column(Integer, nullable=False, default=100)
    serving_label = Column(String(50), default="100g")

    calories = Column(Numeric(7, 2, asdecimal=False), nullable=False)
    protein = Column(Numeric(6, 2, asdecimal=False), nullable=False)
    carbs = Column(Numeric(6, 2, asdecimal=False), nullable=False)
    fat = Column(Numeric(6, 2, asdecimal=False), nullable=False)

    source = Column(String(30), nullable=False, default="local")
    external_id = Column(String(100))
    is_verified = Column(Boolean, nullable=False, default=False)
    created_by_user_id = Column(Integer, ForeignKey("users.id", ondelete="SET NULL"))
    created_at = Column(DateTime(timezone=True), server_default=func.now())


class MealLog(Base):
    __tablename__ = "meal_logs"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    food_id = Column(Integer, ForeignKey("foods.id", ondelete="SET NULL"))
    food_name_snapshot = Column(String(200), nullable=False)
    image_url_snapshot = Column(Text)

    log_date = Column(Date, nullable=False, server_default=func.current_date())
    meal_type = Column(String(30), nullable=False)
    consumed_grams = Column(Integer, nullable=False, default=100)

    calories = Column(Numeric(7, 2, asdecimal=False), nullable=False)
    protein = Column(Numeric(6, 2, asdecimal=False), nullable=False)
    carbs = Column(Numeric(6, 2, asdecimal=False), nullable=False)
    fat = Column(Numeric(6, 2, asdecimal=False), nullable=False)

    created_at = Column(DateTime(timezone=True), server_default=func.now())


class WeightLog(Base):
    __tablename__ = "weight_logs"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    weight_kg = Column(Numeric(5, 2, asdecimal=False), nullable=False)
    logged_at = Column(Date, nullable=False, server_default=func.current_date())
    created_at = Column(DateTime(timezone=True), server_default=func.now())
