# Data Issue Log

Dataset: Hotel Booking Demand (Kaggle), two hotels in Portugal, arrivals from 1 Jul 2015 to 31 Aug 2017.

This log lists every data problem found, what was done about it, and how it affects the report.

| # | Issue | Rows affected | What I did | Effect on the report |
|---|---|---|---|---|
| 1 | Duplicate rows. The source file has about 119,390 rows; the model has 87,396. | ~32,000 | Removed exact duplicates in Power Query. | All counts use unique bookings. |
| 2 | Negative ADR (average daily rate) | 1 | Flagged as "Negative ADR" in `adr_flag` and left out of the `[Revenue]` measure. | Revenue is not reduced by a bad value. |
| 3 | Extreme ADR of €5,400 | 1 | Kept, noted here. All other rates are €1,000 or below. | Slight upward pull on average ADR only. |
| 4 | Zero ADR | 1,778 | Kept. These are likely complimentary or staff stays. | Lowers average ADR slightly. |
| 5 | Country missing | 452 | Labelled "Unknown" and left out of the Countries count and the domestic/international split. | Countries shows 176, not 177. |
| 6 | Zero-night stays (no weekend or week nights) | 651 | Kept as bookings. They add nothing to revenue or room nights. | Small effect on average stay. |
| 7 | Bookings with zero guests | 166 | Kept as bookings, noted here. | Small effect on average party size. |
| 8 | "Undefined" market segment | 2 | Removed from the channel slicer. | None on totals. |
| 9 | "Undefined" distribution channel | 5 | Kept, noted here. | None in practice. |
| 10 | "Undefined" meal plan | 492 | Kept as its own group. In the source notes, Undefined and SC both mean no meal package. | Meal charts show it separately. |
| 11 | Missing children count | 4 | Treated as 0. | None in practice. |
| 12 | Missing agent / company IDs | 12,193 / 82,137 | Kept as blank. Blank means booked without an agent or company. | Not used in the report. |
| 13 | Non-refundable bookings show a 94.7% cancellation rate | 1,038 | Kept, flagged on the Channels page. They are booked 211 days ahead on average (vs 78 overall) and 81% are at the City Hotel, which suggests group or agent blocks recorded as cancelled. | Treat the deposit-type cancellation rate as a data quirk, not guest behaviour. |
| 14 | Date slicer showed years from 2014 | n/a | Filtered the slicer to 2015-2017. | No empty years shown. |
| 15 | Partial years: 2015 starts in July, 2017 ends in August | n/a | Year-on-year measures compare only matching months (`Dim_Date[Comparable]`). | Fair year-on-year comparisons. |

## Definitions used

- **Revenue** = ADR × nights, for bookings that were not cancelled and have ADR ≥ 0.
- **Cancellation rate** = cancelled bookings ÷ all bookings (no-shows count as not cancelled, as in the source `is_canceled` field).
- **Lost revenue** = ADR × nights for cancelled bookings.

## How the SQL pipeline handles these issues

The same rules are applied in `sql/01_staging.sql`, so the database and the report agree:

| Issue | Rule in staging | Column |
|---|---|---|
| Country missing (452) | Set to `UNK` ("Unknown") | `country_code` |
| Children missing (4) | Set to 0 | `children` |
| Agent missing | Left blank, plus a true/false flag | `agent_id`, `booked_via_agent` |
| Negative ADR (1) | Kept, flagged, counted as 0 in revenue | `adr_status = 'Negative'` |
| ADR over 1,000 (1) | Kept, flagged | `adr_status = 'Outlier'` |
| Zero ADR (1,778) | Kept, flagged | `adr_status = 'Zero'` |
| Duplicate country codes in the lookup | One row kept per code | `staging.stg_countries` |

The warnings in `ops.v_data_tests` count these rows on every run, so a change in any of them is noticed.
