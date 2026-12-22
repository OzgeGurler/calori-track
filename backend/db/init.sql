-- 1. KULLANICILAR VE HEDEFLER TABLOSU
CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(20) NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin')),

    -- Fiziksel bilgiler (Mifflin-St Jeor ve VKİ için)
    gender VARCHAR(10) CHECK (gender IN ('male', 'female')),
    age INTEGER CHECK (age > 0 AND age < 130),
    height_cm NUMERIC(5,2) CHECK (height_cm > 0),
    weight_kg NUMERIC(5,2) CHECK (weight_kg > 0),
    activity_level VARCHAR(20) DEFAULT 'moderate'
        CHECK (activity_level IN ('sedentary', 'light', 'moderate', 'active', 'very_active')),
    goal_type VARCHAR(20) DEFAULT 'maintain'
        CHECK (goal_type IN ('lose', 'maintain', 'gain')),

    -- Hesaplanan günlük hedefler (Flutter Dashboard ile birebir uyumlu)
    bmi NUMERIC(4,1),
    bmr NUMERIC(7,2),
    tdee NUMERIC(7,2),
    target_calories NUMERIC(7,2) DEFAULT 2000,
    target_protein NUMERIC(6,2) DEFAULT 120,
    target_carbs NUMERIC(6,2) DEFAULT 220,
    target_fat NUMERIC(6,2) DEFAULT 65,

    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. BESİN KATALOĞU VE 3 KATMANLI ÖNBELLEK TABLOSU
CREATE TABLE IF NOT EXISTS foods (
    id SERIAL PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    brand VARCHAR(150),
    image_url TEXT,
    serving_grams INTEGER NOT NULL DEFAULT 100 CHECK (serving_grams > 0),
    serving_label VARCHAR(50) DEFAULT '100g',

    -- Besin değerleri (serving_grams baz alınarak)
    calories NUMERIC(7,2) NOT NULL CHECK (calories >= 0),
    protein NUMERIC(6,2) NOT NULL CHECK (protein >= 0),
    carbs NUMERIC(6,2) NOT NULL CHECK (carbs >= 0),
    fat NUMERIC(6,2) NOT NULL CHECK (fat >= 0),

    -- 3 katmanlı kaynak yönetimi ve admin onayı
    source VARCHAR(30) NOT NULL DEFAULT 'local'
        CHECK (source IN ('local', 'usda', 'fatsecret', 'openfoodfacts', 'user_custom')),
    external_id VARCHAR(100),
    is_verified BOOLEAN NOT NULL DEFAULT FALSE,
    created_by_user_id INTEGER REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),

    UNIQUE (source, external_id)
);

-- Arama hızı için indeks
CREATE INDEX IF NOT EXISTS idx_foods_name ON foods (LOWER(name));

