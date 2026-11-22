USE aerosafe_db;

SELECT
    COUNT(*) AS total_airport_days,
    COUNT(DISTINCT airport_id) AS airports,
    SUM(occurrence_count) AS total_occurrences,
    SUM(occurrence_day_flag = 0) AS zero_occurrence_days,
    SUM(occurrence_day_flag = 1) AS days_with_occurrences,
    ROUND(AVG(occurrence_count), 3)
        AS avg_occurrences_per_airport_day
FROM vw_weather_analysis;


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
    SUM(occurrence_count) AS total_occurrences,

    ROUND(
        AVG(occurrence_count), 3
    ) AS avg_occurrences_per_airport_day,

    ROUND(
        AVG(occurrence_day_flag) * 100, 2
    ) AS pct_days_with_occurrences

FROM vw_weather_analysis

GROUP BY temperature_group

ORDER BY
    CASE temperature_group
        WHEN 'Below 0 C' THEN 1
        WHEN '0 to below 10 C' THEN 2
        WHEN '10 to below 20 C' THEN 3
        WHEN '20 to below 30 C' THEN 4
        WHEN '30 C and above' THEN 5
        ELSE 6
    END;


SELECT
    CASE
        WHEN rain_mm IS NULL
            THEN 'Unknown'
        WHEN rain_mm = 0
            THEN 'No rain'
        WHEN rain_mm < 5
            THEN 'Light rain: below 5 mm'
        WHEN rain_mm < 20
            THEN 'Moderate rain: 5 to below 20 mm'
        ELSE 'Heavy rain: 20 mm and above'
    END AS rainfall_group,

    COUNT(*) AS airport_days,
    SUM(occurrence_count) AS total_occurrences,

    ROUND(
        AVG(occurrence_count), 3
    ) AS avg_occurrences_per_airport_day,

    ROUND(
        AVG(occurrence_day_flag) * 100, 2
    ) AS pct_days_with_occurrences

FROM vw_weather_analysis

GROUP BY rainfall_group

ORDER BY
    CASE rainfall_group
        WHEN 'No rain' THEN 1
        WHEN 'Light rain: below 5 mm' THEN 2
        WHEN 'Moderate rain: 5 to below 20 mm' THEN 3
        WHEN 'Heavy rain: 20 mm and above' THEN 4
        ELSE 5
    END;



SELECT
    CASE
        WHEN snowfall_cm IS NULL
            THEN 'Unknown'
        WHEN snowfall_cm = 0
            THEN 'No snowfall'
        WHEN snowfall_cm < 5
            THEN 'Light snow: below 5 cm'
        WHEN snowfall_cm < 15
            THEN 'Moderate snow: 5 to below 15 cm'
        ELSE 'Heavy snow: 15 cm and above'
    END AS snowfall_group,

    COUNT(*) AS airport_days,
    SUM(occurrence_count) AS total_occurrences,

    ROUND(
        AVG(occurrence_count), 3
    ) AS avg_occurrences_per_airport_day,

    ROUND(
        AVG(occurrence_day_flag) * 100, 2
    ) AS pct_days_with_occurrences

FROM vw_weather_analysis

GROUP BY snowfall_group

ORDER BY
    CASE snowfall_group
        WHEN 'No snowfall' THEN 1
        WHEN 'Light snow: below 5 cm' THEN 2
        WHEN 'Moderate snow: 5 to below 15 cm' THEN 3
        WHEN 'Heavy snow: 15 cm and above' THEN 4
        ELSE 5
    END;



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
    SUM(occurrence_count) AS total_occurrences,

    ROUND(
        AVG(occurrence_count), 3
    ) AS avg_occurrences_per_airport_day,

    ROUND(
        AVG(occurrence_day_flag) * 100, 2
    ) AS pct_days_with_occurrences

FROM vw_weather_analysis

GROUP BY wind_group

ORDER BY
    CASE wind_group
        WHEN 'Below 20 km/h' THEN 1
        WHEN '20 to below 40 km/h' THEN 2
        WHEN '40 to below 60 km/h' THEN 3
        WHEN '60 km/h and above' THEN 4
        ELSE 5
    END;



SELECT
    CASE
        WHEN wind_speed_max_kmh IS NULL
            THEN 'Unknown'
        WHEN wind_speed_max_kmh >= 40
            THEN 'Strong wind'
        ELSE 'Below strong wind threshold'
    END AS wind_condition,

    COUNT(*) AS airport_days,
    SUM(occurrence_count) AS total_occurrences,

    ROUND(
        AVG(occurrence_count), 3
    ) AS avg_occurrences_per_airport_day,

    ROUND(
        AVG(occurrence_day_flag) * 100, 2
    ) AS pct_days_with_occurrences

