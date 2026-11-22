
USE aerosafe_db;

CREATE OR REPLACE VIEW vw_weather_analysis AS
SELECT
    w.airport_id,
    a.airport_name,
    a.province,
    w.weather_date,
    YEAR(w.weather_date) AS occurrence_year,
    MONTH(w.weather_date) AS occurrence_month,
    w.temperature_max_c,
    w.temperature_min_c,
    w.precipitation_mm,
    w.rain_mm,
    w.snowfall_cm,
    w.wind_speed_max_kmh,
    w.wind_gusts_max_kmh,
    w.weather_code,
    d.occurrence_count,
    CASE
        WHEN d.occurrence_count > 0 THEN 1
        ELSE 0
    END AS occurrence_day_flag
FROM weather_daily w
INNER JOIN airport_daily_counts d
    ON w.airport_id = d.airport_id
    AND w.weather_date = d.weather_date
LEFT JOIN airports a
    ON w.airport_id = a.airport_id;
