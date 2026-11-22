from pathlib import Path
from getpass import getpass

import pandas as pd
from sqlalchemy import create_engine, text, inspect
from sqlalchemy.engine import URL


ROOT = Path(__file__).resolve().parents[1]
CLEAN = ROOT / "Data" / "Cleaned"
PROCESSED = ROOT / "Data" / "processed"

FILES = {
    "airports": (
        PROCESSED / "airport_integration" / "airports.csv"
    ),
    "tsb": (
        CLEAN / "TSB_ASIS_Occurrence_2018-2025_clean.csv"
    ),
    "occurrences": (
        CLEAN / "CADORS_Occurrence_Information_clean.csv"
    ),
    "categories": (
        CLEAN / "CADORS_Occurrence_Category_clean.csv"
    ),
    "aircraft": (
        CLEAN / "CADORS_Aircraft_Information_clean.csv"
    ),
    "weather": (
        CLEAN / "weather_all_airports_2018-2025_clean.csv"
    ),
    "keywords": (
        PROCESSED / "tsb_integration" / "tsb_keyword_tags.csv"
    ),
}

TABLE_ORDER = [
    "airports",
    "tsb_reports",
    "occurrences",
    "occurrence_categories",
    "aircraft",
    "weather_daily",
    "tsb_keyword_tags",
]

EXPECTED = {
    "airports": 917,
    "tsb_reports": 7514,
    "occurrences": 148883,
    "weather_daily": 37986,
}

# HELPER FUNCTIONS


def normalize(series):
    return (
        series.astype("string")
        .str.strip()
        .replace("", pd.NA)
    )


def dates(series):
    return pd.to_datetime(
        series, errors="coerce", format="mixed"
    ).dt.date


def read_csv(key, dtype=None):
    path = FILES[key]

    if not path.is_file():
        raise FileNotFoundError(
            f"Missing input: {path}"
        )

    df = pd.read_csv(
        path,
        low_memory=False,
        dtype=dtype,
    )

    print(f"Loaded {key}: {len(df):,} rows")
    return df


def check_unique(df, keys, table):
    if df[keys].isna().any().any():
        raise ValueError(
            f"{table}: missing primary-key values"
        )

    if df.duplicated(keys).any():
        raise ValueError(
            f"{table}: duplicate primary keys"
        )


def check_expected(df, table):
    expected = EXPECTED.get(table)

    if expected is not None and len(df) != expected:
        raise ValueError(
            f"{table}: expected {expected:,} rows, "
            f"found {len(df):,}"
        )


def prepare_for_sql(df):
    # Convert NaN, NaT and pd.NA to SQL NULL.
    return (
        df.astype(object)
        .where(pd.notna(df), None)
    )


# PREPARE AIRPORTS


def prepare_airports():
    df = read_csv(
        "airports",
        dtype={"airport_id": "string"}
    )

    columns = [
        "airport_id", "airport_name",
        "province", "latitude", "longitude"
    ]

    df = df[columns].copy()
    df["airport_id"] = normalize(df["airport_id"])

    check_unique(df, ["airport_id"], "airports")
    check_expected(df, "airports")

    return df



#  PREPARE TSB REPORTS


def prepare_tsb():
    df = read_csv(
        "tsb",
        dtype={"OccID": "string", "OccNo": "string"}
    )

    result = pd.DataFrame({
        "tsb_occurrence_no": normalize(df["OccNo"]),
        "occ_id": normalize(df["OccID"]),
        "occurrence_date": dates(df["OccDate"]),
        "summary_text": df["Summary"],
        "language": None,
        "report_title": None,
        "findings": None,
        "report_url": None,
    })

    check_unique(
        result,
        ["tsb_occurrence_no"],
        "tsb_reports"
    )

    check_expected(result, "tsb_reports")

    # Optional columns remain NULL because they
    # are not present in the cleaned ASIS file.
    return result



# PREPARE CADORS OCCURRENCES