-- 3. GÜNLÜK ÖĞÜN KAYITLARI TABLOSU
CREATE TABLE IF NOT EXISTS meal_logs (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    food_id INTEGER REFERENCES foods(id) ON DELETE SET NULL,
    food_name_snapshot VARCHAR(200) NOT NULL,
    image_url_snapshot TEXT,

    log_date DATE NOT NULL DEFAULT CURRENT_DATE,
    meal_type VARCHAR(30) NOT NULL
        CHECK (meal_type IN ('Kahvaltı', 'Öğle Yemeği', 'Akşam Yemeği', 'Ara Öğün')),
    consumed_grams INTEGER NOT NULL DEFAULT 100 CHECK (consumed_grams > 0),

    -- Tüketilen gramaja göre hesaplanmış anlık değerler
    calories NUMERIC(7,2) NOT NULL CHECK (calories >= 0),
    protein NUMERIC(6,2) NOT NULL CHECK (protein >= 0),
    carbs NUMERIC(6,2) NOT NULL CHECK (carbs >= 0),
    fat NUMERIC(6,2) NOT NULL CHECK (fat >= 0),

    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Günlük özet sorgusu hızı için indeks
CREATE INDEX IF NOT EXISTS idx_meal_logs_user_date ON meal_logs (user_id, log_date);

-- 4. KİLO TAKİP GEÇMİŞİ TABLOSU
CREATE TABLE IF NOT EXISTS weight_logs (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    weight_kg NUMERIC(5,2) NOT NULL CHECK (weight_kg > 0),
    logged_at DATE NOT NULL DEFAULT CURRENT_DATE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- BAŞLANGIÇ VERİLERİ (Test kullanıcısı + main.dart örnek besinleri)
INSERT INTO users (
    full_name, email, password_hash, role,
    gender, age, height_cm, weight_kg, activity_level, goal_type,
    bmi, bmr, tdee, target_calories, target_protein, target_carbs, target_fat
) VALUES (
    'Demo Kullanıcı', 'demo@caloritrack.com', 'gecici_hash', 'admin',
    'male', 25, 178.0, 71.0, 'moderate', 'maintain',
    22.4, 1702.5, 2100.0, 2100.0, 130.0, 240.0, 65.0
) ON CONFLICT (email) DO NOTHING;

INSERT INTO foods (name, image_url, serving_grams, serving_label, calories, protein, carbs, fat, source, is_verified) VALUES
    ('Haşlanmış Yumurta (2 Adet)', 'https://images.unsplash.com/photo-1482049016688-2d3e1b311543?w=200', 100, '2 Adet', 155, 12.6, 1.1, 10.6, 'local', TRUE),
    ('Izgara Tavuk Göğsü (100g)', 'https://images.unsplash.com/photo-1532550907401-a500c9a57435?w=200', 100, '100g', 165, 31.0, 0.0, 3.6, 'local', TRUE),
    ('Yulaf Ezmesi (100g)', 'https://images.unsplash.com/photo-1517673132405-a56a62b18caf?w=200', 100, '100g', 389, 16.9, 66.3, 6.9, 'local', TRUE),
    ('Zeytinyağlı Mercimek Çorbası (1 Kase)', 'https://images.unsplash.com/photo-1547592166-23ac45744acd?w=200', 250, '1 Kase', 180, 9.0, 26.0, 4.5, 'local', TRUE),
    ('Pirinç Pilavı (1 Porsiyon)', 'https://images.unsplash.com/photo-1516684732162-798a0062be99?w=200', 150, '1 Porsiyon', 195, 4.1, 42.0, 0.5, 'local', TRUE),
    ('Menemen (1 Porsiyon)', 'https://images.unsplash.com/photo-1525351484163-7529414344d8?w=200', 200, '1 Porsiyon', 210, 11.2, 8.4, 14.8, 'local', TRUE),
    ('Izgara Köfte (4 Adet)', 'https://images.unsplash.com/photo-1529042410759-befb1204b468?w=200', 120, '4 Adet', 260, 21.0, 6.0, 17.0, 'local', TRUE),
    ('Tam Buğday Ekmeği (2 Dilim)', 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=200', 60, '2 Dilim', 150, 5.4, 28.2, 1.8, 'local', TRUE),
    ('Süzme Yoğurt (1 Kase)', 'https://images.unsplash.com/photo-1488477181946-6428a0291777?w=200', 150, '1 Kase', 145, 9.0, 5.5, 9.5, 'local', TRUE),
    ('Muz (1 Orta Boy)', 'https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?w=200', 120, '1 Adet', 105, 1.3, 27.0, 0.4, 'local', TRUE),
    ('Avokado (Yarım)', 'https://images.unsplash.com/photo-1523049673857-eb18f1d7b578?w=200', 100, 'Yarım', 160, 2.0, 8.5, 14.7, 'local', TRUE),
    ('Somon Izgara (150g)', 'https://images.unsplash.com/photo-1467003909585-2f8a72700288?w=200', 150, '150g', 312, 30.0, 0.0, 20.5, 'local', TRUE),
    ('Çiğ Badem (1 Avuç)', 'https://images.unsplash.com/photo-1508061253366-f7da158b6d46?w=200', 30, '1 Avuç', 173, 6.4, 6.5, 15.0, 'local', TRUE),
    ('Yeşil Salata (1 Kase)', 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=200', 150, '1 Kase', 45, 2.0, 7.5, 0.6, 'local', TRUE),
    ('Tam Buğday Makarna (1 Porsiyon)', 'https://www.mutlumakarna.com.tr/app/Images/sebzeli-tavuklu-tam-bugday-kalem-makarna_1755696974.webp', 180, '1 Porsiyon', 220, 8.0, 42.0, 1.5, 'local', TRUE),
    ('Izgara Hindi Göğsü (100g)', 'https://imgrosetta.yemek.com/file/117739/117739-1250x833.jpg', 100, '100g', 135, 29.0, 0.0, 1.5, 'local', TRUE),
    ('Fırında Tatlı Patates (1 Porsiyon)', 'https://d17wu0fn6x6rgz.cloudfront.net/img/w/tarif/mgt/tatli-patates.webp', 150, '1 Porsiyon', 130, 2.0, 30.0, 0.2, 'local', TRUE),
    ('Tam Buğday Lavaş (1 Adet)', 'https://static.ticimax.cloud/cdn-cgi/image/width=-,quality=85/62068/uploads/urunresimleri/buyuk/asrin-tandiri-tam-bugdayli-lavas-330-g-8f-a26.jpg', 60, '1 Adet', 160, 5.0, 30.0, 2.0, 'local', TRUE);
