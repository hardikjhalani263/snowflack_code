create database jhalani_order;

create schema stage_external;

CREATE OR REPLACE STAGE jhalani_bucket_stage
URL= 's3://jhalani-bucket'
CREDENTIALS = (AWS_KEY_ID='A'
    AWS_SECRET_KEY='5G');

describe stage jhalani_bucket_stage;

list @jhalani_bucket_stage;    

create or replace schema table_schema_order;

create or replace schema file_formate_schema_order;

create or replace file format jhalani_order.file_formate_schema_order.JSONFORMAT
type = json;

create or replace table jhalani_order.table_schema_order.raw_order ( payload variant);

select * from jhalani_order.table_schema_order.raw_order;

create or replace table jhalani_order.table_schema_order.raw_order (load_ts timestamp_ntz default
current_timestamp(), payload variant); 

CREATE OR REPLACE TABLE jhalani_order.table_schema_order.raw_order1 (
    raw_data VARIANT);

COPY INTO jhalani_order.table_schema_order.raw_order1
FROM @jhalani_order.stage_external.jhalani_bucket_stage
FILES = ('order2.json')
file_format= (format_name = jhalani_order.file_formate_schema_order.JSONFORMAT);

select * from jhalani_order.table_schema_order.raw_order1;

select f.value as individual_record from jhalani_order.table_schema_order.raw_order1,
lateral flatten(input=> raw_data ) f ;

SELECT
     PARSE_JSON(raw_data):order_id::string          AS order_id,
     PARSE_JSON(raw_data):order_ts::TIMESTAMP       AS order_ts,
     PARSE_JSON(raw_data):customer.customer_id::string AS customer_id,
     PARSE_JSON(raw_data):customer.customer_name::string AS customer_name,
    PARSE_JSON(raw_data):customer.address.city::string AS city,
    PARSE_JSON(raw_data):payment.method::string    AS payment_method,
    PARSE_JSON(raw_data):payment.status::string    AS payment_status,
    PARSE_JSON(raw_data):source::string            AS sourcestring
    PARSE_JSON(raw_data):campaign::string          AS campaign
FROM jhalani_order.table_schema_order.raw_order1;
lateral flatten(input => parse_json(r.raw_data))f ;


SELECT
    f.value:order_id::string                 AS order_id,
    f.value:order_ts::TIMESTAMP              AS order_ts,
    f.value:customer.customer_id::string     AS customer_id,
    f.value:customer.customer_name::string   AS customer_name,
    f.value:customer.address.city::string    AS city,
    f.value:payment.method::string           AS payment_method,
    f.value:payment.status::string           AS payment_status,
    f.value:source::string                   AS source,
    f.value:campaign::string                 AS campaign
FROM jhalani_order.table_schema_order.raw_order1 r,
     LATERAL flatten(input => PARSE_JSON(r.raw_data)) f;

     

CREATE OR REPLACE TABLE dim_customer AS
SELECT DISTINCT
    f.value:customer.customer_id::string   AS customer_id,
    f.value:customer.customer_name::string AS customer_name,
    f.value:customer.address.line1::string AS address_line1,
    f.value:customer.address.city::string  AS city,
    f.value:customer.address.state::string AS state,
    f.value:customer.address.country::string AS country,
    f.value:customer.address.pincode::string AS pincode
FROM jhalani_order.table_schema_order.raw_order1 rstring
     LATERAL flatten(input => PARSE_JSON(r.raw_data)) f;
select * from dim_customer;


CREATE OR REPLACE TABLE fact_orders AS
SELECT
    f.value:order_id::string             AS order_id,
    f.value:order_ts::TIMESTAMP          AS order_ts,
    f.value:customer.customer_id::string AS customer_id,
    f.value:payment.method::string       AS payment_method,
    f.value:payment.status::string       AS payment_status,
    f.value:source::string               AS source,
    f.value:campaign::string             AS campaign
FROM jhalani_order.table_schema_order.raw_order1 r,
     LATERAL flatten(input => PARSE_JSON(r.raw_data)) f;




create or replace table fact_order_items as 
select r.raw_data:items[0]::attributes           AS order_id,
    f.value:item[0]:attributes                    AS item_index,
    f.value:item_id::string    AS item_id,
    f.value:item_name::string  AS item_name,
    f.value:qty::NUMBER        AS qty,
    f.value:price::NUMBER      AS price,
    f.value:qty::NUMBER * f.value:price::NUMBER AS line_amount,
    f.value:color::string     AS color,
    f.value:layout::string    AS layout,
    f.value:dpi::NUMBER       AS dpi
FROM jhalani_order.table_schema_order.raw_order1 r,
     LATERAL flatten(input => PARSE_JSON(r.raw_data):items) f;
select * from fact_order_items;



CREATE OR REPLACE TABLE fact_item_discounts AS
SELECT root.value:order_id::string    AS order_id,
    f.index                        AS item_index,
    f.value:item_id::string        AS item_id,
    d.index                        AS discount_index,
    d.value:code::string           AS discount_code,
    d.value:amount::NUMBER         AS discount_amount
FROM jhalani_order.table_schema_order.raw_order1 r,
     LATERAL flatten(input => PARSE_JSON(r.raw_data)) root,
     LATERAL flatten(input => root.value:items) f,
     LATERAL flatten(input => f.value:discounts) d;
select * from fact_item_discounts;


create or replace table dim_customer_contacts as 
select root.value:customer.contacts_id:: string as customer_id ,
f.index as contact_index,
f.value:type::string  as contract_type,
f.value:values::string as contract_values 
FROM jhalani_order.table_schema_order.raw_order1 r,
     LATERAL flatten(input => PARSE_JSON(r.raw_data)) root,
     LATERAL flatten(input => root.value:customer.contacts) f;
select * from dim_customer_contacts;



create or replace table bridge_order_tags as 
SELECT root.value:order_id::string AS order_id,
    f.index                     AS tag_index,
    f.value::string             AS tag
FROM jhalani_order.table_schema_order.raw_order1 r,
     LATERAL flatten(input => PARSE_JSON(r.raw_data)) root,
     LATERAL flatten(input => root.value:metadata.tags) f;
select * from bridge_order_tags;

select f.value:payment.method::string           AS payment_method,
    f.value:payment.status::string           AS payment_status
    FROM jhalani_order.table_schema_order.raw_order1 r,
     LATERAL flatten(input => PARSE_JSON(r.raw_data)) f
     where f.value:payment.status::string <> 'SUCCESS';

SELECT
    f.value:customer[0] AS customer_id,
    COUNT(DISTINCT f.value:order_id::string) AS distinct_order_count
FROM jhalani_order.table_schema_order.raw_order1 r,
     LATERAL FLATTEN(input => parse_json(r.raw_data)) f
GROUP BY customer_id;

select 
f.value:items[2]:attributes as item_id,
sum(f.value:qty::number) as total_quantity 
from jhalani_order.table_schema_order.raw_order1 r,
LATERAL FLATTEN(input => parse_json(r.raw_data)) f
group by item_id
order by total_quantity desc limit 3 ;

select  f.value:items[0]:attributes ,substr( f.value:customer:customer_id::string, -2) as cid from ,
table(flatten(col)) f;


  1   in dimension modeling what is scd 
   2  types of scd 
     scd1 
     scd 2
     scd 3
    3  what is snow pip how i can create it 
     