from typing import List, Optional
import httpx
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from .models import Food

OFF_SEARCH_URL = "https://tr.openfoodfacts.org/cgi/search.pl"
OFF_BARCODE_URL = "https://tr.openfoodfacts.org/api/v2/product/{barcode}.json"
HEADERS = {"User-Agent": "CaloriTrackApp/1.0 (student-project)"}


def _to_float(value) -> Optional[float]:
    if value is None or value == "":
        return None
    try:
        num = float(value)
        return round(num, 2) if num >= 0 else None
    except (TypeError, ValueError):
        return None


def _parse_and_save_product(product: dict, db: Session) -> Optional[Food]:
    code = str(product.get("code") or "").strip()[:100]
    name = (product.get("product_name_tr") or product.get("product_name") or "").strip()
    if not code or not name:
        return None

    nutriments = product.get("nutriments") or {}
    calories = _to_float(nutriments.get("energy-kcal_100g") or nutriments.get("energy-kcal"))
    if calories is None:
        return None

    protein = _to_float(nutriments.get("proteins_100g")) or 0.0
    carbs = _to_float(nutriments.get("carbohydrates_100g")) or 0.0
    fat = _to_float(nutriments.get("fat_100g")) or 0.0

    # Aynı ürün veritabanında zaten varsa tekrar ekleme, mevcut kaydı döndür
    existing = (
        db.query(Food)
        .filter(Food.source == "openfoodfacts", Food.external_id == code)
        .first()
    )
    if existing:
        return existing

    brand = (product.get("brands") or "").strip()[:150] or None
    image_url = product.get("image_front_small_url") or product.get("image_url")

    food = Food(
        name=name[:200],
        brand=brand,
        image_url=image_url,
        serving_grams=100,
        serving_label="100g",
        calories=calories,
        protein=protein,
        carbs=carbs,
        fat=fat,
        source="openfoodfacts",
        external_id=code,
        is_verified=False,  # Admin panelinden onaylanabilir
    )
    try:
        db.add(food)
        db.commit()
        db.refresh(food)
        return food
    except IntegrityError:
        db.rollback()
        return (
            db.query(Food)
            .filter(Food.source == "openfoodfacts", Food.external_id == code)
            .first()
        )


def fetch_and_cache_from_openfoodfacts(query: str, db: Session, limit: int = 8) -> List[Food]:
    params = {
        "search_terms": query,
        "search_simple": 1,
        "action": "process",
        "json": 1,
        "page_size": limit,
        "fields": "code,product_name,product_name_tr,brands,image_front_small_url,image_url,nutriments",
    }
    try:
        response = httpx.get(OFF_SEARCH_URL, params=params, headers=HEADERS, timeout=6.0)
        response.raise_for_status()
        products = response.json().get("products", [])
    except httpx.HTTPError:
        # Dış API yavaşsa veya erişilemezse uygulama çökmesin, boş liste dönsün
        return []

    saved_foods: List[Food] = []
    for product in products:
        saved = _parse_and_save_product(product, db)
        if saved:
            saved_foods.append(saved)
    return saved_foods


def fetch_by_barcode(barcode: str, db: Session) -> Optional[Food]:
    clean_barcode = barcode.strip()[:100]

    # 1. Önce yerel veritabanında ara
    existing = db.query(Food).filter(Food.external_id == clean_barcode).first()
    if existing:
        return existing

    # 2. Yoksa OpenFoodFacts'ten çekip önbelleğe kaydet
    try:
        response = httpx.get(
            OFF_BARCODE_URL.format(barcode=clean_barcode),
            headers=HEADERS,
            timeout=6.0,
        )
        response.raise_for_status()
        data = response.json()
    except httpx.HTTPError:
        return None

    if data.get("status") != 1 or not data.get("product"):
        return None

    product = data["product"]
    product.setdefault("code", clean_barcode)
    return _parse_and_save_product(product, db)
