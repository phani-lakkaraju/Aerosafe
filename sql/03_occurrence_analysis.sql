USE aerosafe_db;

-- ANALYSIS 1: ANNUAL OCCURRENCE TRENDS
-- Research Question:
-- How many aviation occurrences were reported each year?

SELECT
    YEAR(occurrence_date) AS occurrence_year,
    COUNT(*) AS total_occurrences
FROM occurrences
GROUP BY YEAR(occurrence_date)
ORDER BY occurrence_year;



-- ANALYSIS 2: MONTHLY OCCURRENCE TRENDS
-- Research Question:
-- Which calendar months have the highest occurrence counts?

SELECT
    MONTH(occurrence_date) AS month_number,
    MONTHNAME(occurrence_date) AS month_name,
    COUNT(*) AS total_occurrences
FROM occurrences
GROUP BY
    MONTH(occurrence_date),
    MONTHNAME(occurrence_date)
ORDER BY total_occurrences DESC;



-- ANALYSIS 3: YEAR-MONTH OCCURRENCE TRENDS
-- Research Question:
-- How do occurrence counts change over time?


-- ANALYSIS 3: YEAR-MONTH OCCURRENCE TRENDS

SELECT
    YEAR(occurrence_date) AS occurrence_year,
    MONTH(occurrence_date) AS occurrence_month,
    DATE_FORMAT(occurrence_date, '%Y-%m') AS year_month_label,
    COUNT(*) AS total_occurrences
FROM occurrences
GROUP BY
    YEAR(occurrence_date),
    MONTH(occurrence_date),
    DATE_FORMAT(occurrence_date, '%Y-%m')
ORDER BY
    occurrence_year,
    occurrence_month;




-- ANALYSIS 4: OCCURRENCES BY PROVINCE
-- Research Question:
-- Which provinces have the highest reported occurrences?

SELECT
    COALESCE(
        NULLIF(TRIM(province), ''),
        'Unknown'
    ) AS province,
    COUNT(*) AS total_occurrences
FROM occurrences
GROUP BY
    COALESCE(
        NULLIF(TRIM(province), ''),
        'Unknown'
    )
ORDER BY total_occurrences DESC;


-- ANALYSIS 5: TOP 20 AIRPORTS
-- Research Question:
-- Which airports have the most recorded occurrences?

SELECT
    o.airport_id,
    COALESCE(
        a.airport_name, 'Unknown'
    ) AS airport_name,
    a.province,
    COUNT(*) AS total_occurrences
FROM occurrences o
INNER JOIN airports a
    ON o.airport_id = a.airport_id
GROUP BY
    o.airport_id,
    a.airport_name,
    a.province
ORDER BY total_occurrences DESC
LIMIT 20;



-- ANALYSIS 6: OCCURRENCES BY CATEGORY
-- Research Question:
-- Which aviation occurrence categories are most common?

SELECT
    c.category,
    COUNT(DISTINCT c.cadorsnumber)
        AS total_occurrences
FROM occurrence_categories c
GROUP BY c.category
ORDER BY total_occurrences DESC;


-- =====================================================
-- ANALYSIS 7: OCCURRENCES BY AIRCRAFT CATEGORY
-- =====================================================

-- Research Question:
-- Which aircraft categories appear most often?

SELECT
    COALESCE(
        NULLIF(TRIM(aircraft_category), ''),
        'Unknown'
    ) AS aircraft_category,
    COUNT(DISTINCT cadorsnumber)
        AS total_occurrences
FROM aircraft
GROUP BY
    COALESCE(
        NULLIF(TRIM(aircraft_category), ''),
        'Unknown'
    )
ORDER BY total_occurrences DESC;



-- ANALYSIS 8: OCCURRENCE CLASS DISTRIBUTION

SELECT
    COALESCE(
        NULLIF(TRIM(occurrence_class), ''),
        'Unknown'
    ) AS occurrence_class,
    COUNT(*) AS total_occurrences
FROM occurrences
GROUP BY
    COALESCE(
        NULLIF(TRIM(occurrence_class), ''),
        'Unknown'
    )
ORDER BY total_occurrences DESC;



-- ANALYSIS 9: ANNUAL FATALITIES AND INJURIES


SELECT
    YEAR(occurrence_date) AS occurrence_year,
    COUNT(*) AS total_occurrences,
    SUM(COALESCE(fatalities, 0))
        AS recorded_fatalities,
    SUM(COALESCE(injuries, 0))
        AS recorded_injuries
FROM occurrences
GROUP BY YEAR(occurrence_date)
ORDER BY occurrence_year;



-- ANALYSIS 10: ANNUAL TSB MATCHES

SELECT
    YEAR(occurrence_date) AS occurrence_year,
    COUNT(*) AS total_occurrences,
    COUNT(tsb_occurrence_no)
        AS matched_tsb_occurrences,
    ROUND(
        COUNT(tsb_occurrence_no) * 100.0
        / NULLIF(COUNT(*), 0),
        2
    ) AS tsb_match_percentage
FROM occurrences
GROUP BY YEAR(occurrence_date)
ORDER BY occurrence_year;



-- ANALYSIS 11: AIRPORT REFERENCE COVERAGE

SELECT
    CASE
        WHEN o.airport_id IS NULL
            THEN 'Missing airport code'
        WHEN a.airport_name IS NULL
            THEN 'Airport name unavailable'
        ELSE 'Airport identified'
    END AS airport_reference_status,
    COUNT(*) AS total_occurrences
FROM occurrences o
LEFT JOIN airports a
    ON o.airport_id = a.airport_id
GROUP BY
    CASE
        WHEN o.airport_id IS NULL
            THEN 'Missing airport code'
        WHEN a.airport_name IS NULL
            THEN 'Airport name unavailable'
        ELSE 'Airport identified'
    END
ORDER BY total_occurrences DESC;



-- ANALYSIS 12: ANNUAL OCCURRENCES BY PROVINCE

SELECT
    YEAR(occurrence_date) AS occurrence_year,
    COALESCE(
        NULLIF(TRIM(province), ''),
        'Unknown'
    ) AS province,
    COUNT(*) AS total_occurrences
FROM occurrences
GROUP BY
    YEAR(occurrence_date),
    COALESCE(
        NULLIF(TRIM(province), ''),
        'Unknown'
    )
ORDER BY
    occurrence_year,
    total_occurrences DESC;



