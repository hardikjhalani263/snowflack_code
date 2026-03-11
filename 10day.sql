create database customer ;

create schema customer_stage;

CREATE OR REPLACE STAGE jhalani_bucket_stage
URL= 's3://jhalani-bucket'
CREDENTIALS = (AWS_KEY_ID=''
    AWS_SECRET_KEY='/');

describe stage jhalani_bucket_stage;

list @jhalani_bucket_stage;    

create or replace schema table_schema_order;

create or replace schema file_formate_schema_order;

create or replace file format customer.file_formate_schema_order.JSONFORMAT
type = json;

create or replace table customer.table_schema_order.raw_order ( payload variant);

select * from customer.table_schema_order.raw_order;

create or replace table customer.table_schema_order.raw_order (load_ts timestamp_ntz default
current_timestamp(), payload variant); 

desc table customer.table_schema_order.raw_order;

CREATE OR REPLACE TABLE customer.table_schema_order.raw_order1 (
    raw_data VARIANT);

COPY INTO customer.table_schema_order.raw_order1
FROM @customer.customer_stage.jhalani_bucket_stage
FILES = ('dim_customer/dim_customer_400mb.json')
file_format= (format_name = customer.file_formate_schema_order.JSONFORMAT);

select * from customer.table_schema_order.raw_order1;

select f.value as individual_record from customer.table_schema_order.raw_order1,
lateral flatten(input=> raw_data ) f ;


CREATE OR REPLACE FILE FORMAT customer.file_formate_schema_order.JSONFORMAT
    TYPE = 'JSON'
    STRIP_OUTER_ARRAY = TRUE;
    

CREATE OR REPLACE TABLE customer.table_schema_order.dim_customer_silver (
    CUSTOMER_ID STRING,
    CUSTOMER_NAME STRING,
    EMAIL_ID STRING,
    CITY STRING,
    STATE STRING,
    CUSTOMER_SEGMENT STRING,
    LOAD_DATE DATE,
    -- Requested Extractions
    LOAD_YEAR INT,
    LOAD_MONTH INT,
    LOAD_QUARTER INT,
    LOAD_DAY_NAME STRING,
    RECORD_HASH STRING,
    TRANSFORM_TS TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP());    

CREATE OR REPLACE TASK customer.table_schema_order.tsk_load_silver_customer
    WAREHOUSE = 'COMPUTE_WH' -- Replace with your warehouse name
    SCHEDULE = 'USING CRON 0 2 * * * UTC' -- Runs daily at 2 AM
AS
INSERT INTO customer.table_schema_order.dim_customer_silver
SELECT 
    raw_data:CUSTOMER_ID::STRING,
    raw_data:CUSTOMER_NAME::STRING,
    raw_data:EMAIL_ID::STRING,
    raw_data:CITY::STRING,
    raw_data:STATE::STRING,
    raw_data:CUSTOMER_SEGMENT::STRING,
    TO_DATE(raw_data:LOAD_DATE::STRING),
    -- Date Extractions
    YEAR(TO_DATE(raw_data:LOAD_DATE::STRING)) as LOAD_YEAR,
    MONTH(TO_DATE(raw_data:LOAD_DATE::STRING)) as LOAD_MONTH,
    QUARTER(TO_DATE(raw_data:LOAD_DATE::STRING)) as LOAD_QUARTER,
    DAYNAME(TO_DATE(raw_data:LOAD_DATE::STRING)) as LOAD_DAY_NAME,
    raw_data:RECORD_HASH::STRING,
    CURRENT_TIMESTAMP()
FROM customer.table_schema_order.raw_order1;

-- IMPORTANT: You must enable the task!
ALTER TASK customer.table_schema_order.tsk_load_silver_customer RESUME;