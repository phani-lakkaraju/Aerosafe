USE aerosafe_db;

-- CHECK MYSQL TIME ZONE SUPPORT


-- IMPORTANT: Both converted_date values must NOT be NULL.
-- Named time zones require MySQL time zone tables.

SELECT
    CONVERT_TZ(
        '2025-07-01 12:00:00',
        '+00:00',
        'America/Toronto'
    ) AS toronto_local_time,
    CONVERT_TZ(
        '2025-01-01 12:00:00',
        '+00:00',
        'America/Vancouver'
    ) AS vancouver_local_time;


--  AIRPORT TIME ZONE REFERENCE


DROP TEMPORARY TABLE IF EXISTS tmp_airport_timezones;

CREATE TEMPORARY TABLE tmp_airport_timezones (
    airport_id VARCHAR(10) PRIMARY KEY,
    timezone_name VARCHAR(100) NOT NULL
);

INSERT INTO tmp_airport_timezones
    (airport_id, timezone_name)
VALUES
    ('CYEG', 'America/Edmonton'),
    ('CYHZ', 'America/Halifax'),
    ('CYVR', 'America/Vancouver'),
    ('CYYC', 'America/Edmonton'),
    ('CYOW', 'America/Toronto'),
    ('CYUL', 'America/Toronto'),
    ('CYYZ', 'America/Toronto'),
    ('CYZF', 'America/Yellowknife');


-- CHECK ALL 13 WEATHER AIRPORTS


SELECT
    w.airport_id,
    MAX(a.airport_name) AS airport_name,
    MAX(a.province) AS province,
    MAX(t.timezone_name) AS timezone_name,
    COUNT(*) AS weather_days,
    CASE
        WHEN MAX(t.timezone_name) IS NULL
            THEN 'NEEDS TIMEZONE MAPPING'
        ELSE 'READY'
    END AS mapping_status
FROM weather_daily w
LEFT JOIN airports a
    ON w.airport_id = a.airport_id
LEFT JOIN tmp_airport_timezones t
    ON w.airport_id = t.airport_id
GROUP BY w.airport_id
ORDER BY w.airport_id;



-- AGGREGATE OCCURRENCES BY LOCAL DATE


DROP TEMPORARY TABLE IF EXISTS tmp_occ_local_daily;

CREATE TEMPORARY TABLE tmp_occ_local_daily AS
SELECT
    o.airport_id,
    DATE(
        CONVERT_TZ(
            o.occurrence_datetime_utc,
            '+00:00',
            t.timezone_name
        )
    ) AS local_date,
    COUNT(*) AS total_occurrences
FROM occurrences o
INNER JOIN tmp_airport_timezones t
    ON o.airport_id = t.airport_id
WHERE o.occurrence_datetime_utc IS NOT NULL
GROUP BY
    o.airport_id,
    DATE(
        CONVERT_TZ(
            o.occurrence_datetime_utc,
            '+00:00',
            t.timezone_name
        )
    );

-- Make local-date matching efficient.
CREATE INDEX idx_local_daily
ON tmp_occ_local_daily (airport_id, local_date);



--  BUILD AIRPORT-DAY ANALYSIS DATASET


DROP TEMPORARY TABLE IF EXISTS tmp_weather_analysis;

CREATE TEMPORARY TABLE tmp_weather_analysis AS
SELECT
    w.airport_id,
    a.airport_name,
    w.weather_date,

    YEAR(w.weather_date) AS weather_year,
    MONTH(w.weather_date) AS weather_month,

    w.temperature_max_c,
    w.temperature_min_c,
    w.precipitation_mm,
    w.rain_mm,
    w.snowfall_cm,
    w.wind_speed_max_kmh,
    w.wind_gusts_max_kmh,
    w.weather_code,

    COALESCE(
        o.total_occurrences, 0
    ) AS total_occurrences

FROM weather_daily w

INNER JOIN tmp_airport_timezones t
    ON w.airport_id = t.airport_id

LEFT JOIN airports a
    ON w.airport_id = a.airport_id

LEFT JOIN tmp_occ_local_daily o
    ON w.airport_id = o.airport_id
    AND w.weather_date = o.local_date;


-- ANALYSIS 1: WEATHER DATA COVERAGE

SELECT
    COUNT(*) AS airport_days,
    COUNT(DISTINCT airport_id) AS airports,
    SUM(total_occurrences) AS total_occurrences,
    SUM(total_occurrences = 0) AS zero_occurrence_days
FROM tmp_weather_analysis;


-- ANALYSIS 2: TEMPERATURE COMPARISON

SELECT
    CASE
        WHEN temperature_max_c IS NULL
            THEN 'Unknown'
        WHEN temperature_max_c < 0
            THEN 'Below 0 C'
        WHEN temperature_max_c < 10
            THEN '0 to below 10 C'
        WHEN temperature_max_c < 20
            THEN '10 to below 20 C'
        WHEN temperature_max_c < 30
            THEN '20 to below 30 C'
        ELSE '30 C and above'
    END AS temperature_group,

    COUNT(*) AS airport_days,

    SUM(total_occurrences) AS total_occurrences,

    ROUND(
        AVG(total_occurrences), 3
    ) AS avg_occurrences_per_airport_day,

    SUM(total_occurrences > 0)
        AS days_with_occurrences

