-- complete dynamic data maskingcreate database if not exists sales_db;
USE sales_db; -- database
USE ROLE ACCOUNTADMIN; -- masking / polciy accointadmin ke through


-- Prepare table --
create or replace table customers(
  id number,
  full_name varchar,
  email varchar,
  phone varchar,
  spent number,
  create_date DATE DEFAULT CURRENT_DATE);

-- insert values in table --
insert into customers (id, full_name, email,phone,spent)
values
  (1,'abc','asakjsdfjkasf@un.org','583-665-9168',333),
  (2,'Tylor','iuyhshtgall1@mayoclinic.com','412-987-7120',643),
  (3,'Marieee','mspadllkjwelkrjtazzi2@txnews.com','412-946-3659',1356),
  (4,'Neena Sharma','sadfasdf@patch.com','123-853-8192',9795),
  (5,'Odilia','fsadf@globo.com','095-451-8637',2958),
  (6,'LrMeggie123','yhasdf@rediff.com','866-896-6138',800);


select * from customers;

select current_user();
-- set up roles
CREATE OR REPLACE ROLE ANALYST_MASKED;
CREATE OR REPLACE ROLE ANALYST_FULL;


-- grant select on table to roles
-- grant all privileges on db.* to role role_name;
GRANT SELECT ON TABLE sales_db.PUBLIC.CUSTOMERS TO ROLE ANALYST_MASKED;
GRANT SELECT ON TABLE sales_db.PUBLIC.CUSTOMERS TO ROLE ANALYST_FULL;

SHOW GRANTS TO ROLE ANALYST_MASKED;

-- given access for object access
GRANT USAGE ON SCHEMA sales_db.PUBLIC TO ROLE ANALYST_MASKED;
GRANT USAGE ON SCHEMA sales_db.PUBLIC TO ROLE ANALYST_FULL;

show grants to user hardik;
show grants to role ACCOUNTADMIN;
-- grant warehouse access to roles
-- GRANT USAGE ON WAREHOUSE COMPUTE_WH TO ROLE ANALYST_MASKED;
-- GRANT USAGE ON WAREHOUSE COMPUTE_WH TO ROLE ANALYST_FULL;


select current_user();
-- assign roles to a user
GRANT ROLE ANALYST_MASKED TO USER hardik;
GRANT ROLE ANALYST_FULL TO USER hardik;
show grants to user hardik;

select current_role();


-- Set up masking policy
-- val is column of varchar datatype
-- case => condition in case if my role is anaylyst_full then i will access the original colin
-- itself
-- otherwise we will see the ###
create or replace masking policy phone_p
    as (val varchar) returns varchar ->
            case        
            when current_role() in ('ANALYST_FULL', 'ACCOUNTADMIN') then val
            else '##-###-##'
            end;
 

-- Apply policy on a specific column
ALTER TABLE IF EXISTS CUSTOMERS MODIFY COLUMN phone
SET MASKING POLICY PHONE_p;

USE ROLE accountadmin; -- jaan bhuj kr likha hai <===
select current_role();
select * from customers;

USE ROLE ANALYST_MASKED;
SELECT * FROM CUSTOMERS;


ALTER TABLE IF EXISTS CUSTOMERS MODIFY COLUMN email
SET MASKING POLICY PHONE_p;
-- Validating policies

USE ROLE ANALYST_FULL;
SELECT * FROM CUSTOMERS;





-- ---------- ########## ------

 #### More examples  #####

USE ROLE ACCOUNTADMIN;

--- 1) Apply policy to multiple columns

-- Apply policy on a specific column
ALTER TABLE IF EXISTS CUSTOMERS MODIFY COLUMN full_name
SET MASKING POLICY phone;

-- Apply policy on another specific column
ALTER TABLE IF EXISTS CUSTOMERS MODIFY COLUMN phone
SET MASKING POLICY phone;



--- 2) Replace or drop policy
-- drop the previous polciy
use role accountadmin;
DROP masking policy phone_p; -- policy drop karni hi make sure vo kisi ko attach nhi ho

DESC MASKING POLICY phone_p; -- policy ke baare mai
SHOW MASKING POLICIES;


SELECT * FROM table(information_schema.policy_references(policy_name=>'phone_p'));
ALTER TABLE customers MODIFY COLUMN phone UNSET MASKING POLICY;

DROP masking policy phone_p; -- now we can drop policy
-- or


create or replace masking policy phone as (val varchar) returns varchar ->
            case
            when current_role() in ('ANALYST_FULL', 'ACCOUNTADMIN') then val
            else CONCAT(LEFT(val,2),'*******')
            end;

-- List and describe policies
DESC MASKING POLICY phone;
SHOW MASKING POLICIES;

-- Show columns with applied policies


-- Remove policy before replacing/dropping
ALTER TABLE IF EXISTS CUSTOMERS MODIFY COLUMN full_name
SET MASKING POLICY phone;

ALTER TABLE IF EXISTS CUSTOMERS MODIFY COLUMN email
UNSET MASKING POLICY;

ALTER TABLE IF EXISTS CUSTOMERS MODIFY COLUMN phone
UNSET MASKING POLICY;



-- replace policy
create or replace masking policy names as (val varchar) returns varchar ->
            case
            when current_role() in ('ANALYST_FULL', 'ACCOUNTADMIN') then val
            else CONCAT(LEFT(val,2),'*******')
            end;

-- apply policy
ALTER TABLE IF EXISTS CUSTOMERS MODIFY COLUMN full_name
SET MASKING POLICY names;


-- Validating policies
USE ROLE ANALYST_FULL;
SELECT * FROM CUSTOMERS;

USE ROLE ANALYST_MASKED;
SELECT * FROM CUSTOMERS;