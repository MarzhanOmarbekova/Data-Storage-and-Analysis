# Lab 11 — ETL Pipeline

A production-ready ETL pipeline that extracts random user data from the [Random User Generator API](https://randomuser.me/api/), transforms it, and loads it into a local SQLite database. Includes incremental loading, retry logic, logging, scheduling, and unit tests.

---

## Requirements

- Python 3.8+
- Anaconda / Jupyter (already installed)
- No need to install SQLite — it is built into Python

---

## Installation

Install all dependencies with a single command:

```bash
pip install -r requirements.txt
```

---

## Project Structure

```
lab11/
├── etl_pipeline.py    # Main ETL logic (extract, transform, load)
├── scheduler.py       # Runs the pipeline every 10 minutes for 1 hour
├── test_transform.py  # Unit tests for the transform function
├── requirements.txt   # Python dependencies
├── README.md          # This file
├── users.db           # SQLite database (created on first run)
├── etl_pipeline.log   # Rotating log file (created on first run)
└── alert.log          # Error alert log (created only on failure)
```

---

## Usage

### Run the pipeline once

```bash
python etl_pipeline.py
```

This will fetch 20 random users from the API, transform the data, and load new records into `users.db`. Logs are written to `etl_pipeline.log`.

### Run the scheduler (6 runs, every 10 minutes)

```bash
python scheduler.py
```

The pipeline runs immediately on start, then repeats every 10 minutes for a total of 6 runs (1 hour).

### Run unit tests

```bash
pytest test_transform.py -v
```

Expected output: **4 passed**.

---

## How It Works

| Stage | Description |
|-------|-------------|
| **Extract** | Fetches 20 users from the API. Filters out emails already in the database (incremental load). Retries up to 3 times with exponential backoff on network errors. |
| **Transform** | Flattens nested JSON fields, adds `age_group` and `email_domain` columns, removes duplicates and rows with missing emails. All operations use vectorized pandas (no loops). |
| **Load** | Inserts new records into the `users` table in SQLite using `INSERT OR IGNORE` — duplicates are silently skipped. Returns the count of newly inserted rows. |
| **Control table** | Stores the last loaded email in `etl_control` to support incremental runs. |
| **Logging** | Writes to a rotating log file (max 1 MB, 3 backups). Levels: INFO for normal flow, WARNING for duplicates/missing data, ERROR for exceptions with full traceback. |
| **Error handling** | Any unhandled exception is caught, written to `alert.log` (simulating a Slack alert), then re-raised so the process exits with a non-zero code. |
