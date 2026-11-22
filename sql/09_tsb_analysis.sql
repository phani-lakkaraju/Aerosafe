USE aerosafe_db;

SELECT
    (SELECT COUNT(*)
     FROM tsb_reports) AS total_tsb_reports,

    (SELECT COUNT(*)
     FROM occurrences) AS total_cadors_occurrences,

    (SELECT COUNT(*)
     FROM occurrences
     WHERE tsb_occurrence_no IS NOT NULL)
        AS matched_cadors_occurrences,

    (SELECT COUNT(DISTINCT tsb_occurrence_no)
     FROM occurrences
     WHERE tsb_occurrence_no IS NOT NULL)
        AS distinct_linked_tsb_reports,

    (SELECT COUNT(DISTINCT tsb_occurrence_no)
     FROM tsb_keyword_tags)
        AS reports_with_keyword_tags,

    (SELECT COUNT(*)
     FROM tsb_keyword_tags)
        AS total_keyword_assignments;


SELECT
    CASE
        WHEN tsb_occurrence_no IS NOT NULL
            THEN 'Matched to TSB'
        WHEN tsb_number_raw IS NOT NULL
            THEN 'TSB number not matched'
        ELSE 'No TSB number'
    END AS tsb_link_status,

    COUNT(*) AS total_occurrences,

    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM occurrences),
        2
    ) AS percentage

FROM occurrences

GROUP BY tsb_link_status
ORDER BY total_occurrences DESC;



SELECT
    YEAR(occurrence_date) AS occurrence_year,

    COUNT(*) AS total_tsb_reports,

    COUNT(summary_text)
        AS reports_with_summary

FROM tsb_reports

WHERE occurrence_date >= '2018-01-01'
  AND occurrence_date < '2026-01-01'

GROUP BY YEAR(occurrence_date)
ORDER BY occurrence_year;


SELECT
    YEAR(occurrence_date) AS occurrence_year,

    COUNT(*) AS total_cadors_occurrences,

    COUNT(tsb_occurrence_no)
        AS matched_tsb_occurrences,

    ROUND(
        COUNT(tsb_occurrence_no) * 100.0
        / NULLIF(COUNT(*), 0),
        2
    ) AS match_percentage

FROM occurrences

GROUP BY YEAR(occurrence_date)
ORDER BY occurrence_year;



SELECT
    theme,

    COUNT(DISTINCT tsb_occurrence_no)
        AS reports_with_theme,

    ROUND(
        COUNT(DISTINCT tsb_occurrence_no) * 100.0
        / NULLIF(
            (SELECT COUNT(*) FROM tsb_reports),
            0
        ),
        2
    ) AS percentage_of_all_reports

FROM tsb_keyword_tags

GROUP BY theme
ORDER BY reports_with_theme DESC;


SELECT
    CASE
        WHEN k.tsb_occurrence_no IS NULL
            THEN 'No keyword theme identified'
        ELSE 'At least one keyword theme'
    END AS keyword_status,

    COUNT(DISTINCT t.tsb_occurrence_no)
        AS total_reports

FROM tsb_reports t

LEFT JOIN (
    SELECT DISTINCT tsb_occurrence_no
    FROM tsb_keyword_tags
) k
    ON t.tsb_occurrence_no = k.tsb_occurrence_no

GROUP BY keyword_status
ORDER BY total_reports DESC;



SELECT
    tag_count.number_of_themes,
    COUNT(*) AS total_reports

FROM (
    SELECT
        t.tsb_occurrence_no,
        COUNT(DISTINCT k.theme)
            AS number_of_themes

    FROM tsb_reports t

    LEFT JOIN tsb_keyword_tags k
        ON t.tsb_occurrence_no = k.tsb_occurrence_no

    GROUP BY t.tsb_occurrence_no
) AS tag_count

GROUP BY tag_count.number_of_themes
ORDER BY tag_count.number_of_themes;



SELECT
    YEAR(t.occurrence_date) AS occurrence_year,
    k.theme,

    COUNT(DISTINCT t.tsb_occurrence_no)
        AS reports_with_theme

FROM tsb_reports t

INNER JOIN tsb_keyword_tags k
    ON t.tsb_occurrence_no = k.tsb_occurrence_no

WHERE t.occurrence_date >= '2018-01-01'
  AND t.occurrence_date < '2026-01-01'

GROUP BY
    YEAR(t.occurrence_date),
    k.theme

ORDER BY
    occurrence_year,
    reports_with_theme DESC;



SELECT
    COALESCE(
        NULLIF(TRIM(province), ''),
        'Unknown'
    ) AS province,

    COUNT(*) AS total_occurrences,

    COUNT(tsb_occurrence_no)
        AS matched_tsb_occurrences,

    ROUND(
        COUNT(tsb_occurrence_no) * 100.0
        / NULLIF(COUNT(*), 0),
        2
    ) AS match_percentage

FROM occurrences

GROUP BY
    COALESCE(
        NULLIF(TRIM(province), ''),
        'Unknown'
    )

ORDER BY matched_tsb_occurrences DESC;


SELECT
    k.theme,

    COUNT(DISTINCT o.cadorsnumber)
        AS linked_cadors_occurrences,

    COUNT(DISTINCT k.tsb_occurrence_no)
        AS linked_tsb_reports

FROM tsb_keyword_tags k

INNER JOIN occurrences o
    ON k.tsb_occurrence_no = o.tsb_occurrence_no

GROUP BY k.theme

ORDER BY linked_cadors_occurrences DESC;



SELECT
    o.tsb_occurrence_no,

    COUNT(DISTINCT o.cadorsnumber)
        AS linked_cadors_occurrences

FROM occurrences o

WHERE o.tsb_occurrence_no IS NOT NULL

GROUP BY o.tsb_occurrence_no

HAVING COUNT(DISTINCT o.cadorsnumber) > 1

ORDER BY linked_cadors_occurrences DESC
LIMIT 20;



SELECT
    COUNT(*) AS total_reports,

    SUM(occurrence_date IS NULL)
        AS missing_occurrence_date,

    SUM(
        summary_text IS NULL
        OR TRIM(summary_text) = ''
    ) AS missing_summary,

    SUM(
        occurrence_date IS NOT NULL
        AND summary_text IS NOT NULL
        AND TRIM(summary_text) <> ''
    ) AS reports_with_date_and_summary

FROM tsb_reports;



SELECT
    (
        SELECT COUNT(*)
        FROM occurrences o
        LEFT JOIN tsb_reports t
            ON o.tsb_occurrence_no =
               t.tsb_occurrence_no
        WHERE o.tsb_occurrence_no IS NOT NULL
          AND t.tsb_occurrence_no IS NULL
    ) AS invalid_cadors_tsb_links,

    (
        SELECT COUNT(*)
        FROM tsb_keyword_tags k
        LEFT JOIN tsb_reports t
            ON k.tsb_occurrence_no =
               t.tsb_occurrence_no
        WHERE t.tsb_occurrence_no IS NULL
    ) AS invalid_keyword_references;



