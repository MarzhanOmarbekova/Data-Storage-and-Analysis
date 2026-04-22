CREATE DATABASE lab8_bookstore;
-- Authors
CREATE TABLE Authors (
    author_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    birth_year INT
);

-- Books
CREATE TABLE Books (
    isbn VARCHAR(20) PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    publisher VARCHAR(100),
    publication_year INT,
    price DECIMAL(10,2) NOT NULL,
    stock_quantity INT DEFAULT 0
);

-- Many-to-Many (Books ↔ Authors)
CREATE TABLE BookAuthors (
    isbn VARCHAR(20),
    author_id INT,
    PRIMARY KEY (isbn, author_id),
    FOREIGN KEY (isbn) REFERENCES Books(isbn) ON DELETE CASCADE,
    FOREIGN KEY (author_id) REFERENCES Authors(author_id) ON DELETE CASCADE
);

-- Customers
CREATE TABLE Customers (
    customer_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    address TEXT,
    registration_date DATE
);

-- Orders
CREATE TABLE Orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INT,
    order_date DATE,
    total_amount DECIMAL(10,2),
    status VARCHAR(20),
    FOREIGN KEY (customer_id) REFERENCES Customers(customer_id) ON DELETE CASCADE
);

-- OrderItems
CREATE TABLE OrderItems (
    order_item_id SERIAL PRIMARY KEY,
    order_id INT,
    isbn VARCHAR(20),
    quantity INT NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (order_id) REFERENCES Orders(order_id) ON DELETE CASCADE,
    FOREIGN KEY (isbn) REFERENCES Books(isbn) ON DELETE CASCADE
);

INSERT INTO Authors (name, birth_year) VALUES
    ('J.K. Rowling', 1965),
    ('George Orwell', 1903),
    ('J.R.R. Tolkien', 1892),
    ('Stephen King', 1947),
    ('Neil Gaiman', 1960);

INSERT INTO Books VALUES
    ('ISBN1', 'Harry Potter 1', 'Bloomsbury', 1997, 20.00, 10),
    ('ISBN2', 'Harry Potter 2', 'Bloomsbury', 1998, 22.00, 8),
    ('ISBN3', '1984', 'Secker & Warburg', 1949, 15.00, 5),
    ('ISBN4', 'Animal Farm', 'Secker & Warburg', 1945, 12.00, 7),
    ('ISBN5', 'Lord of the Rings', 'Allen & Unwin', 1954, 25.00, 6),
    ('ISBN6', 'The Hobbit', 'Allen & Unwin', 1937, 18.00, 9),
    ('ISBN7', 'The Shining', 'Doubleday', 1977, 24.00, 4),
    ('ISBN8', 'It', 'Viking Press', 1986, 26.00, 3),
    ('ISBN9', 'Good Omens', 'Workman', 1990, 21.00, 5),
    ('ISBN10', 'American Gods', 'William Morrow', 2001, 23.00, 6);

INSERT INTO BookAuthors VALUES
                            ('ISBN1', 1),
                            ('ISBN2', 1),
                            ('ISBN3', 2),
                            ('ISBN4', 2),
                            ('ISBN5', 3),
                            ('ISBN6', 3),
                            ('ISBN7', 4),
                            ('ISBN8', 4),
                            ('ISBN9', 4),
                            ('ISBN9', 5),  -- multiple authors
                            ('ISBN10', 5);

INSERT INTO Customers (name, email, address, registration_date) VALUES
    ('Alice Johnson', 'alice@mail.com', 'USA', '2023-01-10'),
    ('Bob Smith', 'bob@mail.com', 'UK', '2023-06-15'),
    ('Charlie Brown', 'charlie@mail.com', 'Canada', '2024-02-20'),
    ('David Lee', 'david@mail.com', 'Germany', '2024-03-10'),
    ('Eva Green', 'eva@mail.com', 'France', '2022-11-05');