def prepare_occurrences(airport_ids, tsb_ids):
    df = read_csv(
        "occurrences",
        dtype={
            "cadorsnumber": "string",
            "tsboccurrencenumber": "string",
        }
    )

    parsed_dates = pd.to_datetime(
        df["occurrencedate"],
        errors="coerce",
        format="mixed"
    )

    in_range = parsed_dates.between(
        "2018-01-01",
        "2025-12-31 23:59:59"
    )

    canada = (
        df["country_enm"].eq("Canada")
        | df["country_enm"].isna()
    ).fillna(False)

    df = df.loc[in_range & canada].copy()

    occurrence_dates = parsed_dates.loc[
        df.index
    ].dt.normalize()

    airport_id = normalize(df["aerodromeid"])
    tsb_raw = normalize(df["tsboccurrencenumber"])

    # Parse UTC time from strings such as 0102 Z.
    time_values = (
        normalize(df["occurrencetime"])
        .str.upper()
    )

    parts = time_values.str.extract(
        r"^(\d{2}):?(\d{2})\s*Z?$"
    )

    hours = pd.to_numeric(
        parts[0], errors="coerce"
    )
    minutes = pd.to_numeric(
        parts[1], errors="coerce"
    )

    valid_time = (
        hours.between(0, 23)
        & minutes.between(0, 59)
    ).fillna(False)

    time_formatted = (
        parts[0].fillna("")
        + ":"
        + parts[1].fillna("")
    )

    timestamp_values = (
        occurrence_dates.dt.strftime("%Y-%m-%d")
        + " "
        + time_formatted
    )

    occurrence_utc = pd.to_datetime(
        timestamp_values.where(valid_time),
        errors="coerce",
        format="%Y-%m-%d %H:%M"
    )

    # Leave unmatched TSB references NULL in FK.
    tsb_fk = tsb_raw.where(tsb_raw.isin(tsb_ids))

    # Convert fatalities and injuries to integers.
    fatalities = pd.to_numeric(
        df["fatalities"], errors="coerce"
    )

    injuries = pd.to_numeric(
        df["injuries"], errors="coerce"
    )

    for name, values in [
        ("fatalities", fatalities),
        ("injuries", injuries),
    ]:
        valid = values.dropna()

        if (
            valid.lt(0).any()
            or valid.mod(1).ne(0).any()
        ):
            raise ValueError(
                f"Invalid {name} values"
            )

    result = pd.DataFrame({
        "cadorsnumber": normalize(
            df["cadorsnumber"]
        ),
        "airport_id": airport_id,
        "tsb_occurrence_no": tsb_fk,
        "tsb_number_raw": tsb_raw,
        "occurrence_date": occurrence_dates.dt.date,
        "occurrence_datetime_utc": occurrence_utc,
        "province": df["subdivision_enm"],
        "occurrence_class": (
            df["occurrence_class_type_elbl"]
        ),
        "fatalities": fatalities,
        "injuries": injuries,
        "missing_airport": airport_id.isna(),
        "missing_time": occurrence_utc.isna(),
    })

    check_unique(
        result, ["cadorsnumber"], "occurrences"
    )
    check_expected(result, "occurrences")

    # Foreign-key check before importing.
    invalid_airports = (
        set(airport_id.dropna()) - airport_ids
    )

    if invalid_airports:
        raise ValueError(
            f"Unknown airport IDs: {invalid_airports}"
        )

    print(
        "Matched TSB references:",
        int(tsb_fk.notna().sum())
    )

    return result


# PREPARE OCCURRENCE CATEGORIES



def prepare_categories(valid_occurrences):
    df = read_csv(
        "categories",
        dtype={"cadorsnumber": "string"}
    )

    result = pd.DataFrame({
        "cadorsnumber": normalize(df["cadorsnumber"]),
        "category": normalize(
            df["occurrence_category_etxt"]
        ),
    })

    original_count = len(result)

    # Keep only categories belonging to valid
    # Canadian occurrences (2018-2025).
    valid_mask = result["cadorsnumber"].isin(
        valid_occurrences
    )

    excluded = result.loc[~valid_mask].copy()

    # Preserve an audit of excluded source rows.
    report_dir = PROCESSED / "mysql_import_validation"
    report_dir.mkdir(parents=True, exist_ok=True)

    excluded.to_csv(
        report_dir / "excluded_category_rows.csv",
        index=False
    )

    result = result.loc[valid_mask].copy()

    # Remove incomplete and duplicate composite keys.
    result = result.dropna(
        subset=["cadorsnumber", "category"]
    ).drop_duplicates(
        ["cadorsnumber", "category"]
    )

    check_unique(
        result,
        ["cadorsnumber", "category"],
        "occurrence_categories"
    )

    print("\nCATEGORY VALIDATION")
    print(f"Original rows: {original_count:,}")
    print(f"Excluded foreign rows: {len(excluded):,}")
    print(f"SQL-ready category rows: {len(result):,}")

    return result


