from pathlib import Path
from getpass import getpass

import pandas as pd
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL


ROOT = Path(__file__).resolve().parents[1]

CSV_PATH = (
    ROOT / "Data" / "processed"
    / "weather_integration"
    / "airport_daily_counts_weather.csv"
)

print("===== AEROSAFE DAILY COUNTS IMPORT =====")

if not CSV_PATH.exists():
    raise FileNotFoundError(CSV_PATH)

# Read validated Python integration results.
df = pd.read_csv(
    CSV_PATH,
    dtype={"airport_code": "string"},
    low_memory=False
)

required = [
    "airport_code",
    "weather_date",
    "occurrence_count"
]

missing = set(required) - set(df.columns)

if missing:
    raise ValueError(f"Missing CSV columns: {missing}")

# Match the MySQL schema.
df = df[required].rename(
    columns={"airport_code": "airport_id"}
).copy()

df["airport_id"] = (
    df["airport_id"].astype("string").str.strip()
)

df["weather_date"] = pd.to_datetime(
    df["weather_date"],
    errors="raise"
).dt.date

df["occurrence_count"] = pd.to_numeric(
    df["occurrence_count"],
    errors="raise"
)

# Validate integrity before connecting to SQL.
if df[required[1:]].isna().any().any():
    raise ValueError("Missing date or count detected")

if df["airport_id"].isna().any():
    raise ValueError("Missing airport code detected")

if df.duplicated(
    ["airport_id", "weather_date"]
).any():
    raise ValueError("Duplicate airport-date detected")

if (
    (df["occurrence_count"] < 0).any()
    or (df["occurrence_count"] % 1 != 0).any()
):
    raise ValueError("Invalid occurrence counts")

df["occurrence_count"] = (
    df["occurrence_count"].astype("int64")
)

print("\nSOURCE VALIDATION")
print("Airport-days:", len(df))
print("Airports:", df["airport_id"].nunique())
print(
    "Total matched occurrences:",
    int(df["occurrence_count"].sum())
)
print(
    "Zero-occurrence days:",
    int((df["occurrence_count"] == 0).sum())
)

if len(df) != 37986:
    raise ValueError("Unexpected airport-day count")

if df["airport_id"].nunique() != 13:
    raise ValueError("Expected 13 airports")

# Get local MySQL credentials.
username = input(
    "\nMySQL username [root]: "
).strip() or "root"

password = getpass("MySQL password: ")

engine = create_engine(
    URL.create(
        "mysql+pymysql",
        username=username,
        password=password,
        host="localhost",
        port=3306,
        database="aerosafe_db"
    ),
    pool_pre_ping=True
)

try:
    with engine.begin() as conn:

        # Never duplicate already imported records.
        existing = conn.execute(
            text(
                "SELECT COUNT(*) "
                "FROM airport_daily_counts"
            )
        ).scalar_one()

        if existing != 0:
            raise RuntimeError(
                f"Table already has {existing} rows. "
                "Import cancelled."
            )

        # Ensure all airport-date pairs already exist
        # in the validated MySQL weather_daily table.
        weather_keys = pd.read_sql(
            text(
                "SELECT airport_id, weather_date "
                "FROM weather_daily"
            ),
            conn
        )

        weather_keys["weather_date"] = (
            pd.to_datetime(
                weather_keys["weather_date"]
            ).dt.date
        )

        checked = df.merge(
            weather_keys.assign(found=True),
            on=["airport_id", "weather_date"],
            how="left",
            validate="one_to_one"
        )

        if checked["found"].isna().any():
            raise ValueError(
                "Some airport-date pairs are "
                "missing from weather_daily"
            )

        if len(weather_keys) != len(df):
            raise ValueError(
                "Weather table and counts file "
                "have different record totals"
            )

        # Transactional database import.
        df.to_sql(
            "airport_daily_counts",
            conn,
            if_exists="append",
            index=False,
            chunksize=1000
        )

        result = conn.execute(
            text("""
                SELECT
                    COUNT(*) AS airport_days,
                    SUM(occurrence_count)
                        AS total_occurrences
                FROM airport_daily_counts
            """)
        ).mappings().one()

        if result["airport_days"] != len(df):
            raise ValueError("Imported row count mismatch")

        if result["total_occurrences"] != int(
            df["occurrence_count"].sum()
        ):
            raise ValueError("Occurrence count mismatch")

    print("\n===== IMPORT SUCCESSFUL =====")
    print("Airport-days:", result["airport_days"])
    print(
        "Matched occurrences:",
        result["total_occurrences"]
    )

finally:
    engine.dispose()