FROM tmp_weather_analysis

GROUP BY temperature_group
ORDER BY
    MIN(temperature_max_c);


-- ANALYSIS 3: PRECIPITATION COMPARISON


SELECT
    CASE
        WHEN precipitation_mm IS NULL
            THEN 'Unknown'
        WHEN precipitation_mm = 0
            THEN 'No precipitation'
        WHEN precipitation_mm < 5
            THEN 'Light: below 5 mm'
        WHEN precipitation_mm < 20
            THEN 'Moderate: 5 to below 20 mm'
        ELSE 'Heavy: 20 mm or more'
    END AS precipitation_group,

    COUNT(*) AS airport_days,

    SUM(total_occurrences) AS total_occurrences,

    ROUND(
        AVG(total_occurrences), 3
    ) AS avg_occurrences_per_airport_day

FROM tmp_weather_analysis

GROUP BY precipitation_group
ORDER BY
    MIN(precipitation_mm);



-- ANALYSIS 4: SNOWFALL COMPARISON


SELECT
    CASE
        WHEN snowfall_cm IS NULL
            THEN 'Unknown'
        WHEN snowfall_cm = 0
            THEN 'No snowfall'
        WHEN snowfall_cm < 5
            THEN 'Light: below 5 cm'
        WHEN snowfall_cm < 15
            THEN 'Moderate: 5 to below 15 cm'
        ELSE 'Heavy: 15 cm or more'
    END AS snowfall_group,

    COUNT(*) AS airport_days,

    SUM(total_occurrences) AS total_occurrences,

    ROUND(
        AVG(total_occurrences), 3
    ) AS avg_occurrences_per_airport_day

FROM tmp_weather_analysis

GROUP BY snowfall_group
ORDER BY
    MIN(snowfall_cm);


-- ANALYSIS 5: WIND SPEED COMPARISON


SELECT
    CASE
        WHEN wind_speed_max_kmh IS NULL
            THEN 'Unknown'
        WHEN wind_speed_max_kmh < 20
            THEN 'Below 20 km/h'
        WHEN wind_speed_max_kmh < 40
            THEN '20 to below 40 km/h'
        WHEN wind_speed_max_kmh < 60
            THEN '40 to below 60 km/h'
        ELSE '60 km/h and above'
    END AS wind_group,

    COUNT(*) AS airport_days,

    SUM(total_occurrences) AS total_occurrences,

    ROUND(
        AVG(total_occurrences), 3
    ) AS avg_occurrences_per_airport_day

FROM tmp_weather_analysis

GROUP BY wind_group
ORDER BY
    MIN(wind_speed_max_kmh);


-- ANALYSIS 6: MONTHLY WEATHER RELATIONSHIP

SELECT
    weather_year,
    weather_month,

    COUNT(*) AS airport_days,

    SUM(total_occurrences) AS total_occurrences,

    ROUND(
        AVG(temperature_max_c), 2
    ) AS avg_max_temperature_c,

    ROUND(
        AVG(precipitation_mm), 2
    ) AS avg_precipitation_mm,

    ROUND(
        AVG(wind_speed_max_kmh), 2
    ) AS avg_max_wind_kmh,

    ROUND(
        AVG(total_occurrences), 3
    ) AS avg_daily_occurrences

FROM tmp_weather_analysis

GROUP BY weather_year, weather_month

ORDER BY weather_year, weather_month;



-- ANALYSIS 7: AIRPORT WEATHER COMPARISON

SELECT
    airport_id,
    MAX(airport_name) AS airport_name,

    COUNT(*) AS weather_days,

    SUM(total_occurrences) AS total_occurrences,

    ROUND(
        AVG(total_occurrences), 3
    ) AS avg_occurrences_per_airport_day,

    SUM(total_occurrences = 0)
        AS zero_occurrence_days

FROM tmp_weather_analysis

GROUP BY airport_id
ORDER BY total_occurrences DESC;



-- ANALYSIS 8: OCCURRENCE COVERAGE AUDIT

SELECT
    COUNT(*) AS occurrences_at_mapped_airports,

    SUM(
        o.occurrence_datetime_utc IS NULL
    ) AS missing_utc_timestamps,

    SUM(
        o.occurrence_datetime_utc IS NOT NULL
        AND w.weather_id IS NOT NULL
    ) AS matched_to_weather_days,

    SUM(
        o.occurrence_datetime_utc IS NOT NULL
        AND w.weather_id IS NULL
    ) AS unmatched_weather_dates

FROM occurrences o

INNER JOIN tmp_airport_timezones t
    ON o.airport_id = t.airport_id

LEFT JOIN weather_daily w
    ON w.airport_id = o.airport_id
    AND w.weather_date = DATE(
        CONVERT_TZ(
            o.occurrence_datetime_utc,
            '+00:00',
            t.timezone_name
        )
    );


-- END OF WEATHER ANALYSIS

