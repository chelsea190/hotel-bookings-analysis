-- countries with the highest revenue not in the top 3
with ranking_of_top_countries_by_revenue as (
    select c.country_name,coalesce(sum(f.room_revenue), 0) as total_revenue,
           rank() over (order by coalesce(sum(f.room_revenue), 0) desc) as revenue_rank
    from mart.dim_country c
    left join mart.fact_bookings f on c.country_code = f.country_code
    where f.is_canceled = 0
    group by c.country_name
)
select country_name, total_revenue, revenue_rank
from ranking_of_top_countries_by_revenue
where revenue_rank <= 3
order by revenue_rank
;

-- market segments generating a revenue of less than 10000 pounds
select
    m.channel_key,
    m.market_segment,
    dd.date
from mart.dim_channel m
left join mart.fact_bookings f on m.channel_key = f.channel_key and f.is_canceled = 0
left join mart.dim_date dd on f.arrival_date_key = dd.date_key
group by m.channel_key, m.market_segment, dd.date
having coalesce(sum(f.room_revenue), 0) < 10000
order by m.channel_key, dd.date
;


-- date where the most bookings were canceled
select dd.date, count(f.booking_id) as canceled_bookings
from mart.dim_date dd
left join mart.fact_bookings f on dd.date_key = f.status_date_key
where f.is_canceled = 1
group by dd.date
order by canceled_bookings desc;



--top countries with the most revenue which are not in the top 3

with ranking_of_top_countries_by_revenue as (
    select c.country_name,coalesce(sum(f.room_revenue), 0) as total_revenue,
           rank() over (order by coalesce(sum(f.room_revenue), 0) desc) as revenue_rank
    from mart.dim_country c
    left join mart.fact_bookings f on c.country_code = f.country_code
    where f.is_canceled = 0
    group by c.country_name
)
select country_name, total_revenue, revenue_rank
from ranking_of_top_countries_by_revenue
where revenue_rank > 3
order by revenue_rank ASC
;

-- market segment with lesser cancellation rate than average 
with segmented_cancellation_rate as (
    select c.market_segment, round(sum(case when f.is_canceled = 1 then 1 else 0 end) * 100.0
    / count(*) , 2) as cancellation_rate
    from mart.dim_channel c
    left join mart.fact_bookings f on c.channel_key = f.channel_key
    group by c.market_segment
)
,

individual_cancellation_rate as (
    select round(sum(case when f.is_canceled = 1 then 1 else 0 end) * 100.0
    / count(*) , 2) as cancellation_rate
    from mart.fact_bookings f
)
 
select round(i.cancellation_rate,1) as average_cancellation_rate, market_segment, round(s.cancellation_rate,2) as cancellation_rate_per_segment
from segmented_cancellation_rate s
cross join individual_cancellation_rate i
where s.cancellation_rate <= i.cancellation_rate and market_segment <> 'Undefined'
order by round(s.cancellation_rate,2) desc
;
