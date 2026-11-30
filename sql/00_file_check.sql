SELECT table_name, ordinal_position, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'raw'
ORDER BY table_name, ordinal_position;

SELECT
    COUNT(*)                                   AS total_rows,
    COUNT(*) - COUNT(country)                  AS blank_country,
    COUNT(*) - COUNT(agent)                    AS blank_agent,
    COUNT(*) - COUNT(children)                 AS blank_children,
    SUM(CASE WHEN adr < 0 THEN 1 ELSE 0 END)   AS negative_adr,
    MIN(adr)                                   AS min_adr,
    MAX(adr)                                   AS max_adr
FROM raw.hotel_bookings;

SELECT COUNT(*) AS rows, COUNT(DISTINCT t.*) AS distinct_rows
FROM raw.hotel_bookings t;

SELECT table_name,
       string_agg(column_name || ' (' || data_type || ')', ', ' ORDER BY ordinal_position) AS columns
FROM information_schema.columns
WHERE table_schema = 'raw'
GROUP BY table_name;

-- 1. Same number of rows as raw, and every ID unique?
SELECT COUNT(*) AS rows, COUNT(DISTINCT booking_id) AS unique_ids
FROM staging.stg_bookings;                       

-- 2. The flags
SELECT adr_status, COUNT(*) FROM staging.stg_bookings GROUP BY adr_status;

-- 3. Does every booking find its country and meal?
SELECT
  SUM(CASE WHEN c.country_code IS NULL THEN 1 ELSE 0 END) AS no_country_match,
  SUM(CASE WHEN m.meal_code    IS NULL THEN 1 ELSE 0 END) AS no_meal_match
FROM staging.stg_bookings b
LEFT JOIN staging.stg_countries c ON c.country_code = b.country_code
LEFT JOIN staging.stg_meals     m ON m.meal_code    = b.meal_code;   

-- 4. Revenue: compare with your Power BI card
SELECT SUM(room_revenue) FILTER (WHERE is_canceled = 0) AS revenue_not_canceled,
       SUM(room_revenue)                                AS revenue_all
FROM staging.stg_bookings;


SELECT COUNT(*) FROM mart.fact_bookings;                       -- 87396
SELECT MIN(date), MAX(date), COUNT(*) FROM mart.dim_date;
SELECT * FROM mart.dim_channel;
SELECT * FROM mart.dim_room_type ORDER BY room_type;


SELECT SUM(room_revenue) AS revenue_not_canceled,
       COUNT(*)          AS bookings
FROM mart.fact_bookings
WHERE is_canceled = 0;

SELECT country_code, COUNT(*) AS times, string_agg(country_name, ' | ') AS names
FROM mart.dim_country
GROUP BY country_code
HAVING COUNT(*) > 1;

SELECT COUNT(*) FROM mart.dim_country
WHERE country_code IS NULL OR country_code = '';

SELECT COUNT(*), COUNT(DISTINCT country_code) FROM mart.dim_country;  



SELECT COUNT(*) FROM mart.fact_bookings;                          
SELECT MAX(date) FROM mart.dim_date;                              
SELECT source_file, COUNT(*) FROM mart.fact_bookings GROUP BY 1;  
SELECT * FROM ops.load_log ORDER BY load_id DESC ;


DELETE FROM raw.hotel_bookings WHERE _source_file = 'new_bookings_2017_09.xlsx';
UPDATE ops.load_log SET status = 'reverted'
WHERE file_name = 'new_bookings_2017_09.xlsx';



SELECT * FROM mart.rpt_monthly_summary;   


SELECT * FROM ops.v_data_tests;