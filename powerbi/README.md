# Power BI Report: Atlântico Hotels Booking Performance

A 4-page interactive report built in Power BI Desktop. [Back to the project overview](../README.md)

## Report pages

| Page | Question it answers |
|---|---|
| **Overview** | How many bookings, how much revenue, and how cancellations change through the year |
| **Guests** | Who books, how far ahead, and who cancels |
| **Markets** | Which countries book most, earn most and cancel most |
| **Channels** | Which booking channels are worth the most |

![Overview](images/overview.png)
![Guests](images/guests.png)
![Markets](images/markets.png)
![Channels](images/channels.png)

## How it was built

- **Cleaning (Power Query):** removed duplicates, built arrival dates, grouped lead time, party type and special requests into bands, flagged invalid rates
- **Model:** star schema with one fact table (`Fact_Bookings`) and dimension tables for date, country, channel, booking type, hotel, meal and room type
- **Measures (DAX):** revenue, cancellation rate, lost revenue, ADR, revenue per booking, booking and revenue share, domestic vs international rates, year-on-year comparisons on matching months only
- **Design:** custom theme, page navigation sidebar, insight-led chart titles (each title states the finding, the subtitle says what the chart shows)

## How to open

Download `Hotel_Booking_Data.pbix` from this folder and open it in [Power BI Desktop](https://app.powerbi.com/groups/me/reports/e8ba7352-e915-4f78-b7b0-293b3d35f711/e365e1ac69d5db35d059?experience) (free).