# PREPARE AIRCRAFT


def prepare_aircraft(valid_occurrences):

    df = read_csv(
        "aircraft",
        dtype={"cadorsnumber": "string"}
    )

    result = pd.DataFrame({
        "cadorsnumber": normalize(
            df["cadorsnumber"]
        ),
        "aircraftnumber": pd.to_numeric(
            df["aircraftnumber"],
            errors="coerce"
        ),
        "aircraft_make": df["aircraft_make_name_nm"],
        "aircraft_model": df["aircraft_model_name_nm"],
        "aircraft_category": df["categorydescriptione"],
        "operator_name": df["operator"],
    })

    original_count = len(result)

    # Filter out aircraft linked to CADORS occurrences
    # excluded by the Canadian-country filter.
    valid_mask = result["cadorsnumber"].isin(
        valid_occurrences
    )

    excluded = result.loc[~valid_mask].copy()
    result = result.loc[valid_mask].copy()

    # Save excluded records for the audit report.
    report_dir = PROCESSED / "mysql_import_validation"
    report_dir.mkdir(parents=True, exist_ok=True)

    excluded.to_csv(
        report_dir / "excluded_aircraft_rows.csv",
        index=False
    )

    # Validate composite primary keys.
    invalid_key = (
        result["cadorsnumber"].isna()
        | result["aircraftnumber"].isna()
        | result["aircraftnumber"].mod(1).ne(0)
    ).fillna(True)

    if invalid_key.any():
        raise ValueError(
            f"Aircraft rows with invalid keys: "
            f"{int(invalid_key.sum())}"
        )

    result["aircraftnumber"] = (
        result["aircraftnumber"].astype("int64")
    )

    check_unique(
        result,
        ["cadorsnumber", "aircraftnumber"],
        "aircraft"
    )

    # Check for remaining orphans after filtering.
    remaining_orphans = (
        set(result["cadorsnumber"])
        - valid_occurrences
    )

    if remaining_orphans:
        raise ValueError(
            f"Remaining aircraft orphan IDs: "
            f"{len(remaining_orphans)}"
        )

    print("\n===== AIRCRAFT VALIDATION =====")
    print(f"Original rows: {original_count:,}")
    print(f"Excluded rows: {len(excluded):,}")
    print(f"SQL-ready aircraft rows: {len(result):,}")
    print("Aircraft foreign-key validation: PASS")

    return result


# PREPARE WEATHER DATA


def prepare_weather(airport_ids):
    df = read_csv("weather")

    result = df.rename(
        columns={
            "airport_code": "airport_id",
            "weather_code_wmo": "weather_code",
        }
    )

    columns = [
        "airport_id",
        "weather_date",
        "weather_code",
        "temperature_max_c",
        "temperature_min_c",
        "precipitation_mm",
        "rain_mm",
        "snowfall_cm",
        "wind_speed_max_kmh",
        "wind_gusts_max_kmh",
    ]

    result = result[columns].copy()

    result["airport_id"] = normalize(
        result["airport_id"]
    )

    result["weather_date"] = dates(
        result["weather_date"]
    )

    check_unique(
        result,
        ["airport_id", "weather_date"],
        "weather_daily"
    )

    check_expected(result, "weather_daily")

    unknown = (
        set(result["airport_id"]) - airport_ids
    )

    if unknown:
        raise ValueError(
            f"Unknown weather airports: {unknown}"
        )

    return result


# PREPARE TSB KEYWORD TAGS


