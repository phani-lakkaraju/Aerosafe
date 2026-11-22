USE aerosafe_db;

-- VIEW 1: ANNUAL OCCURRENCE TRENDS

CREATE OR REPLACE VIEW vw_dashboard_annual AS
SELECT
    YEAR(occurrence_date) AS occurrence_year,
    COUNT(*) AS total_occurrences,
    SUM(COALESCE(fatalities, 0)) AS recorded_fatalities,
    SUM(COALESCE(injuries, 0)) AS recorded_injuries,
    COUNT(tsb_occurrence_no) AS matched_tsb_occurrences
FROM occurrences
GROUP BY YEAR(occurrence_date);


-- VIEW 2: MONTHLY OCCURRENCE TRENDS

CREATE OR REPLACE VIEW vw_dashboard_monthly AS
SELECT
    YEAR(occurrence_date) AS occurrence_year,
    MONTH(occurrence_date) AS occurrence_month,
    DATE_FORMAT(occurrence_date, '%Y-%m')
        AS year_month_label,
    MIN(
        DATE_SUB(
            occurrence_date,
            INTERVAL DAYOFMONTH(occurrence_date) - 1 DAY
        )
    ) AS month_start_date,
    COUNT(*) AS total_occurrences
FROM occurrences
GROUP BY
    YEAR(occurrence_date),
    MONTH(occurrence_date),
    DATE_FORMAT(occurrence_date, '%Y-%m');


-- VIEW 3: PROVINCIAL OCCURRENCE DISTRIBUTION

CREATE OR REPLACE VIEW vw_dashboard_provinces AS
SELECT
    YEAR(occurrence_date) AS occurrence_year,

    COALESCE(
        NULLIF(TRIM(province), ''),
        'Unknown'
    ) AS province,

    COUNT(*) AS total_occurrences,
    COUNT(tsb_occurrence_no) AS matched_tsb_occurrences
FROM occurrences
GROUP BY
    YEAR(occurrence_date),
    COALESCE(
        NULLIF(TRIM(province), ''),
        'Unknown'
    );


-- VIEW 4: AIRPORT OCCURRENCE DISTRIBUTION

CREATE OR REPLACE VIEW vw_dashboard_airports AS
SELECT
    o.airport_id,

    COALESCE(
        NULLIF(a.airport_name, ''),
        'Unknown airport'
    ) AS airport_name,

    a.province,
    a.latitude,
    a.longitude,

    YEAR(o.occurrence_date) AS occurrence_year,

    COUNT(*) AS total_occurrences
FROM occurrences o
INNER JOIN airports a
    ON o.airport_id = a.airport_id
GROUP BY
    o.airport_id,
    a.airport_name,
    a.province,
    a.latitude,
    a.longitude,
    YEAR(o.occurrence_date);


-- VIEW 5: OCCURRENCE CATEGORIES
-- One occurrence may belong to multiple categories.

CREATE OR REPLACE VIEW vw_dashboard_categories AS
SELECT
    YEAR(o.occurrence_date) AS occurrence_year,
    c.category,

    COUNT(DISTINCT o.cadorsnumber)
        AS total_occurrences

FROM occurrence_categories c
INNER JOIN occurrences o
    ON c.cadorsnumber = o.cadorsnumber
GROUP BY
    YEAR(o.occurrence_date),
    c.category;


-- VIEW 6: AIRCRAFT CATEGORIES
-- DISTINCT prevents repeated counting of an
-- occurrence involving multiple aircraft of a type.

CREATE OR REPLACE VIEW vw_dashboard_aircraft AS
SELECT
    YEAR(o.occurrence_date) AS occurrence_year,

    COALESCE(
        NULLIF(TRIM(a.aircraft_category), ''),
        'Unknown'
    ) AS aircraft_category,

    COUNT(DISTINCT o.cadorsnumber)
        AS total_occurrences

FROM aircraft a
INNER JOIN occurrences o
    ON a.cadorsnumber = o.cadorsnumber
GROUP BY
    YEAR(o.occurrence_date),
    COALESCE(
        NULLIF(TRIM(a.aircraft_category), ''),
        'Unknown'
    );


-- DASHBOARD 2: WEATHER & AVIATION OCCURRENCES

-- VIEW 7: WEATHER DAILY
-- Reuse the validated 13-airport weather analysis view.

CREATE OR REPLACE VIEW vw_dashboard_weather_daily AS
SELECT
    airport_id,
    airport_name,
    province,
    weather_date,
    occurrence_year,
    occurrence_month,

    temperature_max_c,
    temperature_min_c,
    precipitation_mm,
    rain_mm,
    snowfall_cm,
    wind_speed_max_kmh,
    wind_gusts_max_kmh,
    weather_code,

    occurrence_count,
    occurrence_day_flag,

    CASE
        WHEN temperature_max_c IS NULL THEN 'Unknown'
        WHEN temperature_max_c < 0 THEN 'Below 0 C'
        WHEN temperature_max_c < 10 THEN '0 to below 10 C'
        WHEN temperature_max_c < 20 THEN '10 to below 20 C'
        WHEN temperature_max_c < 30 THEN '20 to below 30 C'
        ELSE '30 C and above'
    END AS temperature_group,

    CASE
        WHEN rain_mm IS NULL THEN 'Unknown'
        WHEN rain_mm = 0 THEN 'No rain'
        WHEN rain_mm < 5 THEN 'Light rain'
        WHEN rain_mm < 20 THEN 'Moderate rain'
        ELSE 'Heavy rain'
    END AS rainfall_group,

    CASE
        WHEN snowfall_cm IS NULL THEN 'Unknown'
        WHEN snowfall_cm = 0 THEN 'No snowfall'
        WHEN snowfall_cm < 5 THEN 'Light snowfall'
        WHEN snowfall_cm < 15 THEN 'Moderate snowfall'
        ELSE 'Heavy snowfall'
    END AS snowfall_group,

    CASE
        WHEN wind_speed_max_kmh IS NULL THEN 'Unknown'
        WHEN wind_speed_max_kmh >= 40 THEN 'Strong wind'
        ELSE 'Below 40 km/h'
    END AS wind_condition

