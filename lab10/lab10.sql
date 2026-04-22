-- CREATE DATABASE lab10;

CREATE TABLE dim_product (
                             product_key INT PRIMARY KEY,
                             product_id VARCHAR(50),
                             title TEXT,
                             author TEXT,
                             genre TEXT,
                             price DECIMAL(10,2)
);

CREATE TABLE dim_customer (
                              customer_key INT PRIMARY KEY,
                              customer_id VARCHAR(50),
                              name TEXT,
                              email TEXT,
                              loyalty_tier TEXT,
                              registration_date DATE
);

CREATE TABLE dim_date (
                          date_key INT PRIMARY KEY,
                          date DATE,
                          year INT,
                          quarter INT,
                          month INT,
                          month_name TEXT,
                          day_of_week TEXT
);

CREATE TABLE fact_sales (
                            sales_key INT PRIMARY KEY,
                            order_id INT,
                            product_key INT,
                            customer_key INT,
                            date_key INT,
                            quantity INT,
                            unit_price DECIMAL(10,2),
                            revenue DECIMAL(10,2),

                            FOREIGN KEY (product_key) REFERENCES dim_product(product_key),
                            FOREIGN KEY (customer_key) REFERENCES dim_customer(customer_key),
                            FOREIGN KEY (date_key) REFERENCES dim_date(date_key)
);

SELECT p.genre, SUM(f.revenue) AS total_revenue
FROM fact_sales f
         JOIN dim_product p ON f.product_key = p.product_key
GROUP BY p.genre
ORDER BY total_revenue DESC;

SELECT
    c.loyalty_tier,
    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.revenue) AS total_revenue
FROM fact_sales f
         JOIN dim_customer c ON f.customer_key = c.customer_key
GROUP BY c.loyalty_tier;

SELECT
    d.month_name,
    SUM(f.revenue) AS revenue
FROM fact_sales f
         JOIN dim_date d ON f.date_key = d.date_key
WHERE d.year = 2024
GROUP BY d.month, d.month_name
ORDER BY d.month;

SELECT
    p.title,
    SUM(f.quantity) AS total_quantity
FROM fact_sales f
         JOIN dim_product p ON f.product_key = p.product_key
GROUP BY p.title
ORDER BY total_quantity DESC
LIMIT 3;

SELECT
    SUM(revenue) / COUNT(DISTINCT order_id) AS avg_order_value
FROM fact_sales;

SELECT
    c.name,
    SUM(f.revenue) AS total_spent
FROM fact_sales f
         JOIN dim_customer c ON f.customer_key = c.customer_key
GROUP BY c.name
HAVING SUM(f.revenue) > 100;

ALTER TABLE dim_customer
    ADD COLUMN start_date DATE,
    ADD COLUMN end_date DATE,
    ADD COLUMN is_current BOOLEAN;

UPDATE dim_customer
SET
    start_date = registration_date,
    end_date = NULL,
    is_current = TRUE;

-- Close old record
UPDATE dim_customer
SET end_date = '2024-03-31',
    is_current = FALSE
WHERE customer_id = 'C1001'
  AND is_current = TRUE;

-- Insert new record
INSERT INTO dim_customer (
    customer_key,
    customer_id,
    name,
    email,
    loyalty_tier,
    start_date,
    end_date,
    is_current
)
VALUES (
           9999,
           'C1001',
           'Alice Johnson',
           'alice@email.com',
           'Platinum',
           '2024-04-01',
           NULL,
           TRUE
       );

 Select * from dim_customer;