INSERT INTO Orders (customer_id, order_date, total_amount, status) VALUES
    (1, '2024-01-15', 40.00, 'shipped'),
    (2, '2024-02-10', 30.00, 'pending'),
    (3, '2024-02-25', 50.00, 'shipped'),
    (1, '2024-03-01', 25.00, 'pending'),
    (4, '2024-03-05', 60.00, 'pending'),
    (5, '2024-01-20', 20.00, 'shipped'),
    (2, '2024-03-12', 45.00, 'pending'),
    (3, '2024-03-18', 70.00, 'shipped');

INSERT INTO OrderItems (order_id, isbn, quantity, price) VALUES
-- Order 1 (2 books)
(1, 'ISBN1', 1, 20.00),
(1, 'ISBN3', 1, 20.00),

-- Order 2 (1 book)
(2, 'ISBN4', 2, 15.00),

-- Order 3 (2 books)
(3, 'ISBN5', 1, 25.00),
(3, 'ISBN6', 1, 25.00),

-- Order 4 (1 book)
(4, 'ISBN2', 1, 25.00),

-- Order 5 (3 books)
(5, 'ISBN7', 1, 20.00),
(5, 'ISBN8', 1, 20.00),
(5, 'ISBN9', 1, 20.00),

-- Order 6 (1 book)
(6, 'ISBN10', 1, 20.00),

-- Order 7 (2 books)
(7, 'ISBN1', 1, 20.00),
(7, 'ISBN9', 1, 25.00),

-- Order 8 (2 books)
(8, 'ISBN3', 2, 20.00),
(8, 'ISBN5', 1, 30.00);

-- 1.	List all books with their title, author(s), and price
SELECT b.title, a.name, b.price
FROM Books b
         JOIN BookAuthors ba ON b.isbn = ba.isbn
         JOIN Authors a ON ba.author_id = a.author_id;

-- 2.	Find all customers who registered in 2023.
SELECT *
FROM Customers
WHERE EXTRACT(YEAR FROM registration_date) = 2023;

-- 3.	Show orders that have a status of 'pending' and were placed in the last 30 days
-- (use current date or a fixed date like '2024-03-01').
SELECT *
FROM Orders
WHERE status = 'pending'
  AND order_date >= CURRENT_DATE - INTERVAL '30 days';

SELECT *
FROM Orders
WHERE status = 'pending'
  AND order_date BETWEEN '2024-02-19' AND '2024-03-20';

--4.	Count how many books each author has written.
SELECT a.name, COUNT(*) AS book_count
FROM Authors a
         JOIN BookAuthors ba ON a.author_id = ba.author_id
GROUP BY a.name;

-- 5.	Display the total number of orders placed by each customer, sorted descending.
SELECT c.name, COUNT(o.order_id) AS total_orders
FROM Customers c
         LEFT JOIN Orders o ON c.customer_id = o.customer_id
GROUP BY c.name
ORDER BY total_orders DESC;

-- 6.	Calculate the total revenue generated from all orders
SELECT SUM(quantity * price) AS total_revenue
FROM OrderItems;

--7.	Find the top 3 best-selling books by total quantity sold.

SELECT b.title, SUM(oi.quantity) AS total_sold
FROM OrderItems oi
         JOIN Books b ON oi.isbn = b.isbn
GROUP BY b.title
ORDER BY total_sold DESC
LIMIT 3;

--8.	List customers who have spent more than $100 in total across all their orders.
SELECT c.name, SUM(o.total_amount) AS total_spent
FROM Customers c
         JOIN Orders o ON c.customer_id = o.customer_id
GROUP BY c.name
HAVING SUM(o.total_amount) > 100;

-- 9.	For each month in 2024, show the number of orders and total sales.
SELECT
    EXTRACT(MONTH FROM order_date) AS month,
    COUNT(*) AS total_orders,
    SUM(total_amount) AS total_sales
FROM Orders
WHERE EXTRACT(YEAR FROM order_date) = 2024
GROUP BY month
ORDER BY month;