FROM vw_weather_analysis;


-- VIEW 8: AIRPORT WEATHER SUMMARY BY YEAR

CREATE OR REPLACE VIEW vw_dashboard_weather_airports AS
SELECT
    airport_id,
    MAX(airport_name) AS airport_name,
    MAX(province) AS province,
    occurrence_year,

    COUNT(*) AS airport_days,
    SUM(occurrence_count) AS total_occurrences,
    SUM(occurrence_day_flag = 0) AS zero_occurrence_days,

    ROUND(
        AVG(occurrence_count), 3
    ) AS avg_occurrences_per_airport_day,

    ROUND(AVG(temperature_max_c), 2)
        AS avg_max_temperature_c,

    ROUND(AVG(rain_mm), 2)
        AS avg_daily_rain_mm,

    ROUND(AVG(snowfall_cm), 2)
        AS avg_daily_snowfall_cm,

    ROUND(AVG(wind_speed_max_kmh), 2)
        AS avg_max_wind_kmh

FROM vw_weather_analysis
GROUP BY airport_id, occurrence_year;



-- DASHBOARD 3: TSB SAFETY INTELLIGENCE


-- VIEW 9: TSB MATCH STATUS BY CADORS YEAR

CREATE OR REPLACE VIEW vw_dashboard_tsb_coverage AS
SELECT
    YEAR(occurrence_date) AS occurrence_year,

    CASE
        WHEN tsb_occurrence_no IS NOT NULL
            THEN 'Matched to TSB'
        WHEN tsb_number_raw IS NOT NULL
            THEN 'TSB number not matched'
        ELSE 'No TSB number'
    END AS tsb_link_status,

    COUNT(*) AS total_occurrences

FROM occurrences
GROUP BY
    YEAR(occurrence_date),
    CASE
        WHEN tsb_occurrence_no IS NOT NULL
            THEN 'Matched to TSB'
        WHEN tsb_number_raw IS NOT NULL
            THEN 'TSB number not matched'
        ELSE 'No TSB number'
    END;


-- VIEW 10: TSB KEYWORD THEMES BY REPORT YEAR
-- Counts distinct reports, not repeated CADORS links.

CREATE OR REPLACE VIEW vw_dashboard_tsb_themes AS
SELECT
    YEAR(t.occurrence_date) AS occurrence_year,
    k.theme,

    COUNT(DISTINCT t.tsb_occurrence_no)
        AS reports_with_theme

FROM tsb_keyword_tags k
INNER JOIN tsb_reports t
    ON k.tsb_occurrence_no = t.tsb_occurrence_no

WHERE t.occurrence_date >= '2018-01-01'
  AND t.occurrence_date < '2026-01-01'

GROUP BY
    YEAR(t.occurrence_date),
    k.theme;


-- VIEW 11: YEARLY TSB REPORT COVERAGE

CREATE OR REPLACE VIEW vw_dashboard_tsb_yearly AS
SELECT
    YEAR(t.occurrence_date) AS occurrence_year,

    COUNT(*) AS total_tsb_reports,

    SUM(
        CASE
            WHEN k.tsb_occurrence_no IS NOT NULL
                THEN 1
            ELSE 0
        END
    ) AS reports_with_keyword_themes

FROM tsb_reports t

LEFT JOIN (
    SELECT DISTINCT tsb_occurrence_no
    FROM tsb_keyword_tags
) k
    ON t.tsb_occurrence_no = k.tsb_occurrence_no

WHERE t.occurrence_date >= '2018-01-01'
  AND t.occurrence_date < '2026-01-01'

GROUP BY YEAR(t.occurrence_date);



-- FINAL VALIDATION


-- 1. Confirm the views have been created.

SHOW FULL TABLES
WHERE Table_type = 'VIEW';


-- 2. Confirm overall CADORS occurrence count.

SELECT SUM(total_occurrences) AS total_occurrences
FROM vw_dashboard_annual;


-- 3. Confirm weather coverage.

SELECT
    COUNT(*) AS airport_days,
    COUNT(DISTINCT airport_id) AS airports,
    SUM(occurrence_count) AS matched_occurrences
FROM vw_dashboard_weather_daily;


-- 4. Confirm TSB coverage.

SELECT SUM(total_occurrences) AS total_cadors_occurrences
FROM vw_dashboard_tsb_coverage;


-- 5. Confirm TSB keyword coverage.

SELECT
    SUM(total_tsb_reports) AS total_tsb_reports,
    SUM(reports_with_keyword_themes) AS tagged_tsb_reports
FROM vw_dashboard_tsb_yearly;


-- END OF POWER BI DASHBOARD VIEWS

