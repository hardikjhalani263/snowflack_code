use database jhalani_order;

create schema jhalani_stage_external;
 
CREATE OR REPLACE STAGE jhalani_bucket_stage
URL= 's3://jhalani-bucket'
CREDENTIALS = (AWS_KEY_ID=''
    AWS_SECRET_KEY='');

list @jhalani_bucket_stage ;

create table employees (eid int , ename varchar(20), age int);
select * from employees ;

create or replace pipe employees_pipe
auto_ingest = true 
as
copy into employees
from @jhalani_bucket_stage
file_format = (field_delimiter = '-' , skip_header=1);

desc pipe employees_pipe;

select * from employees;

create warehouse DS_WH
WITH WAREHOUSE_SIZE = 'SMALL'
warehouse_type = 'standard'
auto_suspend = 300
auto_resume = true
min_cluster_count = 1
max_cluster_count = 1
scaling_policy = 'standard';

create user DS1 PASSWORD = 'DS1' LOGIN_NAME = 'DS1' DEFAULT_WAREHOUSE = 'DS_WH' ;

SELECT * FROM TEST AT (OFFSET => -60*5);

SELECT * FROM TEST BEFORE(STATEMENT => ID );

UNDROP COMMAND 
FACT LESS TABLE ;





CREATE DATABASE mergedb;
USE DATABASE mergedb;

CREATE TABLE customer_table_2 (
    id INT, price VARCHAR(20) );

INSERT INTO customer_table_2 (id, price)
VALUES
    (1, '200'),
    (2, '500');

select * from customer_table_2;

CREATE TABLE customer_table_1 (
    id INT, price VARCHAR(20) );

INSERT INTO customer_table_1 (id, price)
VALUES
    (1, '1000');

select * from customer_table_1;

MERGE INTO customer_table_2 t
USING customer_table_1 s
ON t.id = s.id

WHEN MATCHED THEN
    UPDATE SET t.price = s.price

WHEN NOT MATCHED THEN
    INSERT (id, price)
    VALUES (s.id, s.price);
