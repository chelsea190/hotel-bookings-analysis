# Hotel Bookings Analysis: Power BI, SQL and Python

An end-to-end analysis of 87,396 hotel bookings from two hotels in Portugal (a City Hotel and a Resort Hotel), July 2015 to August 2017, done three ways on the same data.

**Business question:** Where do bookings and revenue come from, and where are they lost?

![Overview page of the Power BI report](powerbi/images/overview.png)

## Project parts

| Part | What it covers | Status |
|---|---|---|
| [Power BI](powerbi/) | Data model, DAX measures and a 4-page interactive report | Done |
| [Data pipeline](#data-pipeline) | Excel files loaded into PostgreSQL, cleaned in SQL layers, tested, and served to Power BI and Excel | Done |
| [SQL](sql/) | Staging, star schema, reporting views and data tests | Done |
| [Python](python/) | Load script and one-command pipeline | Done (cancellation model planned) |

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

## Data pipeline

The report started from an Excel file. I rebuilt it the way a company would run it: **PostgreSQL is the single source of truth**, and Power BI and Excel both read from it, so they always show the same numbers.

```mermaid
flowchart LR
    A[Excel files<br/>data/incoming] -->|load_raw.py| B[(PostgreSQL<br/>raw)]
    B -->|01_staging.sql| C[staging<br/>cleaned]
    C -->|02_mart.sql| D[mart<br/>star schema]
    D -->|03_reporting.sql| E[monthly summary]
    D --> F[Power BI report]
    E --> G[Excel report]
    D -->|04_tests.sql| H[ops<br/>load log + data tests]
```

**One command runs the whole job:**

```
python python/pipeline.py
```

1. **Load:** new Excel files in `data/incoming/` are added to the `raw` schema. Each row records which file it came from, files already loaded are skipped, and every load is written to `ops.load_log`.
2. **Build:** the SQL files run in order (01 to 04). If any file fails, everything rolls back and reports keep the last good data.
3. **Test:** 13 data checks run (row counts, unique IDs, missing keys, revenue reconciliation and known data issues). Results are saved to `ops.test_results`.

Then Power BI and Excel are refreshed.

**Tested end to end:** I added a batch of 50 new bookings as an Excel file, ran the pipeline and refreshed. The new month appeared in Power BI after a refresh, with no changes to the report.

| Layer | Schema | What it holds |
|---|---|---|
| Raw | `raw` | Data exactly as it arrived, plus source file and load time |
| Staging | `staging` | Cleaned and typed data with a booking ID and quality flags |
| Mart | `mart` | Star schema: `fact_bookings` and 7 dimension tables |
| Operations | `ops` | Load log and data test history |

**Tools:** PostgreSQL, pgAdmin, VS Code with SQLTools, Python (pandas, SQLAlchemy), Power BI Desktop, Excel (Power Query over ODBC).

**Run it yourself:** see [python/README.md](python/README.md).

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
