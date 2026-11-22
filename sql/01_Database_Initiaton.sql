USE aerosafe_db;

-- AIRPORTS

CREATE TABLE IF NOT EXISTS airports (
    airport_id VARCHAR(10) PRIMARY KEY,
    airport_name VARCHAR(255),
    province VARCHAR(100),
    latitude DECIMAL(11,7),
    longitude DECIMAL(11,7)
);

-- TSB REPORTS

CREATE TABLE IF NOT EXISTS tsb_reports (
    tsb_occurrence_no VARCHAR(50) PRIMARY KEY,
    occ_id VARCHAR(50),
    occurrence_date DATE,
    summary_text LONGTEXT,
    language VARCHAR(30),
    report_title TEXT,
    findings LONGTEXT,
    report_url TEXT
);

-- CADORS OCCURRENCES

CREATE TABLE IF NOT EXISTS occurrences (
    cadorsnumber VARCHAR(50) PRIMARY KEY,

    airport_id VARCHAR(10),

    tsb_occurrence_no VARCHAR(50),
    tsb_number_raw VARCHAR(50),

    occurrence_date DATE,
    occurrence_datetime_utc DATETIME,

    province VARCHAR(100),
    occurrence_class VARCHAR(150),

    fatalities INT,
    injuries INT,

    missing_airport BOOLEAN,
    missing_time BOOLEAN,

    CONSTRAINT fk_occ_airport
        FOREIGN KEY (airport_id)
        REFERENCES airports(airport_id),

    CONSTRAINT fk_occ_tsb
        FOREIGN KEY (tsb_occurrence_no)
        REFERENCES tsb_reports(tsb_occurrence_no),

    CONSTRAINT chk_occ_fatalities
        CHECK (fatalities IS NULL OR fatalities >= 0),

    CONSTRAINT chk_occ_injuries
        CHECK (injuries IS NULL OR injuries >= 0)
);

--  OCCURRENCE CATEGORIES

CREATE TABLE IF NOT EXISTS occurrence_categories (
    cadorsnumber VARCHAR(50) NOT NULL,
    category VARCHAR(255) NOT NULL,

    PRIMARY KEY (cadorsnumber, category),

    CONSTRAINT fk_category_occurrence
        FOREIGN KEY (cadorsnumber)
        REFERENCES occurrences(cadorsnumber)
);


-- AIRCRAFT


CREATE TABLE IF NOT EXISTS aircraft (
    cadorsnumber VARCHAR(50) NOT NULL,
    aircraftnumber INT NOT NULL,

    aircraft_make VARCHAR(150),
    aircraft_model VARCHAR(150),
    aircraft_category VARCHAR(150),

    operator_name TEXT,

    PRIMARY KEY (cadorsnumber, aircraftnumber),

    CONSTRAINT fk_aircraft_occurrence
        FOREIGN KEY (cadorsnumber)
        REFERENCES occurrences(cadorsnumber)
);


-- ============================================
-- 6. DAILY WEATHER
-- ============================================

CREATE TABLE IF NOT EXISTS weather_daily (
    weather_id BIGINT AUTO_INCREMENT PRIMARY KEY,

    airport_id VARCHAR(10) NOT NULL,
    weather_date DATE NOT NULL,

    weather_code INT,

    temperature_max_c DECIMAL(8,2),
    temperature_min_c DECIMAL(8,2),

    precipitation_mm DECIMAL(10,2),
    rain_mm DECIMAL(10,2),
    snowfall_cm DECIMAL(10,2),

    wind_speed_max_kmh DECIMAL(10,2),
    wind_gusts_max_kmh DECIMAL(10,2),

    UNIQUE KEY uq_weather_airport_date
        (airport_id, weather_date),

    CONSTRAINT fk_weather_airport
        FOREIGN KEY (airport_id)
        REFERENCES airports(airport_id)
);


-- ============================================
-- 7. TSB KEYWORD TAGS
-- ============================================

CREATE TABLE IF NOT EXISTS tsb_keyword_tags (
    tsb_occurrence_no VARCHAR(50) NOT NULL,
    theme VARCHAR(100) NOT NULL,

    PRIMARY KEY (tsb_occurrence_no, theme),

    CONSTRAINT fk_keyword_tsb
        FOREIGN KEY (tsb_occurrence_no)
        REFERENCES tsb_reports(tsb_occurrence_no)
);

--  INDEXES FOR ANALYSIS


CREATE INDEX idx_occ_date
ON occurrences(occurrence_date);

CREATE INDEX idx_occ_airport_date
ON occurrences(airport_id, occurrence_date);

CREATE INDEX idx_aircraft_category
ON aircraft(aircraft_category);


SHOW TABLES;
