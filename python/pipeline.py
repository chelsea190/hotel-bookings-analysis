"""
pipeline.py : the whole job in one command
  1. load new Excel files      (load_raw.py)
  2. rebuild the SQL views     (sql/01_... to sql/04_..., in order)
  3. run the data tests        (ops.v_data_tests)

Run from the project folder:
    python python/pipeline.py
"""
import sys
from sqlalchemy import text
import load_raw

SQL_DIR = load_raw.ROOT / "sql"


def build():
    # numbered files only (01_, 02_ ...), skipping 00_ check files
    files = sorted(f for f in SQL_DIR.glob("*.sql")
                   if f.name[:2].isdigit() and not f.name.startswith("00"))
    conn = load_raw.engine.raw_connection()
    try:
        cur = conn.cursor()
        for f in files:
            cur.execute(f.read_text(encoding="utf-8"))
            print(f"BUILT {f.name}")
        conn.commit()                    # all files succeed, or nothing changes
    except Exception as e:
        conn.rollback()
        print(f"FAIL  {f.name}: {e}")
        print("Nothing was changed. The old views are still in place.")
        sys.exit(1)
    finally:
        conn.close()


def test():
    with load_raw.engine.begin() as conn:
        rows = conn.execute(text(
            "SELECT test_id, test_name, severity, failing_rows, status FROM ops.v_data_tests"
        )).fetchall()
        conn.execute(text("""
            INSERT INTO ops.test_results (test_id, test_name, severity, failing_rows, status)
            SELECT test_id, test_name, severity, failing_rows, status FROM ops.v_data_tests"""))
    print("\nDATA TESTS")
    for r in rows:
        print(f"  {r.status:<5} {r.test_name:<46} {r.failing_rows:>7,}")
    fails = [r for r in rows if r.status == "FAIL"]
    print(f"\n{len(rows) - len(fails)} of {len(rows)} passed the must-pass checks"
          if not fails else f"\n{len(fails)} test(s) FAILED. Fix before refreshing reports.")
    return not fails


if __name__ == "__main__":
    load_raw.main()
    print()
    build()
    ok = test()
    sys.exit(0 if ok else 1)