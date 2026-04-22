import pandas as pd
import pytest

from etl_pipeline import transform

def make_row(email="user@example.com", age=25, gender="male",
             first="John", last="Doe", nat="US",
             dob_date="1999-05-01T00:00:00.000Z"):
    return {
        "email": email,
        "gender": gender,
        "name.first": first,
        "name.last": last,
        "nat": nat,
        "dob.age": age,
        "dob.date": dob_date,
    }

# ТЕСТ 1: Нормальные данные — проверяем age_group и email_domain
def test_normal_input():
    df = pd.DataFrame([
        make_row(email="child@mail.com",   age=10),   # < 18 → Child
        make_row(email="young@mail.com",   age=25),   # 18-30 → Young Adult
        make_row(email="adult@mail.com",   age=45),   # 31-60 → Adult
        make_row(email="senior@mail.com",  age=70),   # > 60 → Senior
    ])
    result = transform(df)

    assert len(result) == 4, "There should be 4 lines"

    groups = result.set_index("email")["age_group"]
    assert groups["child@mail.com"] == "Child", "10 years → Child"
    assert groups["young@mail.com"] == "Young Adult", "25 years → Young Adult"
    assert groups["adult@mail.com"] == "Adult", "45 years → Adult"
    assert groups["senior@mail.com"] == "Senior", "70 years → Senior"

    domains = result.set_index("email")["email_domain"]
    assert domains["child@mail.com"] == "mail.com", "The domain must be mail.com"


# ТЕСТ 2: Дубликаты email — оставляем только первую запись
def test_duplicate_emails_removed():
    df = pd.DataFrame([
        make_row(email="dup@test.com", age=30, first="Alice"),
        make_row(email="dup@test.com", age=30, first="Alice2"),
        make_row(email="unique@test.com", age=40, first="Bob"),
    ])
    result = transform(df)

    assert len(result) == 2, "There should be 2 lines left (duplicate removed)"

    alice = result[result["email"] == "dup@test.com"]
    assert alice.iloc[0]["first_name"] == "Alice", "The first entry must remain."

# ТЕСТ 3: Пропущенный email — строка должна быть удалена
def test_missing_email_dropped():
    row_with_email    = make_row(email="valid@test.com", age=28)
    row_without_email = make_row(email=None, age=35)

    df = pd.DataFrame([row_with_email, row_without_email])
    result = transform(df)

    assert len(result) == 1, "The line without email should be removed."
    assert result.iloc[0]["email"] == "valid@test.com"

# ТЕСТ 4: Пустой DataFrame — функция не должна падать
def test_empty_dataframe():
    df = pd.DataFrame()
    result = transform(df)

    assert isinstance(result, pd.DataFrame), "Must return a DataFrame"
    assert result.empty, "The result must be empty."
