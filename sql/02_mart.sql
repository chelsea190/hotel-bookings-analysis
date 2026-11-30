DROP MATERIALIZED VIEW IF EXISTS mart.fact_bookings CASCADE;
DROP VIEW IF EXISTS mart.dim_date, mart.dim_hotel, mart.dim_country, mart.dim_meal,
  mart.dim_channel, mart.dim_room_type, mart.dim_booking_type CASCADE;

-- ---------- Dimensions ----------
CREATE MATERIALIZED VIEW mart.dim_hotel AS
SELECT DENSE_RANK() OVER (ORDER BY hotel) AS hotel_key,
       hotel                              AS hotel_name
FROM (SELECT DISTINCT hotel FROM staging.stg_bookings) h;

CREATE VIEW mart.dim_country AS
SELECT country_code,
       country_name,
       CASE WHEN country_code = 'PRT' THEN 'Domestic'
            WHEN country_code = 'UNK' THEN 'Unknown'
            ELSE 'International' END AS market_type
FROM staging.stg_countries;

CREATE VIEW mart.dim_meal AS
SELECT meal_code, meal_description FROM staging.stg_meals;

CREATE VIEW mart.dim_channel AS
SELECT DENSE_RANK() OVER (ORDER BY market_segment, distribution_channel) AS channel_key,
       market_segment, distribution_channel
FROM (SELECT DISTINCT market_segment, distribution_channel FROM staging.stg_bookings) c;

CREATE VIEW mart.dim_room_type AS
SELECT room_type
FROM (SELECT reserved_room_type AS room_type FROM staging.stg_bookings
      UNION
      SELECT assigned_room_type FROM staging.stg_bookings) r;

CREATE VIEW mart.dim_booking_type AS
SELECT DENSE_RANK() OVER (ORDER BY customer_type, deposit_type) AS booking_type_key,
       customer_type, deposit_type
FROM (SELECT DISTINCT customer_type, deposit_type FROM staging.stg_bookings) t;

-- Calendar covering every arrival and status date
CREATE VIEW mart.dim_date AS
SELECT TO_CHAR(d, 'YYYYMMDD')::int        AS date_key,
       d::date                            AS date,
       EXTRACT(YEAR    FROM d)::int       AS year,
       EXTRACT(QUARTER FROM d)::int       AS quarter,
       EXTRACT(MONTH   FROM d)::int       AS month_num,
       TO_CHAR(d, 'FMMonth')              AS month_name,
       TO_CHAR(d, 'Mon')                  AS month_short,
       TO_CHAR(d, 'YYYY-MM')              AS year_month,
       EXTRACT(DAY     FROM d)::int       AS day_of_month,
       EXTRACT(ISODOW  FROM d)::int       AS day_of_week,     -- 1 = Monday
       TO_CHAR(d, 'FMDay')                AS day_name,
       (EXTRACT(ISODOW FROM d) >= 6)      AS is_weekend
FROM generate_series(
        (SELECT LEAST(MIN(arrival_date), MIN(status_date)) FROM staging.stg_bookings),
        (SELECT GREATEST(MAX(arrival_date), MAX(status_date)) FROM staging.stg_bookings),
        INTERVAL '1 day') AS d;

-- ---------- Fact ----------
CREATE VIEW mart.fact_bookings AS
SELECT
    b.booking_id,
    -- keys to the dimensions
    h.hotel_key,
    TO_CHAR(b.arrival_date, 'YYYYMMDD')::int AS arrival_date_key,
    TO_CHAR(b.status_date,  'YYYYMMDD')::int AS status_date_key,
    b.country_code,
    b.meal_code,
    ch.channel_key,
    bt.booking_type_key,
    b.reserved_room_type,
    b.assigned_room_type,
    b.agent_id,                       -- no agent table, so it stays here
    -- labels used as filters
    b.booking_status, b.cancelation_category, b.reservation_status, b.adr_status,
    -- numbers and flags
    b.is_canceled, b.is_repeated_guest, b.booked_via_agent, b.room_changed,
    b.lead_time, b.weekend_nights, b.week_nights, b.total_nights,
    b.adults, b.children, b.babies, b.total_guests,
    b.previous_cancellations, b.previous_bookings_not_canceled,
    b.booking_changes, b.days_in_waiting_list, b.parking_spaces, b.special_requests,
    b.adr, b.room_revenue,
    -- where the row came from
    b.source_file, b.loaded_at
FROM staging.stg_bookings b
JOIN mart.dim_hotel        h  ON h.hotel_name = b.hotel
JOIN mart.dim_channel      ch ON ch.market_segment = b.market_segment
                             AND ch.distribution_channel = b.distribution_channel
JOIN mart.dim_booking_type bt ON bt.customer_type = b.customer_type
                             AND bt.deposit_type = b.deposit_type;


CREATE UNIQUE INDEX ON mart.fact_bookings (booking_id);
CREATE INDEX ON mart.fact_bookings (arrival_date_key);
CREATE INDEX ON mart.fact_bookings (country_code);
CREATE INDEX ON mart.fact_bookings (channel_key);
