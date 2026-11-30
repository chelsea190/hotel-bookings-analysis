CREATE TABLE IF NOT EXISTS ops.test_results (
    run_at       TIMESTAMP DEFAULT NOW(),
    test_id      INT,
    test_name    TEXT,
    severity     TEXT,
    failing_rows BIGINT,
    status       TEXT
);

DROP VIEW IF EXISTS ops.v_data_tests;
CREATE VIEW ops.v_data_tests AS
WITH t AS (
    SELECT 1 AS test_id, 'Every staging booking reached the fact table' AS test_name, 'error' AS severity,
           (SELECT COUNT(*) FROM staging.stg_bookings)
         - (SELECT COUNT(*) FROM mart.fact_bookings)                      AS failing_rows
    UNION ALL
    SELECT 2, 'booking_id is unique', 'error',
           (SELECT COUNT(*) - COUNT(DISTINCT booking_id) FROM mart.fact_bookings)
    UNION ALL
    SELECT 3, 'No blank keys in the fact table', 'error',
           (SELECT COUNT(*) FROM mart.fact_bookings
            WHERE hotel_key IS NULL OR arrival_date_key IS NULL OR channel_key IS NULL
               OR booking_type_key IS NULL OR country_code IS NULL OR meal_code IS NULL)
    UNION ALL
    SELECT 4, 'Every country code exists in dim_country', 'error',
           (SELECT COUNT(*) FROM mart.fact_bookings f
            WHERE NOT EXISTS (SELECT 1 FROM mart.dim_country c WHERE c.country_code = f.country_code))
    UNION ALL
    SELECT 5, 'Every meal code exists in dim_meal', 'error',
           (SELECT COUNT(*) FROM mart.fact_bookings f
            WHERE NOT EXISTS (SELECT 1 FROM mart.dim_meal m WHERE m.meal_code = f.meal_code))
    UNION ALL
    SELECT 6, 'Every arrival date exists in dim_date', 'error',
           (SELECT COUNT(*) FROM mart.fact_bookings f
            WHERE NOT EXISTS (SELECT 1 FROM mart.dim_date d WHERE d.date_key = f.arrival_date_key))
    UNION ALL
    SELECT 7, 'Country codes are unique in dim_country', 'error',
           (SELECT COUNT(*) - COUNT(DISTINCT country_code) FROM mart.dim_country)
    UNION ALL
    SELECT 8, 'Revenue is the same in staging and fact', 'error',
           (SELECT CASE WHEN (SELECT SUM(room_revenue) FROM staging.stg_bookings)
                           = (SELECT SUM(room_revenue) FROM mart.fact_bookings)
                        THEN 0 ELSE 1 END)
    UNION ALL
    SELECT 9, 'Negative ADR (kept, flagged)', 'warn',
           (SELECT COUNT(*) FROM mart.fact_bookings WHERE adr_status = 'Negative')
    UNION ALL
    SELECT 10, 'ADR over 1,000 (kept, flagged)', 'warn',
           (SELECT COUNT(*) FROM mart.fact_bookings WHERE adr_status = 'Outlier')
    UNION ALL
    SELECT 11, 'Stays with zero nights', 'warn',
           (SELECT COUNT(*) FROM mart.fact_bookings WHERE is_canceled = 0 AND total_nights = 0)
    UNION ALL
    SELECT 12, 'Bookings with zero guests', 'warn',
           (SELECT COUNT(*) FROM mart.fact_bookings WHERE total_guests = 0)
    UNION ALL
    SELECT 13, 'Failed loads in the last 7 days', 'warn',
           (SELECT COUNT(*) FROM ops.load_log
            WHERE status = 'failed' AND loaded_at > NOW() - INTERVAL '7 days')
)
SELECT test_id, test_name, severity, failing_rows,
       CASE WHEN failing_rows = 0     THEN 'PASS'
            WHEN severity = 'error'   THEN 'FAIL'
            ELSE 'WARN' END AS status
FROM t
ORDER BY test_id;