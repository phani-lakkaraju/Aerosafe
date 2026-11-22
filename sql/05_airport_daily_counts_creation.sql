
USE aerosafe_db;

CREATE TABLE IF NOT EXISTS airport_daily_counts (
    airport_id VARCHAR(10) NOT NULL,
    weather_date DATE NOT NULL,
    occurrence_count INT NOT NULL,

    PRIMARY KEY (airport_id, weather_date),

    CONSTRAINT fk_daily_counts_airport
        FOREIGN KEY (airport_id)
        REFERENCES airports(airport_id),

    CONSTRAINT chk_daily_occurrence_count
        CHECK (occurrence_count >= 0)
);

SHOW TABLES;
