import requests
import pandas as pd
import sqlite3
import logging
import sys

from datetime import datetime, timezone
from logging.handlers import RotatingFileHandler
from tenacity import retry, stop_after_attempt, wait_exponential

# logging setting
logger = logging.getLogger(__name__)
logger.setLevel(logging.DEBUG)

fmt = logging.Formatter('%(asctime)s | %(levelname)-8s | %(message)s',
                         datefmt='%Y-%m-%d %H:%M:%S')

fh = RotatingFileHandler('etl_pipline.log', maxBytes=1_000_000, backupCount=3, encoding='utf-8')
fh.setLevel(logging.DEBUG)
fh.setFormatter(fmt)

ch = logging.StreamHandler()
ch.setLevel(logging.INFO)
ch.setFormatter(fmt)

logger.addHandler(fh)
logger.addHandler(ch)

# constants
API_URL = "https://randomuser.me/api/"
DB_PATH = "users.db"

# task1
@retry(stop=stop_after_attempt(3), wait=wait_exponential(multiplier=1, min=2, max=10))
def _fetch_raw(n: int = 20) -> list:
    logger.debug(f"HTTP GET {API_URL}?results={20}")
    response = requests.get(API_URL, params={"results": n}, timeout=10)
    response.raise_for_status()
    return  response.json()["results"]

def extract(existing_emails: set = None) -> pd.DataFrame:
    logger.info("EXTRACT - start")

    records = _fetch_raw(20)

    df = pd.json_normalize(records, sep=".")
    logger.info(f"EXTRACT — got {len(df)} raws from API")

    if existing_emails:
        before = len(df)
        df = df[~df["email"].isin(existing_emails)]
        dropped = before - len(df)
        if dropped:
            logger.warning(f"EXTRACT - filtered {dropped} existing records")

    logger.info(f"EXTRACT — {len(df)} new lines after filtering")
    return df

# task 2
def transform(df: pd.DataFrame) -> pd.DataFrame:
    logger.info("TRANSFORM - start")

    if df.empty:
        logger.warning("TRANSFORM — received an empty DataFrame, skipping")
        return pd.DataFrame(columns=[
            "email", "gender", "first_name", "last_name",
            "nationality", "age", "age_group", "email_domain", "dob_date", "loaded_at"
        ])

    df["first_name"] = df["name.first"]
    df["last_name"] = df["name.last"]
    df["age"] = df["dob.age"].astype(int)
    df["dob_date"] = pd.to_datetime(df["dob.date"]).dt.strftime("%Y-%m-%d")

    df["email_domain"] = df["email"].str.split("@").str.get(1)

    df["loaded_at"] = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M:%S")

    df["age_group"] = pd.cut(
        df["age"],
        bins=[0, 17, 30, 60, 120],
        labels=["Child", "Young Adult", "Adult", "Senior"],
        right=True
    ).astype(str)

    before_na = len(df)
    df = df.dropna(subset=["email"])
    if len(df) < before_na:
        logger.warning(f"TRANSFORM - removed {before_na - len(df)} lines without email")

    before_dup = len(df)
    df = df.drop_duplicates(subset=["email"], keep="first")
    if len(df) < before_dup:
        logger.warning(f"TRANSFORM - {before_dup - len(df)} duplicates removed")

    cols = ["email", "gender", "first_name", "last_name",
            "nat", "age", "age_group", "email_domain", "dob_date", "loaded_at"]
    df = df[cols].rename(columns={"nat": "nationality"})

    logger.info(f"TRANSFORM — {len(df)} rows after transformation")
    return df.reset_index(drop=True)

# task 3
def load(df: pd.DataFrame, db_path: str = DB_PATH) -> int:
    logger.info("LOAD — start")

    if df.empty:
        logger.info("LOAD — nothing to load (empty DataFrame)")
        return 0

    conn = sqlite3.connect(db_path)
    cur = conn.cursor()

    cur.execute("""
            CREATE TABLE IF NOT EXISTS users (
                email        TEXT PRIMARY KEY,
                gender       TEXT,
                first_name   TEXT,
                last_name    TEXT,
                nationality  TEXT,
                age          INTEGER,
                age_group    TEXT,
                email_domain TEXT,
                dob_date     TEXT,
                loaded_at    TEXT
            )
        """)

    rows_before = cur.execute("SELECT COUNT(*) FROM users").fetchone()[0]

    placeholders = ",".join(["?"] * len(df.columns))
    sql = f"INSERT OR IGNORE INTO users VALUES ({placeholders})"
    cur.executemany(sql, df.to_records(index=False))

    conn.commit()

    rows_after = cur.execute("SELECT COUNT(*) FROM users").fetchone()[0]
    inserted = rows_after - rows_before

    conn.close()
    logger.info(f"LOAD — {inserted} new rows inserted (total in DB: {rows_after})")
    return inserted

# task 4
def _ensure_control_table(conn: sqlite3.Connection):
    conn.execute("""
        CREATE TABLE IF NOT EXISTS etl_control (
            key   TEXT PRIMARY KEY,
            value TEXT
        )
    """)
    conn.commit()


def get_existing_emails(db_path: str = DB_PATH) -> set:
    try:
        conn = sqlite3.connect(db_path)
        rows = conn.execute("SELECT email FROM users").fetchall()
        conn.close()
        return {r[0] for r in rows}
    except sqlite3.OperationalError:
        return set()

def get_last_email(db_path: str = DB_PATH):
    try:
        conn = sqlite3.connect(db_path)
        _ensure_control_table(conn)
        row = conn.execute(
            "SELECT value FROM etl_control WHERE key='last_email'"
        ).fetchone()
        conn.close()
        return row[0] if row else None
    except sqlite3.OperationalError:
        return None

def update_last_email(emails: pd.Series, db_path: str = DB_PATH):
    if emails.empty:
        return
    last = emails.max()
    conn = sqlite3.connect(db_path)
    _ensure_control_table(conn)
    conn.execute(
        "INSERT OR REPLACE INTO etl_control (key, value) VALUES ('last_email', ?)",
        (last,)
    )
    conn.commit()
    conn.close()
    logger.info(f"CONTROL - updated last_email: {last}")

# task 6
def run_etl(db_path: str = DB_PATH):
    logger.info("ETL PIPELINE — START")
    try:
        existing = get_existing_emails(db_path)
        logger.info(f"Already in the DB: {len(existing)} unique emails")

        raw_df = extract(existing_emails=existing)

        clean_df = transform(raw_df)

        n_loaded = load(clean_df, db_path=db_path)

        if not clean_df.empty:
            update_last_email(clean_df["email"], db_path)

        logger.info(f"ETL PIPELINE - SUCCESS. Lines loaded: {n_loaded}")

    except Exception as e:
        logger.error(f"ETL PIPELINE - ERROR: {e}", exc_info=True)

        with open("alert.log", "a", encoding="utf-8") as af:
            af.write(
                f"[{datetime.now(timezone.utc):%Y-%m-%d %H:%M:%S}] "
                f"ETL FAILED: {e}\n"
            )

        raise

if __name__ == "__main__":
    run_etl()
