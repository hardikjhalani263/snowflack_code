drop database stream_db;

create or replace database stream_dbh ;
use database stream_dbh;

-- create example table 

create or replace table sale_raw_string(
id varchar,
product varchar ,
price varchar ,
amount varchar ,
store_id varchar
);

-- insert values 
insert into sale_raw_string 
values 
(1,'banana' , 1.99,1,1),
(2,'lemon', 0.99 , 1,1 ),
(3,'apple' , 1.79 , 1, 2),
(4, 'orange juice', 1.89 ,1,2),
(5, 'creals',5.98,2,1);

create or replace table store_table(
store_id number,
location varchar ,
employees number );

insert into store_table values(1,'chicago',33);
insert into store_table values(2,'london',12);

select * from store_table;

create or replace table sales_final_table(
id int, 
product varchar,
price number,
amount int,
stroe_id int ,
location varchar ,
employees int );

-- insert into final table 

insert into sales_final_table
select 
SA.id,
SA.product,
SA.price,
SA.amount,
SA.store_id,
ST.location,
ST.employees
from sale_raw_string  SA 
join store_table ST ON ST.store_id = SA.store_id;

select * from sales_final_table;

create or replace stream sales_stream on table sale_raw_string ;

select * from sales_stream;

show streams;

-- set the changes on data using strem inserts
select * from sales_stream;

select * from sale_raw_string;

select * from sales_final_table;

select * from sale_raw_table;

-- insert values
insert into sale_raw_string
values
(6,'mango',1.99,1,2),
(7,'garlic' , 0.99,1,2);


select * from sales_final_table;

insert into sales_final_table
select 
SA.id,
SA.product,
SA.price,
SA.amount,
SA.store_id,
ST.location,
ST.employees
from sales_stream SA 
join store_table ST ON ST.store_id = SA.store_id;

-- update 

select * from sale_raw_string;
select * from sales_stream ;

update sale_raw_string
set product= 'potato' where id = 2;


MERGE INTO sales_final_table f
USING sales_stream s
ON f.id = s.id

WHEN MATCHED
AND s.METADATA$ACTION = 'INSERT'
AND s.METADATA$ISUPDATE = TRUE
THEN UPDATE SET
    f.product  = s.product,
    f.price    = s.price,
    f.amount   = s.amount;

    
ALTER TABLE sales_final_table
RENAME COLUMN stroe_id TO store_id;

    select * from sales_final_table;



-- zero copy cloning
use database stream_dbh_clone;
create or replace database stream_dbh_clone
CLONE stream_dbh;

CREATE OR REPLACE TABLE sales_final_table_clone
CLONE sales_final_table;

select * from stream_dbh_clone.PUBLIC.sales_final_table;

show tables like 'sales_final_table%';

select * from sales_final_table_clone where id = 1;

update sales_final_table_clone 
set product = 'back_berrys'
where id = 1;

select * from sales_final_table_clone ;



-- Creating an append-only stream on your raw table
CREATE OR REPLACE STREAM sales_append_stream 
ON TABLE sale_raw_string 
APPEND_ONLY = TRUE;





-- delete 
DELETE FROM sales_raw_staging WHERE id = 2;

MERGE INTO sales_final_table f
USING sales_stream s
ON f.id = s.id
WHEN MATCHED
AND s.METADATA$ACTION = 'DELETE'
AND s.METADATA$ISUPDATE = FALSE
THEN DELETE;

-----------------------------------------------------------------------------------------------------------------------


ALTER TABLE sales_final_table
ADD COLUMN is_current BOOLEAN;

UPDATE sales_final_table
SET is_current = TRUE;

select * from sales_final_table;

insert into sale_raw_string values
(1,'banana', 2,1,1),
(2,'potato',1,1,1);

DELETE FROM sale_raw_string
WHERE id IN (1, 2);

CREATE OR REPLACE TABLE sales_final_table (
    id INT,
    product VARCHAR,
    price NUMBER,
    amount INT,
    store_id INT,
    is_current BOOLEAN);

CREATE OR REPLACE STREAM sale_stream
ON TABLE sale_raw_string;

select * from sale_raw_string;

select * from sale_stream ;

update sale_raw_string set price = 3 where id = 1;


select * from sales_final_table;

SELECT * FROM sales_final_table
WHERE id = 1;

MERGE INTO sales_final_table f
USING (
    SELECT *
    FROM sale_stream
    WHERE METADATA$ACTION = 'DELETE'
      AND METADATA$ISUPDATE = FALSE
) s
ON f.id = s.id
AND f.is_current = TRUE

WHEN MATCHED THEN
UPDATE SET
    f.is_current = FALSE;

INSERT INTO sales_final_table
SELECT
    id,
    product,
    price,
    amount,
    store_id,
    TRUE AS is_current
FROM sale_stream
WHERE METADATA$ACTION = 'INSERT'
AND METADATA$ISUPDATE IN (FALSE, TRUE);
    
