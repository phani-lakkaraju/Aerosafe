USE aerosafe_db;

-- Check all table record counts

SELECT 'airports' AS table_name, COUNT(*) AS records
FROM airports
UNION ALL
SELECT 'tsb_reports', COUNT(*) FROM tsb_reports
UNION ALL
SELECT 'occurrences', COUNT(*) FROM occurrences
UNION ALL
SELECT 'occurrence_categories', COUNT(*) FROM occurrence_categories
UNION ALL
SELECT 'aircraft', COUNT(*) FROM aircraft
UNION ALL
SELECT 'weather_daily', COUNT(*) FROM weather_daily
UNION ALL
SELECT 'tsb_keyword_tags', COUNT(*) FROM tsb_keyword_tags;


-- Check occurrence date range

SELECT
    MIN(occurrence_date) AS first_date,
    MAX(occurrence_date) AS last_date,
    COUNT(*) AS total_occurrences
FROM occurrences;


--  Check duplicate occurrence IDs

SELECT
    cadorsnumber,
    COUNT(*) AS duplicate_count
FROM occurrences
GROUP BY cadorsnumber
HAVING COUNT(*) > 1;


-- Check airport foreign-key integrity

SELECT COUNT(*) AS invalid_airport_references
FROM occurrences o
LEFT JOIN airports a
    ON o.airport_id = a.airport_id
WHERE o.airport_id IS NOT NULL
  AND a.airport_id IS NULL;


--  Check TSB foreign-key integrity

SELECT COUNT(*) AS invalid_tsb_references
FROM occurrences o
LEFT JOIN tsb_reports t
    ON o.tsb_occurrence_no = t.tsb_occurrence_no
WHERE o.tsb_occurrence_no IS NOT NULL
  AND t.tsb_occurrence_no IS NULL;


-- Check weather date range

SELECT
    MIN(weather_date) AS first_date,
    MAX(weather_date) AS last_date,
    COUNT(*) AS weather_records,
    COUNT(DISTINCT airport_id) AS weather_airports
FROM weather_daily;


--  Check missing data

SELECT
    COUNT(*) AS total_occurrences,
    SUM(airport_id IS NULL) AS missing_airport_id,
    SUM(occurrence_datetime_utc IS NULL) AS missing_datetime,
    SUM(tsb_occurrence_no IS NOT NULL) AS matched_tsb
FROM occurrences;


--  Check weather uniqueness

SELECT
    airport_id,
    weather_date,
    COUNT(*) AS duplicate_count
FROM weather_daily
GROUP BY airport_id, weather_date
HAVING COUNT(*) > 1;
