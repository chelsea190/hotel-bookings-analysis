# Hotel Bookings Analysis: Power BI, SQL and Python

An end-to-end analysis of 87,396 hotel bookings from two hotels in Portugal (a City Hotel and a Resort Hotel), July 2015 to August 2017, done three ways on the same data.

**Business question:** Where do bookings and revenue come from, and where are they lost?

![Overview page of the Power BI report](powerbi/images/overview.png)

## Project parts

| Part | What it covers | Status |
|---|---|---|
| [Power BI](powerbi/) | Data model, DAX measures and a 4-page interactive report | Done |
| [SQL](sql/) | Queries that answer the same business questions | In progress |
| [Python](python/) | Cleaning, exploration and a cancellation model | Planned |

## Key findings

- **1 in 4 bookings is cancelled (27.5%)**, costing **€11.48M** in lost revenue against **€23.0M** earned.
- **Online travel agents bring 59% of bookings** but only 57% of revenue. They cancel **35.3%** of the time, more than double direct bookings (14.7%), and account for **81% of lost revenue** (€9.29M).
- **A direct booking earns €333**, a third more than an online agent booking (€251).
- **The earlier guests book, the more likely they cancel:** 8.4% for bookings made within a week, 39.7% for bookings made over 6 months ahead.
- **Portugal is the biggest market but cancels the most (35.7%).** A UK booking earns twice as much as a Portuguese one (€357 vs €177).
- **Returning guests cancel far less** (7.7% vs 28.3%), but only 3.9% of guests come back.

## Recommendations

1. Push direct booking (website offers, loyalty perks): direct guests pay more and cancel less.
2. Ask for deposits or use stricter cancellation terms on online agent bookings made months ahead.
3. Build a repeat-guest programme: returning guests are the most reliable but the rarest.

## Data

- **Source:** [Hotel Booking Demand](https://www.kaggle.com/datasets/jessemostipak/hotel-booking-demand), Kaggle
- **Data quality:** 15 issues found and handled, including 452 bookings with no country and non-refundable bookings showing a 94.7% cancellation rate. See [DATA_ISSUES.md](DATA_ISSUES.md).

## Definitions

- **Revenue** = ADR × nights, for bookings that were not cancelled
- **Cancellation rate** = cancelled bookings ÷ all bookings
- **ADR** = average daily rate (price per room per night)

## Author

**Chigozie Uba**: Data Analyst
[LinkedIn](https://www.linkedin.com/in/chigozie-uba-22b93b282) · [GitHub](https://github.com/chelsea190) · chigozieuba08@gmail.com