def prepare_keywords(tsb_ids):
    df = read_csv(
        "keywords",
        dtype={"tsb_occurrence_no": "string"}
    )

    result = df[
        ["tsb_occurrence_no", "theme"]
    ].copy()

    result["tsb_occurrence_no"] = normalize(
        result["tsb_occurrence_no"]
    )

    result["theme"] = normalize(result["theme"])

    result = result.dropna().drop_duplicates()

    orphans = (
        set(result["tsb_occurrence_no"])
        - tsb_ids
    )

    if orphans:
        raise ValueError(
            f"Keyword orphan IDs: {len(orphans)}"
        )

    check_unique(
        result,
        ["tsb_occurrence_no", "theme"],
        "tsb_keyword_tags"
    )

    return result


# MYSQL CONNECTION


def connect_mysql():
    print("\n===== MYSQL CONNECTION =====")

    host = input(
        "Host [localhost]: "
    ).strip() or "localhost"

    port = int(
        input("Port [3306]: ").strip() or "3306"
    )

    username = input(
        "Username [root]: "
    ).strip() or "root"

    password = getpass("MySQL password: ")

    connection_url = URL.create(
        "mysql+pymysql",
        username="root",
        password="Jaihanuman098",
        host="localhost",
        port=3306,
        database="aerosafe_db",
    )

    engine = create_engine(
        connection_url,
        pool_pre_ping=True,
    )

    return engine

# MAIN IMPORT PROCESS


def main():
    print("\n===== AEROSAFE DATA IMPORT =====")

    # Prepare and validate all files first.
    airports = prepare_airports()
    tsb = prepare_tsb()

    airport_ids = set(airports["airport_id"])
    tsb_ids = set(tsb["tsb_occurrence_no"])

    occurrences = prepare_occurrences(
        airport_ids, tsb_ids
    )

    occurrence_ids = set(
        occurrences["cadorsnumber"]
    )

    categories = prepare_categories(occurrence_ids)
    aircraft = prepare_aircraft(occurrence_ids)
    weather = prepare_weather(airport_ids)
    keywords = prepare_keywords(tsb_ids)

    datasets = {
        "airports": airports,
        "tsb_reports": tsb,
        "occurrences": occurrences,
        "occurrence_categories": categories,
        "aircraft": aircraft,
        "weather_daily": weather,
        "tsb_keyword_tags": keywords,
    }

    print("\n===== VALIDATED DATASET COUNTS =====")

    for table, df in datasets.items():
        print(f"{table}: {len(df):,}")

    engine = connect_mysql()

    try:
        # Confirm the tables already exist.
        existing = set(inspect(engine).get_table_names())

        missing_tables = (
            set(TABLE_ORDER) - existing
        )

        if missing_tables:
            raise ValueError(
                f"Missing MySQL tables: {missing_tables}"
            )

        # Refuse to import over existing records.
        with engine.connect() as conn:
            for table in TABLE_ORDER:
                count = conn.execute(
                    text(f"SELECT COUNT(*) FROM `{table}`")
                ).scalar_one()

                if count != 0:
                    raise ValueError(
                        f"{table} already contains "
                        f"{count} records. "
                        "Import cancelled."
                    )

        print("\nDatabase is empty. Starting import.")

        # All inserts are in one database transaction.
        # A failure rolls back the import.
        with engine.begin() as conn:

            for table in TABLE_ORDER:
                df = prepare_for_sql(datasets[table])

                df.to_sql(
                    name=table,
                    con=conn,
                    if_exists="append",
                    index=False,
                    chunksize=1000,
                    method=None,
                )

                count = conn.execute(
                    text(
                        f"SELECT COUNT(*) FROM `{table}`"
                    )
                ).scalar_one()

                if count != len(df):
                    raise ValueError(
                        f"{table}: imported {count}, "
                        f"expected {len(df)}"
                    )

                print(
                    f"PASS: {table} -> {count:,} rows"
                )

        print("\n===== FINAL MYSQL VALIDATION =====")

        with engine.connect() as conn:
            for table in TABLE_ORDER:
                actual = conn.execute(
                    text(
                        f"SELECT COUNT(*) FROM `{table}`"
                    )
                ).scalar_one()

                print(f"{table}: {actual:,}")

        print("\nMYSQL IMPORT COMPLETED SUCCESSFULLY")

    finally:
        engine.dispose()


if __name__ == "__main__":
    main()
