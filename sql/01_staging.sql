DROP MATERIALIZED VIEW IF EXISTS staging.stg_bookings CASCADE;
DROP VIEW IF EXISTS staging.stg_countries CASCADE;
DROP VIEW IF EXISTS staging.stg_meals CASCADE;

-- ---------- Bookings ----------
CREATE MATERIALIZED VIEW staging.stg_bookings AS
SELECT
    ROW_NUMBER() OVER (ORDER BY b._loaded_at, md5(b::text))     AS booking_id,
    TRIM(b.hotel)                                               AS hotel,
    b.is_canceled::int                                          AS is_canceled,
    TRIM(b.booking_status)                                      AS booking_status,
    TRIM(b.cancelation_category)                                AS cancelation_category,
    b.lead_time::int                                            AS lead_time,

    b.arrival_date2::date                                       AS arrival_date,
    b.arrival_date_week_number::int                             AS arrival_week,
    b.reservation_status_date::date                             AS status_date,
    TRIM(b.reservation_status)                                  AS reservation_status,

    b.stays_in_weekend_nights::int                              AS weekend_nights,
    b.stays_in_week_nights::int                                 AS week_nights,
    (b.stays_in_weekend_nights + b.stays_in_week_nights)::int   AS total_nights,

    b.adults::int                                               AS adults,
    COALESCE(b.children, 0)::int                                AS children,
    b.babies::int                                               AS babies,
    (b.adults + COALESCE(b.children, 0) + b.babies)::int        AS total_guests,

    TRIM(b.meal)                                                AS meal_code,
    COALESCE(NULLIF(TRIM(b.country), ''), 'UNK')                AS country_code,
    TRIM(b.market_segment)                                      AS market_segment,
    TRIM(b.distribution_channel)                                AS distribution_channel,
    TRIM(b.customer_type)                                       AS customer_type,
    TRIM(b.deposit_type)                                        AS deposit_type,

    b.agent::int                                                AS agent_id,
    (b.agent IS NOT NULL)                                       AS booked_via_agent,
    b.company::int                                              AS company_id,

    TRIM(b.reserved_room_type)                                  AS reserved_room_type,
    TRIM(b.assigned_room_type)                                  AS assigned_room_type,
    (TRIM(b.reserved_room_type) <> TRIM(b.assigned_room_type))  AS room_changed,

    b.is_repeated_guest::int                                    AS is_repeated_guest,
    b.previous_cancellations::int                               AS previous_cancellations,
    b.previous_bookings_not_canceled::int                       AS previous_bookings_not_canceled,
    b.booking_changes::int                                      AS booking_changes,
    b.days_in_waiting_list::int                                 AS days_in_waiting_list,
    b.required_car_parking_spaces::int                          AS parking_spaces,
    b.total_of_special_requests::int                            AS special_requests,

    ROUND(b.adr::numeric, 2)                                    AS adr,
    TRIM(b.adr_flag)                                            AS adr_flag_excel,
    CASE
        WHEN b.adr < 0    THEN 'Negative'
        WHEN b.adr = 0    THEN 'Zero'
        WHEN b.adr > 1000 THEN 'Outlier'
        ELSE 'Normal'
    END                                                         AS adr_status,
    ROUND(GREATEST(b.adr, 0)::numeric
          * (b.stays_in_weekend_nights + b.stays_in_week_nights), 2) AS room_revenue,

    b._source_file                                              AS source_file,
    b._loaded_at                                                AS loaded_at
FROM raw.hotel_bookings b;

CREATE UNIQUE INDEX ON staging.stg_bookings (booking_id);

-- ---------- Countries ----------
CREATE VIEW staging.stg_countries AS
SELECT DISTINCT ON (country_code)          -- keep one row per code
       country_code, country_name
FROM (
    SELECT UPPER(TRIM(country_code)) AS country_code,
           TRIM(country_name)        AS country_name
    FROM raw.countries
    WHERE NULLIF(TRIM(country_code), '') IS NOT NULL   -- drop blank codes
    UNION ALL
    SELECT 'UNK', 'Unknown'
) c
ORDER BY country_code, country_name; 

-- ---------- Meals ----------
CREATE VIEW staging.stg_meals AS
SELECT TRIM(code)            AS meal_code,
       TRIM(mealdescription) AS meal_description
FROM raw.meals;
