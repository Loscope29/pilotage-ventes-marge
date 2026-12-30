CREATE SCHEMA IF NOT EXISTS mart;

DROP TABLE IF EXISTS mart.fact_sales;


DROP TABLE IF EXISTS mart.dim_product;

CREATE TABLE mart.dim_product AS
SELECT product_key, product_code, product_name, brand, color,
       category_name, subcategory_name
FROM raw.product;

ALTER TABLE mart.dim_product ADD PRIMARY KEY (product_key);


CREATE TABLE mart.fact_sales AS
SELECT r.order_key,
       r.line_number,
       o.order_date,
       o.delivery_date,
       o.customer_key,
       o.store_key,
       r.product_key,
       r.quantity,
       r.unit_price,                                                -- prix catalogue, en dollars
       r.net_price,                                                 -- prix payé après remise, en dollars
       r.unit_cost,
       r.quantity * r.net_price                  AS sales_amount,
       r.quantity * r.unit_cost                  AS cost_amount,
       r.quantity * (r.net_price - r.unit_cost)  AS margin_amount,
       r.quantity * (r.unit_price - r.net_price) AS discount_amount
FROM raw.orderrows r
JOIN raw.orders o ON o.order_key = r.order_key;

ALTER TABLE mart.fact_sales ADD PRIMARY KEY (order_key, line_number);

DROP TABLE IF EXISTS mart.dim_customer;

CREATE TABLE mart.dim_customer AS
SELECT customer_key, gender, age, city, state_full, country_full, continent
FROM raw.customer;

ALTER TABLE mart.dim_customer ADD PRIMARY KEY (customer_key);

DROP TABLE IF EXISTS mart.dim_store;

CREATE TABLE mart.dim_store AS
SELECT store_key, country_name, state, description, open_date, close_date, square_meters, COALESCE(status, 'Open') AS status
FROM raw.store;

ALTER TABLE mart.dim_store ADD PRIMARY KEY (store_key);

DROP TABLE IF EXISTS mart.dim_date;

CREATE TABLE mart.dim_date AS
SELECT   date, year, quarter,year_month_short, year_month_number, month_short,
         month_number, day_of_week, working_day
FROM raw.date;

ALTER TABLE mart.dim_date ADD PRIMARY KEY (date);

ALTER TABLE mart.fact_sales
    ADD FOREIGN KEY (product_key)  REFERENCES mart.dim_product (product_key),
    ADD FOREIGN KEY (customer_key) REFERENCES mart.dim_customer (customer_key),
    ADD FOREIGN KEY (store_key)    REFERENCES mart.dim_store (store_key),
    ADD FOREIGN KEY (order_date)   REFERENCES mart.dim_date (date);
