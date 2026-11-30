
DROP VIEW IF EXISTS mart.rpt_monthly_summary;

CREATE VIEW mart.rpt_monthly_summary AS
SELECT
    d.year,
    d.month_num,
    d.month_name,
    h.hotel_name,
    COUNT(*)                                                    AS bookings,
    SUM(f.is_canceled)                                          AS cancellations,
    ROUND(AVG(f.is_canceled)::numeric * 100, 1)                 AS cancellation_rate_pct,
    SUM(f.room_revenue) FILTER (WHERE f.is_canceled = 0)        AS revenue,
    ROUND(AVG(f.adr) FILTER (WHERE f.is_canceled = 0
                             AND f.adr_status <> 'Negative'), 2) AS adr,
    SUM(f.total_nights) FILTER (WHERE f.is_canceled = 0)        AS room_nights
FROM mart.fact_bookings f
JOIN mart.dim_date  d ON d.date_key  = f.arrival_date_key
JOIN mart.dim_hotel h ON h.hotel_key = f.hotel_key
GROUP BY d.year, d.month_num, d.month_name, h.hotel_name
ORDER BY d.year, d.month_num, h.hotel_name;

