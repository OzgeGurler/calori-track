ACTIVITY_MULTIPLIERS = {
    "sedentary": 1.2,
    "light": 1.375,
    "moderate": 1.55,
    "active": 1.725,
    "very_active": 1.9,
}

GOAL_ADJUSTMENTS = {
    "lose": -500,
    "maintain": 0,
    "gain": 300,
}


def calculate_targets(
    gender: str,
    age: int,
    height_cm: float,
    weight_kg: float,
    activity_level: str,
    goal_type: str,
) -> dict:
    height_m = height_cm / 100
    bmi = round(weight_kg / (height_m ** 2), 1)

    # Mifflin-St Jeor denklemi
    if gender == "male":
        bmr = 10 * weight_kg + 6.25 * height_cm - 5 * age + 5
        min_calories = 1500
    else:
        bmr = 10 * weight_kg + 6.25 * height_cm - 5 * age - 161
        min_calories = 1200

    tdee = bmr * ACTIVITY_MULTIPLIERS[activity_level]
    target_calories = max(min_calories, tdee + GOAL_ADJUSTMENTS[goal_type])

    # Makro dağılımı: %25 Protein, %45 Karbonhidrat, %30 Yağ
    target_protein = round((target_calories * 0.25) / 4, 1)
    target_carbs = round((target_calories * 0.45) / 4, 1)
    target_fat = round((target_calories * 0.30) / 9, 1)

    return {
        "bmi": bmi,
        "bmr": round(bmr, 2),
        "tdee": round(tdee, 2),
        "target_calories": round(target_calories, 1),
        "target_protein": target_protein,
        "target_carbs": target_carbs,
        "target_fat": target_fat,
    }
