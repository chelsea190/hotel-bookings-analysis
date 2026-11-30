"""
load_raw.py
Load Excel files from data/incoming into the raw schema in Postgres.

Run from the project folder:
    python python/load_raw.py
"""
import os
import shutil
from datetime import datetime
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

# ---------- Settings ----------
ROOT = Path(__file__).resolve().parents[1]      # the project folder
INCOMING = ROOT / "data" / "incoming"
LOADED = ROOT / "data" / "loaded"

# Excel sheet name -> (raw table name, how to load)
SHEETS = {
    "hotel_bookings":   ("hotel_bookings", "append"),   # main data: add new rows
    "Countries_lookup": ("countries",      "replace"),  # lookups: replace each time
    "Meal_Description": ("meals",          "replace"),
}

# ---------- Database connection (password comes from .env) ----------
load_dotenv(ROOT / ".env")
engine = create_engine(URL.create(
    "postgresql+psycopg2",
    username=os.getenv("PG_USER"),
    password=os.getenv("PG_PASSWORD"),
    host=os.getenv("PG_HOST", "localhost"),
    port=int(os.getenv("PG_PORT", 5432)),
    database=os.getenv("PG_DB"),
))


def clean_columns(df):
    """'Country Name' -> 'country_name'"""
    df.columns = [str(c).strip().lower().replace(" ", "_").replace("-", "_")
                  for c in df.columns]
    return df


def setup():
    """Create the schemas, the log table and the folders if they are missing."""
    INCOMING.mkdir(parents=True, exist_ok=True)
    LOADED.mkdir(parents=True, exist_ok=True)
    with engine.begin() as conn:
        for schema in ("raw", "staging", "mart", "ops"):
            conn.execute(text(f"CREATE SCHEMA IF NOT EXISTS {schema}"))
        conn.execute(text("""
            CREATE TABLE IF NOT EXISTS ops.load_log (
                load_id     SERIAL PRIMARY KEY,
                file_name   TEXT NOT NULL,
                sheet_name  TEXT,
                target      TEXT,
                rows_loaded INTEGER,
                status      TEXT,
                message     TEXT,
                loaded_at   TIMESTAMP DEFAULT NOW()
            )"""))


def already_loaded(file_name):
    with engine.connect() as conn:
        n = conn.execute(text(
            "SELECT COUNT(*) FROM ops.load_log "
            "WHERE file_name = :f AND status = 'success'"), {"f": file_name}).scalar()
    return n > 0


def log(file_name, sheet, target, rows, status, message=""):
    with engine.begin() as conn:
        conn.execute(text("""
            INSERT INTO ops.load_log (file_name, sheet_name, target, rows_loaded, status, message)
            VALUES (:f, :s, :t, :r, :st, :m)"""),
            {"f": file_name, "s": sheet, "t": target, "r": rows, "st": status, "m": message})


def load_file(path):
    name = path.name
    print(f"\nFILE  {name}")

    if already_loaded(name):
        print("SKIP  already loaded before (see ops.load_log)")
        return

    ok = True
    with pd.ExcelFile(path) as workbook:            # file closes when this block ends
        for sheet in workbook.sheet_names:
            if sheet not in SHEETS:
                print(f"      ignoring sheet '{sheet}'")
                continue
            table, mode = SHEETS[sheet]
            try:
                df = clean_columns(workbook.parse(sheet))
                df["_source_file"] = name
                df["_loaded_at"] = datetime.now()
                df.to_sql(table, engine, schema="raw", if_exists=mode,
                          index=False, chunksize=5000, method="multi")
                log(name, sheet, f"raw.{table}", len(df), "success")
                print(f"OK    {sheet} -> raw.{table}: {len(df):,} rows")
            except Exception as e:
                ok = False
                log(name, sheet, f"raw.{table}", 0, "failed", str(e)[:500])
                print(f"FAIL  {sheet}: {e}")

    if ok:
        try:
            shutil.move(str(path), str(LOADED / name))
            print("MOVED to data/loaded/")
        except PermissionError:
            print("WARN  loaded fine, but the file is open elsewhere (Excel or OneDrive). Move it by hand.")
    else:
        print("KEPT  in data/incoming/ because something failed. Fix it and run again.")


def main():
    print("Load started")
    print(f"Looking in: {INCOMING}")
    setup()
    files = sorted(INCOMING.glob("*.xlsx"))
    files = [f for f in files if not f.name.startswith("~$")]   # skip Excel temp files
    if not files:
        print("No Excel files in data/incoming/. Nothing to load.")
    for f in files:
        load_file(f)
    print("\nLoad finished")


if __name__ == "__main__":
    main()