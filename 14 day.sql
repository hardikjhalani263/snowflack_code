-- romove caching just to have a fair test -- part 1

alter session set use_cached_result = false;
alter warehouse compute_wh suspend;
alter warehouse compute_wh resume;

-- transient =>
create or replace transient database orders_db;

create or replace schema test;
-- x to generate

create or replace table test.orders as
select * from snowflake_sample_data.tpch_sf100.orders;

select* from orders limit 100;

-- create materialized view
create as replace materialized view orders_mv as select 
year(o_orderdate) as year,
max(o_comment) as max_comment,
min(o_comment) as min_comment,
max(o_clerx) as max_clerx,
min(o_clerx) as min_clerx
from orders_db.test.orders
group by year(o_orderdate );

select * from orders ;