FROM vw_weather_analysis

GROUP BY wind_condition
ORDER BY wind_condition;




SELECT
    occurrence_year,
    COUNT(*) AS airport_days,
    SUM(occurrence_count) AS total_occurrences,

    ROUND(
        AVG(occurrence_count), 3
    ) AS avg_occurrences_per_airport_day,

    ROUND(
        AVG(temperature_max_c), 2
    ) AS avg_max_temperature_c,

    ROUND(
        AVG(precipitation_mm), 2
    ) AS avg_daily_precipitation_mm,

    ROUND(
        AVG(wind_speed_max_kmh), 2
    ) AS avg_daily_max_wind_kmh

FROM vw_weather_analysis

GROUP BY occurrence_year
ORDER BY occurrence_year;



SELECT
    occurrence_month,

    MONTHNAME(
        STR_TO_DATE(
            CONCAT('2025-', occurrence_month, '-01'),
            '%Y-%m-%d'
        )
    ) AS month_name,

    COUNT(*) AS airport_days,
    SUM(occurrence_count) AS total_occurrences,

    ROUND(
        AVG(occurrence_count), 3
    ) AS avg_occurrences_per_airport_day,

    ROUND(
        AVG(temperature_max_c), 2
    ) AS avg_temperature_c

FROM vw_weather_analysis

GROUP BY occurrence_month
ORDER BY occurrence_month;



SELECT
    airport_id,
    MAX(airport_name) AS airport_name,
    MAX(province) AS province,

    COUNT(*) AS airport_days,
    SUM(occurrence_count) AS total_occurrences,

    SUM(occurrence_count = 0)
        AS zero_occurrence_days,

    ROUND(
        AVG(occurrence_count), 3
    ) AS avg_occurrences_per_airport_day,

    ROUND(
        AVG(temperature_max_c), 2
    ) AS avg_max_temperature_c,

    ROUND(
        AVG(wind_speed_max_kmh), 2
    ) AS avg_wind_speed_kmh

FROM vw_weather_analysis

GROUP BY airport_id
ORDER BY total_occurrences DESC;



SELECT
    CASE
        WHEN rain_mm IS NULL OR snowfall_cm IS NULL
             OR wind_speed_max_kmh IS NULL
            THEN 'Unknown'
        WHEN wind_speed_max_kmh >= 40
             AND (rain_mm >= 0.1 OR snowfall_cm > 0)
            THEN 'Strong wind and precipitation'
        WHEN wind_speed_max_kmh >= 40
            THEN 'Strong wind only'
        WHEN rain_mm >= 0.1 AND snowfall_cm > 0
            THEN 'Rain and snow'
        WHEN rain_mm >= 0.1
            THEN 'Rain only'
        WHEN snowfall_cm > 0
            THEN 'Snow only'
        ELSE 'None of selected conditions'
    END AS weather_category,

    COUNT(*) AS airport_days,
    SUM(occurrence_count) AS total_occurrences,

    ROUND(
        AVG(occurrence_count), 3
    ) AS avg_occurrences_per_airport_day

FROM vw_weather_analysis

GROUP BY weather_category
ORDER BY total_occurrences DESC;



SELECT
    occurrence_year,
    occurrence_month,

    DATE_FORMAT(
        weather_date, '%Y-%m'
    ) AS year_month_label,

    COUNT(*) AS airport_days,

    SUM(occurrence_count) AS total_occurrences,

    ROUND(
        AVG(temperature_max_c), 2
    ) AS avg_temperature_c,

    ROUND(
        AVG(rain_mm), 2
    ) AS avg_rainfall_mm,

    ROUND(
        AVG(snowfall_cm), 2
    ) AS avg_snowfall_cm,

    ROUND(
        AVG(wind_speed_max_kmh), 2
    ) AS avg_wind_kmh

FROM vw_weather_analysis

GROUP BY
    occurrence_year,
    occurrence_month,
    DATE_FORMAT(weather_date, '%Y-%m')

ORDER BY
    occurrence_year,
    occurrence_month;



SELECT
    COUNT(*) AS total_airport_days,
    COUNT(DISTINCT airport_id) AS total_airports,
    SUM(occurrence_count) AS total_occurrences,
    SUM(occurrence_count = 0) AS zero_occurrence_days,
    MIN(weather_date) AS first_date,
    MAX(weather_date) AS last_date
FROM vw_weather_analysis;


