import schedule
import time
from datetime import datetime, timezone

from etl_pipeline import run_etl

run_count = 0
MAX_RUNS = 6

def job():
    global run_count
    run_count += 1
    now = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M:%S UTC")

    print(f"ETL runs #{run_count} of {MAX_RUNS} - {now}")

    try:
        run_etl()
    except Exception as e:
        print(f"[scheduler] Error at etl run #{run_count}: {e}")
    if run_count >= MAX_RUNS:
        print(f"\n{MAX_RUNS} runs completed. Terminating.")
        schedule.clear()

schedule.every(10).minutes.do(job)

print(f"The scheduler has started. The ETL will be run {MAX_RUNS} times every 10 minutes.")
print("For an immediate first run, runnig job() now...\n")
job()

while schedule.jobs:
    schedule.run_pending()
    time.sleep(30)

print("Scheduler completed.")