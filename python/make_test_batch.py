"""Create a small test file of new September 2017 bookings in data/incoming."""
from pathlib import Path
import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "data" / "loaded" / "hotel_bookings1.xlsx"
OUT = ROOT / "data" / "incoming" / "new_bookings_2017_09.xlsx"

df = pd.read_excel(SOURCE, sheet_name="hotel_bookings")
batch = df.sample(50, random_state=42).copy()
col = {c.lower(): c for c in batch.columns}        # find columns whatever their case

# new arrival dates spread across September 2017
rng = np.random.default_rng(7)
arrival = pd.Timestamp("2017-09-01") + pd.to_timedelta(rng.integers(0, 30, len(batch)), unit="D")
nights = (batch[col["stays_in_weekend_nights"]] + batch[col["stays_in_week_nights"]]).to_numpy()

batch[col["arrival_date2"]] = arrival
batch[col["arrival_date_year"]] = arrival.year
batch[col["arrival_date_month"]] = arrival.month_name()
batch[col["arrival_date_day_of_month"]] = arrival.day
batch[col["arrival_date_week_number"]] = arrival.isocalendar().week.to_numpy()
batch[col["total_nights"]] = nights
# check-out date for stays; arrival date for cancellations
batch[col["reservation_status_date"]] = np.where(
    batch[col["is_canceled"]] == 0, arrival + pd.to_timedelta(nights, unit="D"), arrival)

batch.to_excel(OUT, sheet_name="hotel_bookings", index=False)
print(f"Created {OUT.name} with {len(batch)} bookings")