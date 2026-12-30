CREATE SCHEMA IF NOT EXISTS raw;

DROP TABLE IF EXISTS raw.store;      -- permet de relancer le script sans doublon

CREATE TABLE raw.store (
    store_key      integer,
    store_code     integer,
    geo_area_key   integer,
    country_code   text,
    country_name   text,
    state          text,
    open_date      date,
    close_date     date,
    description    text,
    square_meters  integer,
    status         text
);

COPY raw.store FROM '/import/store.csv' WITH (FORMAT csv, HEADER true);

DROP TABLE IF EXISTS raw.product;   
CREATE TABLE raw.product (
    product_key    integer,
    product_code   text,
    product_name   text,
    manufacturer   text,
    brand          text,
    color          text,
    weight_unit    text,
    weight         numeric,
    cost numeric,
    price numeric,
    category_key   integer,
    category_name  text,
    subcategory_key integer,
    subcategory_name text
);
COPY raw.product FROM '/import/product.csv' WITH (FORMAT csv, HEADER true);

DROP TABLE IF EXISTS raw.sales;

CREATE TABLE raw.sales (
    order_key      integer,
    line_number    integer,
    order_date     date,
    delivery_date  date,
    customer_key   integer,
    store_key      integer,
    product_key    integer,
    quantity       integer,
    unit_price     numeric,
    net_price       numeric,
    unit_cost      numeric,
    currency_code   text,
    exchange_rate   numeric

);

COPY raw.sales FROM '/import/sales.csv' WITH (FORMAT csv, HEADER true);

DROP TABLE IF EXISTS raw.orders;

CREATE TABLE raw.orders (
    order_key      integer,
    customer_key   integer,
    store_key      integer,
    order_date     date,
    delivery_date  date,
    currency_code  text
);

COPY raw.orders FROM '/import/orders.csv' WITH (FORMAT csv, HEADER true);

DROP TABLE IF EXISTS raw.orderrows;

CREATE TABLE raw.orderrows (
    order_key    integer,
    line_number  integer,
    product_key  integer,
    quantity     integer,
    unit_price   numeric,
    net_price    numeric,
    unit_cost    numeric
);

COPY raw.orderrows FROM '/import/orderrows.csv' WITH (FORMAT csv, HEADER true);

DROP TABLE IF EXISTS raw.customer;

CREATE TABLE raw.customer (
    customer_key    integer,
    geo_area_key    integer,
    start_dt        date,
    end_dt          date,
    continent       text,
    gender          text,
    title           text,
    given_name      text,
    middle_initial  text,
    surname         text,
    street_address  text,
    city            text,
    state           text,
    state_full      text,
    zip_code        text,
    country         text,
    country_full    text,
    birthday        date,
    age             integer,
    occupation      text,
    company         text,
    vehicle         text,
    latitude        numeric,
    longitude       numeric
);

COPY raw.customer FROM '/import/customer.csv' WITH (FORMAT csv, HEADER true);

DROP TABLE IF EXISTS raw.date;

CREATE TABLE raw.date (
    date                 date,
    date_key             integer,
    year                 integer,
    year_quarter         text,
    year_quarter_number  integer,
    quarter              text,
    year_month           text,
    year_month_short     text,
    year_month_number    integer,
    month                text,
    month_short          text,
    month_number         integer,
    day_of_week          text,
    day_of_week_short    text,
    day_of_week_number   integer,
    working_day          integer,
    working_day_number   integer
);

COPY raw.date FROM '/import/date.csv' WITH (FORMAT csv, HEADER true);

DROP TABLE IF EXISTS raw.currencyexchange;

CREATE TABLE raw.currencyexchange (
    date           date,
    from_currency  text,
    to_currency    text,
    exchange       numeric
);

COPY raw.currencyexchange FROM '/import/currencyexchange.csv' WITH (FORMAT csv, HEADER true);
